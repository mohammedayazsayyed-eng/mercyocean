import 'package:lat_lng_to_timezone/lat_lng_to_timezone.dart'
    show latLngToTimezoneString;
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
// SolarTime is internal to adhan_dart 2.0.2. Recheck when upgrading.
// ignore: implementation_imports
import 'package:adhan_dart/src/SolarTime.dart' show SolarTime;
import 'package:flutter/services.dart' show MethodChannel, rootBundle;
import 'package:just_audio/just_audio.dart' show AudioPlayer;
import 'package:path_provider/path_provider.dart' show getLibraryDirectory;
import 'dart:math' as math;

import 'package:adhan_dart/adhan_dart.dart' as ad;
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as db;
import 'package:timezone/timezone.dart' as tz;
import '../config/app_theme.dart';

const _names = ['Fajr', 'Zuhr', 'Asr', 'Maghrib', 'Isha'];
const _icons = [
  Icons.wb_twilight,
  Icons.wb_sunny_outlined,
  Icons.wb_sunny,
  Icons.nights_stay_outlined,
  Icons.dark_mode_outlined,
];
const _key = 'mercy.prayer.v1';
const _device = 'Phone time zone';
const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
String _two(int n) => n.toString().padLeft(2, '0');
String _date(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';
String _time(DateTime d) =>
    '${d.hour % 12 == 0 ? 12 : d.hour % 12}:${_two(d.minute)}:${_two(d.second)} ${d.hour < 12 ? "AM" : "PM"}';
DateTime _day(DateTime d, [int delta = 0]) =>
    DateTime.utc(d.year, d.month, d.day + delta);

class _Settings {
  String name = '', zone = _device;
  double? lat, lon, altitude;
  bool systemAlarm = false;
  bool hanafi = true;
  bool adjustHeight = false, history = false;
  List<Map<String, dynamic>> recent = [];
  void remember() {
    if (!history) {
      recent.clear();
      return;
    }
    if (!ready) return;
    recent.removeWhere(
      (r) =>
          ((r['lat'] as num) - lat!).abs() < 0.001 &&
          ((r['lon'] as num) - lon!).abs() < 0.001,
    );
    recent.insert(0, {
      'name': name,
      'lat': lat,
      'lon': lon,
      'zone': zone,
      'alt': altitude,
      'adjust': adjustHeight,
    });
    if (recent.length > 8) recent.removeRange(8, recent.length);
  }

  int method = 0;
  List<int> shift = List.filled(5, 0);
  List<bool> alarms = List.filled(5, false);
  bool get ready => lat != null && lon != null;
  DateTime local(DateTime t) => zone == _device
      ? t.toLocal()
      : tz.TZDateTime.from(t, tz.getLocation(zone));
  DateTime get now => local(DateTime.now());
  String encode() => jsonEncode({
    'name': name,
    'zone': zone,
    'lat': lat,
    'lon': lon,
    'alt': altitude,
    'systemAlarm': systemAlarm,
    'hanafi': hanafi,
    'adjust': adjustHeight,
    'history': history,
    'recent': recent,
    'method': method,
    'shift': shift,
    'alarms': alarms,
  });
  _Settings();
  _Settings.read(String raw) {
    final m = jsonDecode(raw) as Map<String, dynamic>;
    name = m['name'];
    zone = m['zone'];
    lat = m['lat'];
    lon = m['lon'];
    altitude = m['alt'];
    systemAlarm = Platform.isIOS && m['systemAlarm'] == true;
    hanafi = m['hanafi'];
    adjustHeight = m['adjust'] == true;
    history = m['history'] == true;
    if (history) recent = List<Map<String, dynamic>>.from(m['recent'] ?? []);
    method = m['method'];
    shift = List<int>.from(m['shift']);
    alarms = List<bool>.from(m['alarms']);
    if (zone != _device) tz.getLocation(zone);
    if (shift.length != 5 || alarms.length != 5 || method < 0 || method > 3) {
      throw const FormatException();
    }
    // Upgrade old settings locally, including the app-wide foreground player.
    if (ready) {
      final resolved = _resolvedZone(lat!, lon!, zone);
      if (resolved == 'Asia/Kolkata') {
        zone = resolved;
        method = 3;
        final preset = _presetHeight(lat!, lon!);
        if ((!adjustHeight && altitude != 0) || altitude == null) {
          altitude = preset;
          adjustHeight = preset != null;
        }
      } else if (method == 3) {
        zone = resolved;
        method = _regional(zone);
      }
    }
  }
}

class _Day {
  final List<DateTime> times;
  final DateTime sunrise, sunset, noon;
  _Day(this.times, this.sunrise, this.sunset, this.noon);
  factory _Day.calculate(_Settings s, DateTime date) {
    final params = switch (s.method) {
      1 => ad.CalculationMethodParameters.muslimWorldLeague(),
      2 => ad.CalculationMethodParameters.egyptian(),
      _ => ad.CalculationMethodParameters.karachi(),
    };
    params.madhab = s.hanafi ? ad.Madhab.hanafi : ad.Madhab.shafi;
    final p = ad.PrayerTimes(
      coordinates: ad.Coordinates(s.lat!, s.lon!),
      date: _day(date),
      calculationParameters: params,
      precision: true,
    );
    var sunrise = p.sunrise, sunset = p.sunset;
    final h = s.altitude ?? 0;
    var dhuhr = p.dhuhr, asr = p.asr;
    // Experimental India profile. Empirical horizon and Hanafi angle,
    // fitted to December 2026 samples. No per-city/time offsets.
    if (s.method == 3) {
      final day = _day(date);
      if (s.lat! < 6 ||
          s.lat! > 38 ||
          s.lon! < 68 ||
          s.lon! > 98 ||
          s.local(day).timeZoneOffset !=
              const Duration(hours: 5, minutes: 30)) {
        throw StateError('Location and time zone do not match.');
      }
      final solar = SolarTime(day, ad.Coordinates(s.lat!, s.lon!));
      DateTime at(double hour) =>
          day.add(Duration(seconds: (hour * 3600).floor()));
      final horizon =
          -(50.30 + 1.76 * math.sqrt(s.adjustHeight ? math.max(0.0, h) : 0.0)) /
          60;
      sunrise = at(solar.hourAngle(horizon, false));
      sunset = at(solar.hourAngle(horizon, true));
      dhuhr = at(solar.transit);
      if (s.hanafi) {
        const rad = math.pi / 180;
        final altitude =
            math.atan(
              1 /
                  (2 +
                      math.tan(
                        (s.lat! - solar.solar.declination!).abs() * rad,
                      )),
            ) /
            rad;
        asr = at(solar.hourAngle(altitude - 0.259, true));
      }
    } else if (s.adjustHeight && h > 0) {
      // A second solar solve gives the two crossings of the depressed horizon.
      // Use these crossings only for sunrise/sunset. The original twilight
      // angles and Asr shadow rule remain unchanged.
      final angle = 50 / 60 + 0.0347 * math.sqrt(h);
      final horizon = ad.CalculationMethodParameters.other()
        ..fajrAngle = angle
        ..ishaAngle = angle;
      final crossings = ad.PrayerTimes(
        coordinates: ad.Coordinates(s.lat!, s.lon!),
        date: _day(date),
        calculationParameters: horizon,
        precision: true,
      );
      if (crossings.fajr.isAfter(sunrise) || crossings.isha.isBefore(sunset)) {
        throw StateError('No reliable elevated horizon crossing.');
      }
      sunrise = crossings.fajr;
      sunset = crossings.isha;
    }
    final maghrib = p.maghrib.add(sunset.difference(p.sunset));
    final raw = [p.fajr, dhuhr, asr, maghrib, p.isha];
    final times = [
      for (int i = 0; i < 5; i++)
        s.local(raw[i].toUtc().add(Duration(minutes: s.shift[i]))),
    ];
    final rise = s.local(sunrise), set = s.local(sunset);
    if (_day(times[1]) != _day(date) ||
        !times.first.isBefore(rise) ||
        !rise.isBefore(times[1]) ||
        !times[1].isBefore(times[2]) ||
        !times[2].isBefore(set) ||
        times[3].isBefore(set) ||
        !times[2].isBefore(times[3]) ||
        !times[3].isBefore(times[4])) {
      throw StateError('Check location, zone or adjustments.');
    }
    final noon = p.dhuhr.toUtc().subtract(
      Duration(
        minutes:
            (params.methodAdjustments[ad.Prayer.dhuhr] ?? 0) +
            (params.adjustments[ad.Prayer.dhuhr] ?? 0),
      ),
    );
    return _Day(times, rise, set, s.local(noon));
  }
}

class _Alerts {
  static final plugin = FlutterLocalNotificationsPlugin();
  static const base = 564000;
  static Future<void>? _init;
  static Future<void> _start() async {
    await plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('ic_mercy_prayer'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  static Future<bool> allow(bool alarm) async {
    if (alarm)
      return await _AudioBridge.channel.invokeMethod<bool>('allow') ?? false;
    await (_init ??= _start());
    if (Platform.isIOS) {
      return await plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, sound: true, badge: false) ??
          false;
    }
    return await plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission() ??
        false;
  }

  static Future<void> refresh(_Settings s) async {
    await (_init ??= _start());
    final now = s.now;
    final events = <(int, int, DateTime)>[];
    if (s.ready && s.alarms.contains(true)) {
      for (int d = 0; d < 10; d++) {
        final day = _Day.calculate(s, _day(now, d));
        for (int i = 0; i < 5; i++) {
          if (s.alarms[i] && day.times[i].isAfter(now)) {
            events.add((base + d * 5 + i, i, day.times[i]));
          }
        }
      }
    }
    if (events.isEmpty) {
      try {
        if (Platform.isIOS) {
          await _AudioBridge.channel.invokeMethod<bool>('schedule', const []);
        }
      } finally {
        for (final n in await plugin.pendingNotificationRequests()) {
          if (n.id >= base && n.id < base + 50) await plugin.cancel(n.id);
        }
      }
      return;
    }
    await _AudioBridge.prepare();
    if (await _AudioBridge.supported()) {
      await _AudioBridge.channel.invokeMethod<bool>('schedule', [
        if (s.systemAlarm)
          for (final e in events)
            {
              'at': e.$3.millisecondsSinceEpoch,
              'name': _names[e.$2],
              'id': e.$1,
            },
      ]);
    } else if (s.systemAlarm) {
      throw StateError('AlarmKit unavailable');
    }
    for (final n in await plugin.pendingNotificationRequests()) {
      if (n.id >= base && n.id < base + 50) await plugin.cancel(n.id);
    }
    if (s.systemAlarm) return;
    for (final e in events) {
      if (!e.$3.isAfter(DateTime.now())) continue;
      await plugin.zonedSchedule(
        e.$1,
        '${_names[e.$2]} · Mercy Oceans',
        'Prayer time · ${_time(e.$3)}',
        tz.TZDateTime.from(e.$3, tz.UTC),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'mercy_adhan_v2',
            'Shaykh Bahauddin Adhan',
            sound: RawResourceAndroidNotificationSound('mercy_bahauddin'),
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            sound: 'mercy_takbir.wav',
            presentSound: false,
          ),
        ),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}

class PrayerTimesPage extends StatefulWidget {
  const PrayerTimesPage({super.key});
  @override
  State<PrayerTimesPage> createState() => _PrayerTimesPageState();
}

class _PrayerTimesPageState extends State<PrayerTimesPage>
    with WidgetsBindingObserver {
  final _prefs = SharedPreferencesAsync();
  final _cache = <DateTime, _Day>{};
  _Settings s = _Settings();
  bool busy = true, loaded = false;
  int tab = 0;
  DateTime? today;
  Timer? timer;
  String warning = '';
  _Day calc(DateTime d) =>
      _cache.putIfAbsent(_day(d), () => _Day.calculate(s, d));
  @override
  void initState() {
    super.initState();
    db.initializeTimeZones();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  bool hideNotes = false, showingNotes = false;
  static const _noteKey = 'mercy.prayer.notes.v1';
  Future<void> _showNotes() async {
    if (!mounted || showingNotes) return;
    showingNotes = true;
    var hide = hideNotes;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialog, update) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 26,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          titlePadding: const EdgeInsets.fromLTRB(22, 12, 8, 0),
          title: Row(
            children: [
              const Icon(Icons.nights_stay_outlined, color: Color(0xff986f22)),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Prayer Times · Notes',
                  style: TextStyle(
                    color: Color(0xff463317),
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Close',
                color: Colors.black87,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(dialog),
              ),
            ],
          ),
          scrollable: true,
          contentPadding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
          content: const DefaultTextStyle(
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 16,
              height: 1.4,
              color: Color(0xff302d29),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Divider(color: Color(0xffe6d9bf)),
                SizedBox(height: 8),
                Text('Prayer times are calculated for your selected location.'),
                SizedBox(height: 12),
                Text('After travelling, tap your area and select Locate me.'),
                SizedBox(height: 12),
                Text(
                  'Please confirm Sehri and Iftar times with your local mosque.',
                ),
                SizedBox(height: 12),
                Text(
                  'Tap a bell for Adhan reminders. Open Prayer Times each week to keep them scheduled.',
                ),
              ],
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
          actions: [
            Row(
              children: [
                Checkbox(
                  value: hide,
                  side: const BorderSide(color: Color(0xff88611b)),
                  activeColor: const Color(0xff88611b),
                  onChanged: (v) => update(() => hide = v ?? false),
                ),
                Expanded(
                  child: InkWell(
                    onTap: () => update(() => hide = !hide),
                    child: const Text(
                      'Don’t show again',
                      style: TextStyle(fontSize: 15, color: Color(0xff4d381a)),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(dialog),
                  child: const Text(
                    'Done',
                    style: TextStyle(
                      color: Color(0xff785319),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    showingNotes = false;
    hideNotes = hide;
    try {
      await _prefs.setBool(_noteKey, hide);
    } catch (_) {
      if (mounted)
        setState(() => warning = 'Could not save your note preference.');
    }
  }

  Future<void> _audioOptions() async {
    final canAlarm = await _AudioBridge.supported();
    if (!mounted) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Asr prayer',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: true, label: Text('Hanafi')),
                    ButtonSegment(value: false, label: Text('Shafiʿi')),
                  ],
                  selected: {s.hanafi},
                  onSelectionChanged: (v) =>
                      Navigator.pop(c, v.first ? 'hanafi' : 'shafi'),
                ),
              ),
              const Divider(height: 32),
              const Text(
                'Shaykh Bahauddin',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
              ),
              const SizedBox(height: 8),
              Text(
                Platform.isIOS
                    ? (s.systemAlarm
                          ? 'System alarms use the opening Takbirs. They can sound even in Silent mode or Focus.'
                          : 'The full Adhan plays while Mercy Oceans is open. A shorter notification plays when the phone is locked or the app is in the background.')
                    : 'Your phone controls notification playback and may shorten or delay the Adhan.',
              ),
              ListTile(
                leading: const Icon(Icons.play_circle_outline),
                title: const Text('Play full Adhan'),
                onTap: () => Navigator.pop(c, 'play'),
              ),
              if (s.ready) ...[
                ListTile(
                  leading: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Enable all five prayers'),
                  onTap: () => Navigator.pop(c, 'all'),
                ),
                ListTile(
                  leading: const Icon(Icons.notifications_off_outlined),
                  title: const Text('Turn off all reminders'),
                  onTap: () => Navigator.pop(c, 'off'),
                ),
                if (canAlarm)
                  SwitchListTile(
                    value: s.systemAlarm,
                    title: const Text('Use iPhone alarms'),
                    subtitle: const Text(
                      'Use the opening Takbirs instead of regular reminders. Alarms can sound through Silent mode and Focus.',
                    ),
                    onChanged: (_) => Navigator.pop(c, 'mode'),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'play') {
      _AdhanHostState.active?.play('Adhan · Shaykh Bahauddin');
      return;
    }
    final next = _Settings.read(s.encode());
    if (choice == 'hanafi' || choice == 'shafi') {
      next.hanafi = choice == 'hanafi';
      await _save(next);
      return;
    }
    if (choice == 'mode') {
      next.systemAlarm = !next.systemAlarm;
    } else {
      next.alarms = List.filled(5, choice == 'all');
    }
    await _save(next, ask: next.alarms.contains(true));
  }

  Future<void> _load() async {
    try {
      final data = await _prefs.getString(_key);
      if (data != null) s = _Settings.read(data);
    } catch (_) {
      warning = 'Could not read your settings. Please select a location.';
    }
    if (!mounted) return;
    try {
      hideNotes = await _prefs.getBool(_noteKey) ?? false;
    } catch (_) {}
    if (!mounted) return;
    if (!hideNotes)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) _showNotes();
      });
    _AdhanHostState.active?.update(s);
    today = _day(s.now);
    setState(() {
      busy = false;
      loaded = true;
    });
    _tick();
    if (s.ready) await _sync();
  }

  void _tick() {
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final day = _day(s.now);
      if (day != today) {
        today = day;
        _cache.clear();
        if (!busy && !choosing && !showingNotes && s.alarms.contains(true))
          _sync();
      }
      setState(() {});
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!loaded) return;
    if (state == AppLifecycleState.resumed) {
      _cache.clear();
      today = _day(s.now);
      _tick();
      setState(() {});
      if (!busy && !choosing && !showingNotes && s.alarms.contains(true))
        _sync();
    } else {
      timer?.cancel();
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _sync() async {
    if (busy || !mounted) return;
    setState(() {
      busy = true;
      warning = '';
    });
    try {
      await _Alerts.refresh(s);
    } catch (_) {
      warning =
          'Could not refresh reminders. Check notification permission and reopen Prayer Times.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _save(_Settings value, {bool ask = false}) async {
    if (busy || !mounted) return;
    setState(() {
      busy = true;
      warning = '';
    });
    final schedule = s.alarms.contains(true) || value.alarms.contains(true);
    try {
      if (value.ready) {
        _Day.calculate(value, value.now);
        _Day.calculate(value, _day(value.now, 1));
      }
      if (ask && !await _Alerts.allow(value.systemAlarm)) {
        warning =
            'Allow alarms or notifications in Settings to enable this sound.';
        return;
      }
      await _prefs.setString(_key, value.encode());
      s = value;
      if (!s.alarms.contains(true)) await _AdhanHostState.active?.stop();
      _AdhanHostState.active?.update(s);
      _cache.clear();
      today = _day(s.now);
      if (schedule) {
        try {
          await _Alerts.refresh(s);
        } catch (_) {
          warning =
              'Reminder update failed. Reopen Prayer Times and check your notification settings.';
        }
      }
    } catch (_) {
      warning =
          'Could not apply changes. Check the location, time zone and offsets.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  bool choosing = false;
  Future<void> _edit() async {
    choosing = true;
    final value = await Navigator.of(context).push<_Settings>(
      MaterialPageRoute(builder: (_) => _Options(_Settings.read(s.encode()))),
    );
    choosing = false;
    if (value != null && mounted) await _save(value);
  }

  Widget _card(List<Widget> children, {int? shade}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: shade == null
            ? (dark ? AppColors.darkSurface : AppColors.lightSurface)
            : null,
        gradient: shade == null
            ? null
            : AppGradients.cardGradient(index: shade, isDark: dark),
        borderRadius: BorderRadius.circular(20),
        boxShadow: dark
            ? AppShadows.cardShadowDark
            : AppShadows.cardShadowLight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _line(String name, DateTime t, {String? detail, int? id}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          if (id != null) ...[
            Icon(_icons[id], size: 19),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                if (detail != null)
                  Text(detail, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Text(_time(t), style: const TextStyle(fontWeight: FontWeight.w600)),
          if (id != null)
            IconButton(
              tooltip: '${s.alarms[id] ? "Disable" : "Enable"} $name reminder',
              onPressed: busy
                  ? null
                  : () {
                      final next = _Settings.read(s.encode());
                      next.alarms[id] = !next.alarms[id];
                      _save(next, ask: next.alarms[id]);
                    },
              icon: Icon(
                s.alarms[id]
                    ? Icons.notifications_active
                    : Icons.notifications_none,
                color: s.alarms[id] ? AppColors.gold : null,
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _daily() {
    final now = s.now;
    final d = calc(now), next = calc(_day(now, 1)), prev = calc(_day(now, -1));
    final events = [
      for (final item in [prev, d, next])
        for (int i = 0; i < 5; i++) (i, item.times[i]),
    ];
    events.sort((a, b) => a.$2.compareTo(b.$2));
    final event = events.firstWhere((e) => e.$2.isAfter(now));
    final secs = (event.$2.difference(now).inMilliseconds / 1000).ceil();
    final beforeDawn = now.isBefore(d.times.first);
    final dusk = beforeDawn ? prev.sunset : d.sunset;
    final dawn = beforeDawn ? d.times.first : next.times.first;
    final night = dawn.difference(dusk).inSeconds;
    return [
      _card([
        Text(_date(now), textAlign: TextAlign.center),
        const SizedBox(height: 12),
        Text(
          'Next · ${_names[event.$1]} at ${_time(event.$2)}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '${_two(secs ~/ 3600)}:${_two(secs ~/ 60 % 60)}:${_two(secs % 60)}',
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
              fontSize: 38,
            ),
          ),
        ),
        Text(
          'Sunrise  ${_time(d.sunrise)}\nSunset  ${_time(d.sunset)}',
          textAlign: TextAlign.center,
        ),
      ], shade: 4),
      if (tab == 0) ...[
        _card([
          for (int i = 0; i < 5; i++) ...[
            if (i != 0) const Divider(height: 1),
            _line(
              _names[i],
              d.times[i],
              id: i,
              detail: i == 2 ? (s.hanafi ? 'Hanafi' : 'Shafiʿi') : null,
            ),
          ],
        ]),
      ] else ...[
        _card([
          _line('Sehri ends', d.times.first, detail: 'Fajr'),
          _line('Sunrise', d.sunrise),
          _line(
            'Ishraq / Chasht estimate',
            d.sunrise.add(const Duration(minutes: 20)),
            detail: '20 min after sunrise',
          ),
          _line(
            'Dahwa-e-Kubra',
            d.times.first.add(
              Duration(
                seconds: d.sunset.difference(d.times.first).inSeconds ~/ 2,
              ),
            ),
            detail: 'Fajr to sunset midpoint',
          ),
          _line('Solar noon', d.noon, detail: 'Zawal reference'),
          if (d.sunset
              .subtract(const Duration(minutes: 20))
              .isAfter(d.times[2]))
            _line(
              'Avoid Delay',
              d.sunset.subtract(const Duration(minutes: 20)),
              detail: '20 min before sunset',
            ),
          _line('Sunset', d.sunset),
          _line(
            'Iftar',
            d.times[3].isBefore(d.sunset) ? d.sunset : d.times[3],
            detail: 'No earlier than sunset',
          ),
        ]),
        _card([
          Text(
            beforeDawn ? 'Current night' : 'Tonight',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          _line('Night midpoint', dusk.add(Duration(seconds: night ~/ 2))),
          _line(
            'Last third begins',
            dusk.add(Duration(seconds: night * 2 ~/ 3)),
            detail: 'Tahajjud',
          ),
          _line('Fajr', dawn, detail: _date(dawn)),
        ], shade: 3),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final widgets = <Widget>[];
    if (busy) widgets.add(const LinearProgressIndicator());
    if (loaded && s.ready && s.method == 3 && s.altitude == null) {
      widgets.add(
        _card([
          const Text(
            'Elevation unavailable. Sunrise and sunset are estimates. Select your location again when online.',
          ),
        ], shade: 9),
      );
    }
    if (warning.isNotEmpty) widgets.add(_card([Text(warning)], shade: 9));
    if (loaded && !s.ready) {
      widgets.add(
        _card([
          const Icon(Icons.access_time_rounded, size: 48),
          const SizedBox(height: 16),
          const Text(
            'Prayer times for your area',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          const Text(
            'Choose your city or use GPS once. Times are calculated on this phone and work offline after setup.',
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: busy ? null : _edit,
            icon: const Icon(Icons.place_outlined),
            label: const Text('Choose location'),
          ),
        ], shade: 4),
      );
    } else if (loaded) {
      widgets.add(
        _card([
          ListTile(
            contentPadding: EdgeInsets.zero,
            onTap: busy ? null : _edit,
            leading: const Icon(Icons.place_outlined),
            trailing: const Icon(Icons.chevron_right),
            title: Text(
              s.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ]),
      );
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 0, label: Text('Fard')),
              ButtonSegment(value: 1, label: Text('Other')),
            ],
            selected: {tab},
            onSelectionChanged: (v) => setState(() => tab = v.first),
          ),
        ),
      );
      try {
        widgets.addAll(_daily());
      } catch (_) {
        widgets.add(
          _card([
            const Text(
              'Timings unavailable. Please select your location again.',
            ),
            TextButton(
              onPressed: busy ? null : _edit,
              child: const Text('Select location'),
            ),
          ]),
        );
      }
    }
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: const FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('Prayer Times'),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: 'Asr and Adhan',
              onPressed: busy ? null : _audioOptions,
              icon: const Icon(Icons.volume_up_outlined),
            ),
            IconButton(
              tooltip: 'Prayer notes',
              onPressed: loaded && !busy ? _showNotes : null,
              icon: const Icon(Icons.info_outline),
            ),
          ],
        ),
        body: Container(
          decoration: BoxDecoration(
            gradient: dark
                ? AppGradients.darkBackground
                : AppGradients.lightBackground,
          ),
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
              children: widgets,
            ),
          ),
        ),
      ),
    );
  }
}

// Mapzen Terrarium zoom 12. Only the tile index is sent to the tile host.
(int, int, int, int) _tile(double lat, double lon) {
  if (!lat.isFinite ||
      !lon.isFinite ||
      lat < 6 ||
      lat > 38 ||
      lon < 68 ||
      lon > 98)
    throw const FormatException();
  final phi = lat * math.pi / 180;
  final u = ((lon + 180) / 360 * 4096 * 256).floor();
  final v =
      ((1 - math.log(math.tan(phi) + 1 / math.cos(phi)) / math.pi) * 2048 * 256)
          .floor();
  return (u ~/ 256, v ~/ 256, u % 256, v % 256);
}

Future<double> _ground(double lat, double lon) async {
  final (x, y, col, row) = _tile(lat, lon);
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    final uri = Uri.https(
      's3.amazonaws.com',
      '/elevation-tiles-prod/terrarium/12/$x/$y.png',
    );
    final request = await client
        .getUrl(uri)
        .timeout(const Duration(seconds: 7));
    request.followRedirects = false;
    final response = await request.close().timeout(const Duration(seconds: 8));
    if (response.statusCode != 200 || response.contentLength > 600000)
      throw const FormatException();
    final buffer = BytesBuilder(copy: false);
    await for (final chunk in response.timeout(const Duration(seconds: 6))) {
      if (buffer.length + chunk.length > 600000) throw const FormatException();
      buffer.add(chunk);
    }
    final png = buffer.takeBytes();
    final header = ByteData.sublistView(png);
    if (png.length < 32 ||
        header.getUint32(0) != 0x89504e47 ||
        header.getUint32(16) != 256 ||
        header.getUint32(20) != 256)
      throw const FormatException();
    final codec = await ui.instantiateImageCodec(png);
    try {
      final frame = await codec.getNextFrame();
      try {
        final bytes = await frame.image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        final i = (row * 256 + col) * 4;
        if (bytes == null || bytes.getUint8(i + 3) != 255)
          throw const FormatException();
        final metres =
            bytes.getUint8(i) * 256 +
            bytes.getUint8(i + 1) +
            bytes.getUint8(i + 2) / 256 -
            32768;
        if (metres < 0 || metres > 9000) throw const FormatException();
        return metres;
      } finally {
        frame.image.dispose();
      }
    } finally {
      codec.dispose();
    }
  } finally {
    client.close(force: true);
  }
}

typedef _Place = ({String name, double lat, double lon, double? metres});
const _cities = <_Place>[
  (name: 'Mumbai, India', lat: 19.072, lon: 72.882, metres: 26.24 * 0.3048),
  (name: 'Delhi, India', lat: 28.651, lon: 77.231, metres: 744.75 * 0.3048),
  (
    name: 'Bangalore, India',
    lat: 12.971,
    lon: 77.593,
    metres: 2998.68 * 0.3048,
  ),
];

String _zoneFor(double x, double y) {
  final zone = latLngToTimezoneString(x, y);
  if (zone == 'unknown' || zone.isEmpty) throw const FormatException();
  tz.getLocation(zone);
  return zone == 'Asia/Calcutta' ? 'Asia/Kolkata' : zone;
}

String _resolvedZone(double lat, double lon, String saved) {
  try {
    return _zoneFor(lat, lon);
  } catch (_) {
    if (saved == _device) return saved;
    return saved == 'Asia/Calcutta' ? 'Asia/Kolkata' : saved;
  }
}

double? _presetHeight(double x, double y) {
  for (final city in _cities) {
    if ((city.lat - x).abs() < 0.000001 && (city.lon - y).abs() < 0.000001)
      return city.metres;
  }
  return null;
}

Future<double?> _elevation(
  double x,
  double y,
  double? cached,
  Future<double> Function(double, double) fetch,
) async {
  if (cached != null && cached.isFinite && cached >= 0 && cached <= 9000)
    return cached;
  final preset = _presetHeight(x, y);
  if (preset != null) return preset;
  try {
    final metres = await fetch(x, y).timeout(const Duration(seconds: 10));
    if (metres.isFinite && metres >= 0 && metres <= 9000) return metres;
  } catch (_) {}
  return null;
}

int _regional(String z) {
  if (z == 'Asia/Kolkata' || z == 'Asia/Calcutta') return 3;
  if ([
    'Asia/Karachi',
    'Asia/Dhaka',
    'Asia/Colombo',
    'Asia/Kathmandu',
    'Asia/Katmandu',
    'Asia/Kabul',
  ].contains(z))
    return 0;
  if (z == 'Africa/Cairo') return 2;
  return 1;
}

class _Options extends StatefulWidget {
  const _Options(this.value);
  final _Settings value;
  @override
  State<_Options> createState() => _OptionsState();
}

class _OptionsState extends State<_Options> {
  late final s = widget.value;
  final query = TextEditingController(), country = TextEditingController();
  int mode = 2;
  bool working = false;
  String message = '';
  List<_Place> results = [];
  _Place? picked;
  @override
  void dispose() {
    query.dispose();
    country.dispose();
    super.dispose();
  }

  String _label(geo.Placemark a) =>
      [a.subLocality, a.locality, a.administrativeArea, a.country]
          .whereType<String>()
          .map((w) => w.trim())
          .where((w) => w.isNotEmpty)
          .toSet()
          .join(', ');

  Future<void> _run(Future<void> Function() action) async {
    if (working) return;
    FocusScope.of(context).unfocus();
    setState(() {
      working = true;
      message = '';
    });
    try {
      await action();
    } catch (_) {
      message =
          'Couldn’t find this location. Try a nearby city or a recent place.';
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  Future<void> _locate() async {
    picked = null;
    if (!await Geolocator.isLocationServiceEnabled()) {
      message = 'Turn on Location Services or use Manual.';
      return;
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied)
      perm = await Geolocator.requestPermission();
    if (perm != LocationPermission.whileInUse &&
        perm != LocationPermission.always) {
      message = 'Allow location in your phone settings or use Manual.';
      return;
    }
    if (!mounted) return;
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    if (!mounted) return;
    var name = 'GPS location';
    try {
      final a =
          (await geo
                  .placemarkFromCoordinates(pos.latitude, pos.longitude)
                  .timeout(const Duration(seconds: 6)))
              .first;
      final label = _label(a);
      if (label.isNotEmpty) name = label;
    } catch (_) {}
    picked = (name: name, lat: pos.latitude, lon: pos.longitude, metres: null);
  }

  Future<void> _search() async {
    results = [];
    picked = null;
    final text = query.text.trim(), region = country.text.trim();
    if (text.isEmpty) {
      message = 'Enter a city or neighbourhood.';
      return;
    }
    final key = text.toLowerCase();
    if (['', 'india', 'in'].contains(region.toLowerCase())) {
      for (final c in _cities) {
        if (c.name.split(',').first.toLowerCase() == key ||
            (key == 'bengaluru' && c.name.startsWith('Bangalore'))) {
          results = [c];
          return;
        }
      }
    }
    final q = [text, if (region.isNotEmpty) region].join(', ');
    final points = await geo
        .locationFromAddress(q)
        .timeout(const Duration(seconds: 12));
    if (!mounted) return;
    final places = await Future.wait(
      points.take(4).map((p) async {
        var label = q;
        try {
          final a =
              (await geo
                      .placemarkFromCoordinates(p.latitude, p.longitude)
                      .timeout(const Duration(seconds: 5)))
                  .first;
          final display = _label(a);
          if (display.isNotEmpty) label = display;
        } catch (_) {}
        return (
          name: label,
          lat: p.latitude,
          lon: p.longitude,
          metres: null as double?,
        );
      }),
    );
    final names = <String>{};
    results = places.where((r) => names.add(r.name)).toList();
    if (results.isEmpty) message = 'No matches. Try adding the country.';
  }

  Future<void> _choose(_Place place, {Map<String, dynamic>? saved}) async {
    final next = _Settings.read(s.encode());
    final x = place.lat, y = place.lon;
    final savedZone = saved?['zone'] as String?;
    final z = savedZone == null || savedZone == _device
        ? _zoneFor(x, y)
        : _resolvedZone(x, y, savedZone);
    final method = _regional(z);
    final same =
        s.ready && (s.lat! - x).abs() < 0.00001 && (s.lon! - y).abs() < 0.00001;
    double? h = saved?['adjust'] == false ? null : place.metres;
    if (method == 3) {
      if (same && (s.adjustHeight || s.altitude == 0)) h ??= s.altitude;
      h = await _elevation(x, y, h, _ground);
    }
    if (!mounted) return;
    next
      ..lat = x
      ..lon = y
      ..name = place.name
      ..zone = z
      ..method = method
      ..altitude = h
      ..adjustHeight = h != null && h > 0;
    if (!same || s.method != method) next.shift = List.filled(5, 0);
    try {
      final now = next.now;
      for (int i = -1; i < 10; i++) {
        _Day.calculate(next, _day(now, i));
      }
    } catch (_) {
      message =
          'Reliable times aren’t available for this place. Try another location.';
      return;
    }
    next.remember();
    Navigator.pop(context, next);
  }

  Future<void> _clear() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Clear all locations and stop prayer reminders?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Clear all'),
          ),
        ],
      ),
    );
    if (yes == true && mounted)
      Navigator.pop(
        context,
        _Settings()
          ..hanafi = s.hanafi
          ..history = s.history,
      );
  }

  void _history(bool enabled, {int? remove}) {
    s.history = enabled;
    if (remove != null) {
      s.recent.removeAt(remove);
    } else {
      s.remember();
    }
    Navigator.pop(context, s);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text('Select Location'),
        actions: [
          IconButton(
            tooltip: 'Location privacy',
            icon: const Icon(Icons.privacy_tip_outlined),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (c) => AlertDialog(
                scrollable: true,
                title: const Text('Location privacy'),
                content: const Text(
                  'Your phone’s place service may receive your coordinates or search. For locations in India without a saved height, the app requests a terrain map from Amazon S3. The request reveals the surrounding area and your IP address. The phone reads the height from the map. Your selected location and any recent places are saved on this device.\n\nMapzen Terrain Tiles on AWS. Global GMTED2010 and SRTM terrain data courtesy of the U.S. Geological Survey.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(c),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: dark
              ? AppGradients.darkBackground
              : AppGradients.lightBackground,
        ),
        child: SafeArea(
          child: AbsorbPointer(
            absorbing: working,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
              children: [
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 0, label: Text('Recent')),
                    ButtonSegment(value: 1, label: Text('Manual')),
                    ButtonSegment(value: 2, label: Text('Auto')),
                  ],
                  selected: {mode},
                  onSelectionChanged: (v) {
                    FocusScope.of(context).unfocus();
                    setState(() {
                      mode = v.first;
                      message = '';
                    });
                  },
                ),
                const SizedBox(height: 24),
                if (mode == 2) ...[
                  const Icon(Icons.my_location, size: 44),
                  const SizedBox(height: 14),
                  const Text(
                    'Find prayer times for your current location.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    icon: const Icon(Icons.my_location),
                    label: const Text('Locate me'),
                    onPressed: () => _run(_locate),
                  ),
                  if (picked != null) ...[
                    const SizedBox(height: 20),
                    Text(
                      picked!.name,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => _run(() => _choose(picked!)),
                      child: const Text('Done'),
                    ),
                  ],
                ] else if (mode == 1) ...[
                  TextField(
                    controller: country,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Country (optional)',
                    ),
                    onChanged: (_) => setState(() => results = []),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: query,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _run(_search),
                    onChanged: (_) => setState(() => results = []),
                    decoration: InputDecoration(
                      labelText: 'City or neighbourhood',
                      suffixIcon: IconButton(
                        tooltip: 'Search',
                        icon: const Icon(Icons.search),
                        onPressed: () => _run(_search),
                      ),
                    ),
                  ),
                  for (final place in results)
                    ListTile(
                      leading: const Icon(Icons.place_outlined),
                      title: Text(place.name),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _run(() => _choose(place)),
                    ),
                ] else ...[
                  if (!s.history) ...[
                    const Text(
                      'Keep up to eight recent places on this phone?',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => _history(true),
                      child: const Text('Remember places'),
                    ),
                  ] else ...[
                    if (s.recent.isEmpty)
                      const Text(
                        'No recent places yet.',
                        textAlign: TextAlign.center,
                      ),
                    for (int i = 0; i < s.recent.length; i++)
                      ListTile(
                        leading: const Icon(Icons.history),
                        title: Text(s.recent[i]['name'] as String),
                        trailing: IconButton(
                          tooltip: 'Remove from recent places',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _history(true, remove: i),
                        ),
                        onTap: () => _run(() async {
                          final r = s.recent[i];
                          await _choose((
                            name: r['name'] as String,
                            lat: (r['lat'] as num).toDouble(),
                            lon: (r['lon'] as num).toDouble(),
                            metres: (r['alt'] as num?)?.toDouble(),
                          ), saved: r);
                        }),
                      ),
                    TextButton(
                      onPressed: () => _history(false),
                      child: const Text(
                        'Forget history and stop saving places',
                      ),
                    ),
                  ],
                  if (s.ready || s.recent.isNotEmpty)
                    TextButton(
                      onPressed: _clear,
                      child: const Text('Clear locations and reminders'),
                    ),
                ],
                const SizedBox(height: 12),
                Text(
                  'An online map may use your approximate area to estimate elevation in India.',
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                if (working) ...[
                  const SizedBox(height: 14),
                  const LinearProgressIndicator(),
                ],
                if (message.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Text(message, textAlign: TextAlign.center),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AudioBridge {
  static const channel = MethodChannel('mercy/adhan');
  static Future<bool> supported() async {
    if (!Platform.isIOS) return false;
    try {
      return await channel.invokeMethod<bool>('available') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> prepare() async {
    if (!Platform.isIOS) return;
    final dir = Directory('${(await getLibraryDirectory()).path}/Sounds');
    await dir.create(recursive: true);
    final f = File('${dir.path}/mercy_takbir.wav');
    final data = await rootBundle.load('assets/audio/mercy_takbir.wav');
    if (!await f.exists() || await f.length() != data.lengthInBytes) {
      await f.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
    }
  }
}

// App-wide foreground player. iOS background delivery is handled by the OS.
class MercyAdhanHost extends StatefulWidget {
  const MercyAdhanHost({super.key, required this.child});
  final Widget child;
  @override
  State<MercyAdhanHost> createState() => _AdhanHostState();
}

class _AdhanHostState extends State<MercyAdhanHost>
    with WidgetsBindingObserver {
  static _AdhanHostState? active;
  final player = AudioPlayer();
  Timer? timer;
  int generation = 0;
  String? title;
  _Settings? prefs;
  @override
  void initState() {
    super.initState();
    active = this;
    WidgetsBinding.instance.addObserver(this);
    _AudioBridge.channel.setMethodCallHandler((call) async {
      if (call.method == 'volumeChanged') await stop();
    });
    if (Platform.isIOS) {
      db.initializeTimeZones();
      _read();
    }
  }

  Future<void> _read() async {
    try {
      final old = prefs;
      final raw = await SharedPreferencesAsync().getString(_key);
      if (mounted && old == prefs && raw != null) update(_Settings.read(raw));
    } catch (_) {}
  }

  void update(_Settings s) {
    prefs = s;
    timer?.cancel();
    if (!Platform.isIOS ||
        s.systemAlarm ||
        !s.ready ||
        !s.alarms.contains(true))
      return;
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed)
      return;
    try {
      final now = s.now;
      final events = <(DateTime, int)>[];
      for (final delta in [-1, 0, 1]) {
        final day = _Day.calculate(s, _day(now, delta));
        for (int i = 0; i < 5; i++) {
          if (s.alarms[i] && day.times[i].isAfter(now))
            events.add((day.times[i], i));
        }
      }
      events.sort((a, b) => a.$1.compareTo(b.$1));
      if (events.isEmpty) return;
      final event = events.first;
      timer = Timer(
        event.$1.difference(now) + const Duration(milliseconds: 80),
        () {
          if (!mounted ||
              WidgetsBinding.instance.lifecycleState !=
                  AppLifecycleState.resumed)
            return;
          final elapsed = s.now.difference(event.$1).inSeconds;
          if (elapsed >= 0 && elapsed < 5)
            unawaited(play('${_names[event.$2]} · Adhan'));
          update(s);
        },
      );
    } catch (_) {
      timer?.cancel();
    }
  }

  Future<void> play(String label) async {
    if (!mounted) return;
    final token = ++generation;
    setState(() => title = label);
    try {
      await player.stop();
      if (!mounted || generation != token) return;
      await player.setAsset('assets/audio/mercy_bahauddin.mp3');
      if (!mounted || generation != token) return;
      await player.play();
    } catch (_) {
      if (mounted && token == generation)
        setState(() => title = 'Unable to play Adhan');
      await Future<void>.delayed(const Duration(seconds: 2));
    } finally {
      if (mounted && generation == token) await stop();
    }
  }

  Future<void> stop() async {
    if (title == null || !mounted) return;
    generation++;
    setState(() => title = null);
    await player.stop();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (prefs != null) update(prefs!);
    } else {
      timer?.cancel();
      if (state == AppLifecycleState.paused ||
          state == AppLifecycleState.hidden)
        unawaited(stop());
    }
  }

  @override
  void dispose() {
    generation++;
    timer?.cancel();
    active = null;
    WidgetsBinding.instance.removeObserver(this);
    _AudioBridge.channel.setMethodCallHandler(null);
    unawaited(player.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      widget.child,
      if (title != null)
        Positioned(
          left: 14,
          right: 14,
          bottom: 12,
          child: SafeArea(
            child: Material(
              color: const Color(0xff342a1d),
              elevation: 10,
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.graphic_eq, color: Colors.amber),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: stop,
                      child: const Text(
                        'Stop',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
