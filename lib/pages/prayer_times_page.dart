import 'dart:typed_data' show ByteData, Uint8List, Endian;
import 'dart:isolate' show Isolate;

import 'package:url_launcher/url_launcher.dart' show launchUrl, LaunchMode;
import 'package:lat_lng_to_timezone/lat_lng_to_timezone.dart'
    show latLngToTimezoneString;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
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
  bool endReminder = true;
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
    'endReminder': endReminder,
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
    endReminder = m['endReminder'] != false;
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
      } else {
        zone = resolved;
        method = _regional(zone);
      }
    }
  }
}

bool _saudiRamadanEvening(DateTime date) {
  // Umm al-Qura projected sunset boundaries, 1445–1500 AH.
  // Moon sighting announcements can differ by a day.
  const intervals = [
    (20240310, 20240409),
    (20250228, 20250329),
    (20260217, 20260319),
    (20270207, 20270308),
    (20280127, 20280225),
    (20290115, 20290213),
    (20300104, 20300203),
    (20301225, 20310123),
    (20311214, 20320113),
    (20321203, 20330101),
    (20331122, 20331222),
    (20341111, 20341211),
    (20351031, 20351130),
    (20361019, 20361118),
    (20371009, 20371107),
    (20380929, 20381028),
    (20390918, 20391018),
    (20400906, 20401006),
    (20410827, 20410925),
    (20420816, 20420914),
    (20430805, 20430903),
    (20440725, 20440823),
    (20450714, 20450813),
    (20460704, 20460802),
    (20470623, 20470723),
    (20480611, 20480711),
    (20490601, 20490630),
    (20500521, 20500619),
    (20510510, 20510609),
    (20520429, 20520528),
    (20530419, 20530518),
    (20540408, 20540508),
    (20550328, 20550427),
    (20560316, 20560415),
    (20570305, 20570404),
    (20580223, 20580324),
    (20590213, 20590314),
    (20600202, 20600303),
    (20610122, 20610220),
    (20620111, 20620209),
    (20621231, 20630129),
    (20631220, 20640119),
    (20641208, 20650107),
    (20651128, 20651227),
    (20661118, 20661217),
    (20671107, 20671207),
    (20681026, 20681125),
    (20691015, 20691114),
    (20701004, 20701103),
    (20710924, 20711023),
    (20720912, 20721012),
    (20730902, 20731001),
    (20740822, 20740921),
    (20750812, 20750910),
    (20760731, 20760829),
    (20770720, 20770818),
  ];
  final key = date.year * 10000 + date.month * 100 + date.day;
  return intervals.any((p) => key >= p.$1 && key < p.$2);
}

// Use one twilight profile independent of the Asr preference.
bool _useSolarProfile(_Settings s) => s.zone != 'Asia/Riyadh';

ad.CalculationParameters _regionalParams(_Settings s, DateTime date) {
  if (_useSolarProfile(s)) {
    return ad.CalculationMethodParameters.karachi();
  }
  return ad.CalculationMethodParameters.ummAlQura()
    ..ishaInterval = _saudiRamadanEvening(date) ? 120 : 90;
}

class _Day {
  final List<DateTime> times;
  final DateTime sunrise, sunset, noon;
  _Day(this.times, this.sunrise, this.sunset, this.noon);
  factory _Day.calculate(_Settings s, DateTime date) {
    final params = _regionalParams(s, date);
    params.madhab = s.hanafi ? ad.Madhab.hanafi : ad.Madhab.shafi;
    if (s.lat!.abs() > 48) {
      params.highLatitudeRule = ad.HighLatitudeRule.twilightAngle;
    }
    final coords = ad.Coordinates(s.lat!, s.lon!);
    ad.PrayerTimes calculateFor(DateTime solarDate) {
      if (s.lat!.abs() > 64) {
        for (final offset in [-1, 0, 1]) {
          if (!SolarTime(_day(solarDate, offset), coords).hasSunriseAndSunset) {
            throw StateError('Polar conditions. Check a local timetable.');
          }
        }
      }
      return ad.PrayerTimes(
        coordinates: coords,
        date: solarDate,
        calculationParameters: params,
        precision: true,
      );
    }

    var solarDate = _day(date);
    var p = calculateFor(solarDate);
    final difference = solarDate.difference(_day(s.local(p.dhuhr))).inDays;
    if (difference != 0 && s.method != 3) {
      solarDate = _day(solarDate, difference);
      p = calculateFor(solarDate);
    }
    var sunrise = p.sunrise, sunset = p.sunset;
    final h = s.altitude ?? 0;
    var dhuhr = p.dhuhr, asr = p.asr;
    if (_useSolarProfile(s)) {
      final day = solarDate;
      if (s.method == 3 &&
          (s.lat! < 6 ||
              s.lat! > 38 ||
              s.lon! < 68 ||
              s.lon! > 98 ||
              s.local(day).timeZoneOffset !=
                  const Duration(hours: 5, minutes: 30))) {
        throw StateError('Location and time zone do not match.');
      }
      final solar = SolarTime(day, ad.Coordinates(s.lat!, s.lon!));
      DateTime at(double hour) =>
          day.add(Duration(seconds: (hour * 3600).floor()));
      final horizon =
          -(50.30 + 1.76 * math.sqrt(s.adjustHeight ? math.max(0.0, h) : 0.0)) /
          60;
      final dec = solar.solar.declination!;
      if ((s.lat! - dec).abs() >= 90 - horizon ||
          (s.lat! + dec).abs() >= 90 + horizon) {
        throw StateError('Polar conditions. Check a local timetable.');
      }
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
        date: solarDate,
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
    final isha = _useSolarProfile(s)
        ? p.isha
        : p.isha.add(sunset.difference(p.sunset));
    final raw = [p.fajr, dhuhr, asr, maghrib, isha];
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

// Each entry marks the start of a new display state. Sunrise ends Fajr.
// Include adjacent dates for Isha across midnight and late summer twilight.
({int? active, int label, DateTime until, DateTime? start}) _mercyClock(
  DateTime now,
  _Day prev,
  _Day day,
  _Day next,
) {
  final boundaries = <(DateTime, int)>[];
  for (final item in [prev, day, next]) {
    boundaries.add((item.sunrise, -1));
    if (item.sunset.isBefore(item.times[3])) {
      boundaries.add((item.sunset, -1));
    }
    for (int i = 0; i < 5; i++) {
      boundaries.add((item.times[i], i));
    }
  }
  boundaries.sort((a, b) => a.$1.compareTo(b.$1));
  final index = boundaries.indexWhere((b) => b.$1.isAfter(now));
  if (index < 1) {
    throw StateError('No countdown boundary');
  }
  final current = boundaries[index - 1];
  final upcoming = boundaries[index];
  if (current.$2 < 0) {
    return (active: null, label: upcoming.$2, until: upcoming.$1, start: null);
  }
  return (
    active: current.$2,
    label: current.$2,
    until: upcoming.$1,
    start: current.$1,
  );
}

typedef _ClosingAlert = ({int id, int prayer, DateTime at, DateTime end});

List<_ClosingAlert> _closingAlerts(
  _Settings s,
  DateTime now,
  Map<int, _Day> days,
) {
  final alerts = <_ClosingAlert>[];
  if (!s.endReminder || !s.ready) {
    return alerts;
  }
  for (final entry in days.entries) {
    final day = entry.value;
    final ends = <DateTime?>[
      day.sunrise,
      day.times[2],
      day.sunset,
      day.times[4],
      days[entry.key + 1]?.times.first,
    ];
    for (int i = 0; i < 5; i++) {
      final end = ends[i];
      if (!s.alarms[i] || end == null) {
        continue;
      }
      final at = end.subtract(const Duration(minutes: 20));
      if (at.isAfter(now) && at.isAfter(day.times[i])) {
        alerts.add((
          id: 564100 + (entry.key + 1) * 5 + i,
          prayer: i,
          at: at,
          end: end,
        ));
      }
    }
  }
  alerts.sort((a, b) => a.at.compareTo(b.at));
  return alerts;
}

bool _prayerId(int id) =>
    (id >= 564000 && id < 564050) || (id >= 564100 && id < 564155);

List<Map<String, Object>> _renewalPlan(_Settings s, DateTime now) {
  if (!s.ready || !s.alarms.contains(true)) {
    return [];
  }
  final days = <int, _Day>{};
  for (int d = -1; d < 35; d++) {
    try {
      days[d] = _Day.calculate(s, _day(now, d));
    } on StateError {
      if (d < 0) {
        continue;
      }
      if (d < 2) {
        rethrow;
      }
      break;
    }
  }
  final rows = <Map<String, Object>>[];
  void add(
    DateTime t,
    int prayer,
    bool ending,
    String title,
    String body,
    String payload,
  ) {
    if (!t.isAfter(now)) {
      return;
    }
    final local = s.local(t);
    final noon = s.zone == _device
        ? DateTime(local.year, local.month, local.day - 1, 13)
        : tz.TZDateTime(
            tz.getLocation(s.zone),
            local.year,
            local.month,
            local.day - 1,
            13,
          );
    rows.add({
      'at': t.millisecondsSinceEpoch,
      'notice': noon.millisecondsSinceEpoch,
      'slot': prayer + (ending ? 5 : 0),
      'alarm': s.systemAlarm && !ending,
      'name': _names[prayer],
      'title': title,
      'body': body,
      'payload': payload,
    });
  }

  for (final day in days.values) {
    for (int i = 0; i < 5; i++) {
      if (!s.alarms[i]) {
        continue;
      }
      final t = day.times[i];
      add(
        t,
        i,
        false,
        '${_names[i]} · Mercy Oceans',
        '${_time(t)} · Prayer time',
        'mercy-adhan-full:$i',
      );
    }
  }
  for (final a in _closingAlerts(s, now, days)) {
    final boundary = const [
      'Sunrise',
      'Asr',
      'Sunset',
      'Isha',
      'Fajr',
    ][a.prayer];
    add(
      a.at,
      a.prayer,
      true,
      a.prayer == 4
          ? 'Fajr in 20 minutes'
          : '${_names[a.prayer]} ends in 20 minutes',
      a.prayer == 4
          ? 'Isha reminder · Fajr at ${_time(a.end)}'
          : '$boundary at ${_time(a.end)} · Mercy Oceans',
      'mercy-end:${a.prayer}',
    );
  }
  rows.sort((a, b) => (a['at'] as int).compareTo(b['at'] as int));
  if (rows.isEmpty) {
    throw StateError('No upcoming prayer times');
  }
  return rows;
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
    if (alarm) {
      return await _AudioBridge.channel.invokeMethod<bool>('allow') ?? false;
    }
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

  static Future<void> _queue = Future<void>.value();
  static Future<void> refresh(_Settings s) {
    final snapshot = _Settings.read(s.encode());
    final job = _queue.then((_) => _apply(snapshot));
    _queue = job.catchError((Object _) {});
    return job;
  }

  static Future<void> _apply(_Settings s) async {
    await (_init ??= _start());
    if (Platform.isIOS) {
      final plan = _renewalPlan(s, s.now);
      if (plan.isNotEmpty) {
        await _AudioBridge.prepare();
      }
      final ok = await _AudioBridge.channel.invokeMethod<bool>(
        'renewPlan',
        jsonEncode(plan),
      );
      if (ok != true) {
        throw StateError('Unable to renew reminders');
      }
      return;
    }
    final now = s.now;
    final days = <int, _Day>{};
    final events = <(int, int, DateTime)>[];
    if (s.ready && s.alarms.contains(true)) {
      for (int d = -1; d < 10; d++) {
        if (d == -1 && !s.endReminder) {
          continue;
        }
        final day = _Day.calculate(s, _day(now, d));
        days[d] = day;
        if (d < 0) {
          continue;
        }
        for (int i = 0; i < 5; i++) {
          if (s.alarms[i] && day.times[i].isAfter(now)) {
            events.add((base + d * 5 + i, i, day.times[i]));
          }
        }
      }
    }
    final closing = _closingAlerts(s, now, days);
    for (final n in await plugin.pendingNotificationRequests()) {
      if (_prayerId(n.id)) {
        await plugin.cancel(n.id);
      }
    }
    if (!s.systemAlarm) {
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
    for (final a in closing) {
      if (!a.at.isAfter(DateTime.now())) {
        continue;
      }
      final name = _names[a.prayer];
      final boundary = const [
        'Sunrise',
        'Asr',
        'Sunset',
        'Isha',
        'Fajr',
      ][a.prayer];
      await plugin.zonedSchedule(
        a.id,
        a.prayer == 4 ? 'Fajr in 20 minutes' : '$name ends in 20 minutes',
        a.prayer == 4
            ? 'Isha reminder · Fajr at ${_time(a.end)}'
            : '$boundary at ${_time(a.end)} · Mercy Oceans',
        tz.TZDateTime.from(a.at, tz.UTC),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'mercy_end_bell_v2',
            'Prayer ending reminders',
            sound: RawResourceAndroidNotificationSound('mercy_soft_bell_v1'),
            enableVibration: false,
            icon: 'ic_mercy_prayer',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
          ),
        ),
        payload: 'mercy-end:${a.prayer}',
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
                Text(
                  'Prayer times are estimates for your selected location. Check your local timetable, especially during Ramadan and at high latitudes.',
                ),
                SizedBox(height: 12),
                Text('After travelling, tap your area and select Locate me.'),
                SizedBox(height: 12),
                Text(
                  'Please confirm Sehri and Iftar times with your local mosque.',
                ),
                SizedBox(height: 12),
                Text(
                  'Adhan Reminders\nTap a bell to receive a reminder for that prayer. A soft bell sounds 20 minutes before the prayer ends. You can turn it off under the speaker icon.',
                ),
                _PolicyLink(whiteSurface: true),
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
      if (mounted) {
        setState(() => warning = 'Could not save your note preference.');
      }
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
                SwitchListTile(
                  value: s.endReminder,
                  title: const Text('20-minute reminders'),
                  subtitle: Text(
                    s.alarms.contains(true)
                        ? 'One soft bell before each enabled prayer ends. Fajr ends at sunrise. The Isha reminder comes before Fajr.'
                        : 'Applies only to prayers with a bell turned on.',
                  ),
                  onChanged: (_) => Navigator.pop(c, 'ending'),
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
                if (Platform.isIOS)
                  const ExpansionTile(
                    leading: Icon(Icons.help_outline),
                    title: Text('Reminder help'),
                    childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      Text(
                        'Opening Mercy Oceans renews your reminders. If you receive a renewal alert, tap it to open the app.',
                      ),
                      SizedBox(height: 10),
                      Text(
                        'If reminders stop, check that notifications are allowed for Mercy Oceans. For automatic updates while the app is closed, check Settings → General → Background App Refresh. Low Power Mode can pause these updates.',
                      ),
                    ],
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
    if (choice == 'ending') {
      next.endReminder = !next.endReminder;
      if (next.endReminder &&
          next.alarms.contains(true) &&
          !await _Alerts.allow(false)) {
        if (mounted) {
          setState(
            () => warning =
                'Allow notifications in Settings for 20-minute reminders.',
          );
        }
        return;
      }
      if (mounted) {
        await _save(next);
      }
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
      if (data != null && mounted && s.ready && s.altitude == null) {
        final h = await _elevation(s.lat!, s.lon!, null, _ground);
        if (!mounted) return;
        if (h != null && await _prefs.getString(_key) == data && mounted) {
          final updated = _Settings.read(data)
            ..altitude = h
            ..adjustHeight = h > 0;
          await _prefs.setString(_key, updated.encode());
          s = updated;
        }
      }
    } catch (_) {
      warning = 'Could not read your settings. Please select a location.';
    }
    if (!mounted) return;
    try {
      hideNotes = await _prefs.getBool(_noteKey) ?? false;
    } catch (_) {}
    if (!mounted) return;
    if (!hideNotes) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) _showNotes();
      });
    }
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
        if (!busy && !choosing && !showingNotes && s.alarms.contains(true)) {
          _sync();
        }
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
      if (!busy && !choosing && !showingNotes && s.alarms.contains(true)) {
        _sync();
      }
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
      if (ask &&
          value.systemAlarm &&
          value.endReminder &&
          !await _Alerts.allow(false)) {
        warning =
            'Allow notifications for the 20-minute bell. Your prayer alarms can still sound.';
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

  Widget _line(
    String name,
    DateTime t, {
    String? detail,
    int? id,
    bool highlighted = false,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? const Color(0xff9ce7af) : const Color(0xff145630);
    return Semantics(
      selected: id == null ? null : highlighted,
      child: Container(
        decoration: highlighted
            ? BoxDecoration(
                color: dark ? const Color(0xff1b382b) : const Color(0xffe5f2e7),
                borderRadius: BorderRadius.circular(14),
              )
            : null,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 5),
        child: Row(
          children: [
            if (id != null) ...[
              Icon(_icons[id], size: 19, color: highlighted ? ink : null),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      color: highlighted ? ink : null,
                      fontWeight: highlighted
                          ? FontWeight.w800
                          : FontWeight.w700,
                    ),
                  ),
                  if (detail != null)
                    Text(detail, style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 5),
            Text(
              _time(t),
              style: TextStyle(
                color: highlighted ? ink : null,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (id != null)
              IconButton(
                tooltip:
                    '${s.alarms[id] ? "Disable" : "Enable"} $name reminder',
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
      ),
    );
  }

  List<Widget> _daily() {
    final now = s.now;
    final d = calc(now), next = calc(_day(now, 1)), prev = calc(_day(now, -1));
    final clock = _mercyClock(now, prev, d, next);
    final secs =
        (clock.until.difference(now).inMicroseconds + 999999) ~/ 1000000;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = dark ? const Color(0xff9ce7af) : const Color(0xff145630);
    final active = clock.active;
    final endName = active == null
        ? _names[clock.label]
        : const ['Sunrise', 'Asr', 'Sunset', 'Isha', 'Fajr'][active];
    final beforeDawn = now.isBefore(d.times.first);
    final dusk = beforeDawn ? prev.sunset : d.sunset;
    final dawn = beforeDawn ? d.times.first : next.times.first;
    final night = dawn.difference(dusk).inSeconds;
    return [
      _card([
        Text(_date(now), textAlign: TextAlign.center),
        if (_turkeyZone(s.zone))
          Text(
            'UTC+${now.timeZoneOffset.inHours}${s.altitude == null ? "" : " · ${s.altitude!.round()} m"}',
            textAlign: TextAlign.center,
          ),
        const SizedBox(height: 12),
        Text.rich(
          TextSpan(
            text: active == 0
                ? ''
                : active == null
                ? 'Time until '
                : 'Time remaining for ',
            children: [
              TextSpan(
                text: _names[clock.label],
                style: TextStyle(color: accent, fontWeight: FontWeight.w800),
              ),
              if (active == 0) const TextSpan(text: ' ends in'),
            ],
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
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
        if (active != null)
          Text(
            '$endName at ${_time(clock.until)}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w600),
          )
        else
          Text('Starts at ${_time(clock.until)}', textAlign: TextAlign.center),
        const SizedBox(height: 8),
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
              highlighted: active == i && clock.start == d.times[i],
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
            detail: s.method == 3
                ? 'No earlier than sunset'
                : 'Estimate · Confirm with your local mosque',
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
    if (loaded && s.ready && s.altitude == null) {
      widgets.add(
        _card([
          const Text(
            'Ground elevation unavailable. Check sunrise and sunset against a local timetable.',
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
          const Divider(height: 12),
          Row(
            children: [
              const Text('Asr', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(width: 14),
              Expanded(
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: true, label: Text('Hanafi')),
                    ButtonSegment(value: false, label: Text('Shafiʿi')),
                  ],
                  selected: {s.hanafi},
                  onSelectionChanged: busy
                      ? null
                      : (values) async {
                          if (values.first == s.hanafi) {
                            return;
                          }
                          final updated = _Settings.read(s.encode())
                            ..hanafi = values.first;
                          await _save(updated);
                        },
                ),
              ),
            ],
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
              tooltip: 'Adhan and reminders',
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

bool _turkeyZone(String zone) =>
    zone == 'Europe/Istanbul' || zone == 'Asia/Istanbul';
// Mapzen Terrarium pixel coordinates. All tiles are bundled offline.
(int, int, int, int) _tile(double lat, double lon) {
  if (!lat.isFinite ||
      !lon.isFinite ||
      !((lat >= 6 && lat <= 38 && lon >= 68 && lon <= 98) ||
          (lat >= 35.7 && lat <= 42.2 && lon >= 25.6 && lon <= 45))) {
    throw const FormatException();
  }
  final phi = lat * math.pi / 180;
  final u = ((lon + 180) / 360 * 4096 * 256).floor();
  final v =
      ((1 - math.log(math.tan(phi) + 1 / math.cos(phi)) / math.pi) * 2048 * 256)
          .floor();
  return (u ~/ 256, v ~/ 256, u % 256, v % 256);
}

Future<double> _worldHeight(double lat, double lon) async {
  if (!lat.isFinite || !lon.isFinite || lat.abs() > 90 || lon.abs() > 180) {
    throw const FormatException();
  }
  final row = ((90 - lat) * 30).floor().clamp(0, 5399).toInt();
  final col = ((lon + 180) * 30).floor() % 10800;
  final data = await rootBundle.load(
    'assets/mercy_terrain/world-${row ~/ 150}.bin',
  );
  final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  return Isolate.run(() => _readBand(bytes, lat, lon, row, col));
}

double _readBand(Uint8List bytes, double lat, double lon, int row, int col) {
  const cells = 150 * 10800;
  final values = Uint8List.fromList(gzip.decode(bytes));
  if (values.length < cells || (values.length - cells) % 10 != 0) {
    throw const FormatException();
  }
  final points = ByteData.sublistView(values);
  final scale = math.cos(lat * math.pi / 180);
  double best = 0.8 * 0.8;
  double? city;
  for (int i = cells; i < values.length; i += 10) {
    final dy = points.getInt32(i, Endian.little) / 100000 - lat;
    if (dy > 0.01) break;
    if (dy < -0.01) continue;
    final dx =
        (points.getInt32(i + 4, Endian.little) / 100000 - lon + 180) % 360 -
        180;
    final squared = 111.2 * 111.2 * (dy * dy + dx * dx * scale * scale);
    if (squared < best) {
      best = squared;
      city = points.getUint16(i + 8, Endian.little).toDouble();
    }
  }
  if (city != null) return city;
  final q = values[(row % 150) * 10800 + col];
  if (q == 255) throw const FormatException();
  return (q / 2.65) * (q / 2.65);
}

Future<double> _ground(double lat, double lon) async {
  if ((lat >= 6 && lat <= 38 && lon >= 68 && lon <= 98) ||
      (lat >= 35.7 && lat <= 42.2 && lon >= 25.6 && lon <= 45)) {
    try {
      return await _groundRegional(lat, lon);
    } catch (_) {}
  }
  return _worldHeight(lat, lon);
}

Future<double> _groundRegional(double lat, double lon) async {
  final (x, y, col, row) = _tile(lat, lon);
  const detailed = {
    '2876-1827',
    '2877-1826',
    '2926-1707',
    '2930-1899',
    '2471-1576',
    '2471-1577',
    '2377-1535',
  };
  final fine = detailed.contains('$x-$y');
  // A zoom 7 pixel spans 32 zoom 12 pixels.
  final tile = fine ? '12-$x-$y' : '7-${x >> 5}-${y >> 5}';
  final px = fine ? col : ((x * 256 + col) >> 5) % 256;
  final py = fine ? row : ((y * 256 + row) >> 5) % 256;
  final data = await rootBundle.load('assets/mercy_terrain/$tile.png');
  final png = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  final codec = await ui.instantiateImageCodec(png);
  try {
    final frame = await codec.getNextFrame();
    try {
      if (frame.image.width != 256 || frame.image.height != 256) {
        throw const FormatException();
      }
      final bytes = await frame.image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      final i = (py * 256 + px) * 4;
      if (bytes == null || bytes.getUint8(i + 3) != 255) {
        throw const FormatException();
      }
      final metres =
          bytes.getUint8(i) * 256 +
          bytes.getUint8(i + 1) +
          bytes.getUint8(i + 2) / 256 -
          32768;
      if (metres < 0 || metres > 9000) {
        throw const FormatException();
      }
      return metres;
    } finally {
      frame.image.dispose();
    }
  } finally {
    codec.dispose();
  }
}

typedef _Place = ({String name, double lat, double lon, double? metres});
const _ukPlaces = <_Place>[
  (
    name: 'London, England, UK',
    lat: 51.508,
    lon: -0.125,
    metres: 82.02 * 0.3048,
  ),
  (name: 'Cardiff, Wales, UK', lat: 51.48, lon: -3.18, metres: 55.77 * 0.3048),
  (
    name: 'Wales, South Yorkshire, England, UK',
    lat: 53.34,
    lon: -1.281,
    metres: 360.89 * 0.3048,
  ),
];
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
  final mapped = latLngToTimezoneString(x, y);
  // The offline lookup can place Algiers in Spain, introducing false DST.
  final zone =
      mapped == 'Europe/Madrid' && x >= 35 && x < 37.2 && y >= 0 && y <= 7
      ? 'Africa/Algiers'
      : mapped;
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
  for (final city in const [..._cities, ..._ukPlaces]) {
    if ((city.lat - x).abs() < 0.000001 && (city.lon - y).abs() < 0.000001) {
      return city.metres;
    }
  }
  return null;
}

Future<double?> _elevation(
  double x,
  double y,
  double? cached,
  Future<double> Function(double, double) fetch,
) async {
  if (cached != null && cached.isFinite && cached >= 0 && cached <= 9000) {
    return cached;
  }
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
  ].contains(z)) {
    return 0;
  }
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

  bool? _online;
  Future<bool> _allowLookup() async {
    if (!mounted) return false;
    if (_online != null) return _online!;
    final answer = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: const Text('Find your area online?'),
        content: const Text(
          'Your phone’s place service may receive your search or precise location to find your area.\n\nYou can also use GPS and saved places offline. Your choice applies until you leave this screen.',
        ),
        actions: [
          const _PolicyLink(),
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Use offline'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Allow'),
          ),
        ],
      ),
    );
    _online = answer ?? false;
    return mounted && _online!;
  }

  Future<void> _locate() async {
    picked = null;
    if (!await Geolocator.isLocationServiceEnabled()) {
      message = 'Turn on Location Services or use Manual.';
      return;
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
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
    if (!await _allowLookup()) {
      if (!mounted) return;
      picked = (
        name: 'GPS location',
        lat: pos.latitude,
        lon: pos.longitude,
        metres: null,
      );
      return;
    }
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
    if ([
      '',
      'uk',
      'united kingdom',
      'gb',
      'great britain',
    ].contains(region.toLowerCase())) {
      if (key == 'wales') {
        message =
            'For Wales in the UK, enter a town such as Cardiff or Mold. For the English village, enter Wales, South Yorkshire.';
        return;
      }
      for (final place in _ukPlaces) {
        if (key == place.name.toLowerCase() ||
            (key == 'wales, south yorkshire' &&
                place.name.startsWith('Wales,')) ||
            key == place.name.split(',').first.toLowerCase()) {
          results = [place];
          return;
        }
      }
    }
    if (['', 'india', 'in'].contains(region.toLowerCase())) {
      for (final c in _cities) {
        if (c.name.split(',').first.toLowerCase() == key ||
            (key == 'bengaluru' && c.name.startsWith('Bangalore'))) {
          results = [c];
          return;
        }
      }
    }
    if (!await _allowLookup()) {
      message =
          'Offline search supports Mumbai, Delhi, Bangalore, London, Cardiff and Wales, South Yorkshire. Reopen location selection to allow online search.';
      return;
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
    {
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
          'Times unavailable for this location or season. Please consult a local mosque.';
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
    if (yes == true && mounted) {
      Navigator.pop(
        context,
        _Settings()
          ..hanafi = s.hanafi
          ..history = s.history,
      );
    }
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
                  'If you allow online lookup, your phone’s place service may receive your search or precise coordinates. Your selected location and recent places are saved on this device.\n\nGround elevation is estimated on your device using saved heights or offline maps. Elevation can vary within a map area.\n\nMapzen Terrain Tiles. GMTED2010 and SRTM data courtesy of the U.S. Geological Survey. NOAA ETOPO1 (Amante & Eakins, 2009), resampled. GeoNames cities1000 (geonames.org), coordinates and heights extracted and rounded under CC BY 4.0 (creativecommons.org/licenses/by/4.0/).',
                ),
                actions: [
                  const _PolicyLink(),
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
                  'Ground elevation is estimated offline.',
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
    final bell = File('${dir.path}/mercy_soft_bell_v1.wav');
    if (!await bell.exists() || await bell.length() != 60044) {
      final bytes = await rootBundle.load(
        'assets/audio/mercy_soft_bell_v1.wav',
      );
      await bell.writeAsBytes(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        flush: true,
      );
    }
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
      unawaited(_read());
    }
  }

  Future<void> _read() async {
    try {
      final old = prefs;
      final raw = await SharedPreferencesAsync().getString(_key);
      if (mounted && old == prefs && raw != null) {
        update(_Settings.read(raw));
        if (WidgetsBinding.instance.lifecycleState ==
            AppLifecycleState.resumed) {
          _renewOnOpen();
        }
      }
    } catch (_) {}
  }

  Timer? _refill;
  void _renewOnOpen() {
    _refill?.cancel();
    _refill = Timer(const Duration(milliseconds: 450), () async {
      if (!mounted ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      final current = prefs;
      if (current == null || !current.ready || !current.alarms.contains(true)) {
        return;
      }
      try {
        await _Alerts.refresh(current);
      } catch (e) {
        debugPrint('Prayer reminder renewal deferred.');
      }
    });
  }

  void update(_Settings s) {
    prefs = s;
    timer?.cancel();
    if (!Platform.isIOS ||
        s.systemAlarm ||
        !s.ready ||
        !s.alarms.contains(true)) {
      return;
    }
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    try {
      final now = s.now;
      final events = <(DateTime, int)>[];
      for (final delta in [-1, 0, 1]) {
        final day = _Day.calculate(s, _day(now, delta));
        for (int i = 0; i < 5; i++) {
          if (s.alarms[i] && day.times[i].isAfter(now)) {
            events.add((day.times[i], i));
          }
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
                  AppLifecycleState.resumed) {
            return;
          }
          final elapsed = s.now.difference(event.$1).inSeconds;
          if (elapsed >= 0 && elapsed < 5) {
            unawaited(play('${_names[event.$2]} · Adhan'));
          }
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
      if (mounted && token == generation) {
        setState(() => title = 'Unable to play Adhan');
      }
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
      if (Platform.isIOS) {
        _renewOnOpen();
      }
      if (prefs != null) update(prefs!);
    } else {
      timer?.cancel();
      if (state == AppLifecycleState.paused ||
          state == AppLifecycleState.hidden) {
        unawaited(stop());
      }
    }
  }

  @override
  void dispose() {
    generation++;
    timer?.cancel();
    _refill?.cancel();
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

class _PolicyLink extends StatelessWidget {
  const _PolicyLink({this.whiteSurface = false});
  final bool whiteSurface;
  static const address =
      'https://www.naqshbandiindia.com/mercy-oceans-privacy-policy/';
  @override
  Widget build(BuildContext context) => TextButton(
    style: whiteSurface
        ? TextButton.styleFrom(foregroundColor: const Color(0xff795414))
        : null,
    onPressed: () async {
      try {
        if (await launchUrl(
          Uri.parse(address),
          mode: LaunchMode.externalApplication,
        )) {
          return;
        }
      } catch (_) {}
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          scrollable: true,
          title: const Text('Copy this link into your browser'),
          content: const SelectableText(address),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    },
    child: const Text('Privacy Policy'),
  );
}

// Calendar reads the saved prayer location without scheduling any alerts.
DateTime mercyHijriBase(DateTime local, DateTime? maghrib) {
  final advance = maghrib != null && !local.isBefore(maghrib);
  return DateTime.utc(local.year, local.month, local.day + (advance ? 1 : 0));
}

typedef MercyClock = ({
  DateTime base,
  String zone,
  String label,
  DateTime? next,
  bool mumbai,
  bool solar,
});

MercyClock _calendarAt(_Settings s, DateTime now) {
  final label = s.name.isEmpty ? s.zone : s.name;
  final midnight = s.zone == _device
      ? DateTime(now.year, now.month, now.day + 1)
      : tz.TZDateTime(tz.getLocation(s.zone), now.year, now.month, now.day + 1);
  // Associate each Maghrib with its prayer day even where it falls past midnight.
  DateTime? crossing(int delta) {
    try {
      return _Day.calculate(s, _day(now, delta)).times[3];
    } catch (_) {
      return null;
    }
  }

  final today = crossing(0);
  final yesterday = now.hour < 6 ? crossing(-1) : null;
  final late = yesterday != null && yesterday.isAfter(now);
  final solar = late || today != null;
  final base = late ? _day(now, -1) : mercyHijriBase(now, today);
  final next = late
      ? yesterday
      : today != null && today.isAfter(now) && today.isBefore(midnight)
      ? today
      : midnight;
  return (
    base: base,
    zone: s.zone,
    label: label,
    next: next,
    solar: solar,
    mumbai: solar && mercyMumbaiArea(s.zone, s.lat!, s.lon!),
  );
}

Future<MercyClock> mercyHijriClock() async {
  try {
    final raw = await SharedPreferencesAsync().getString(_key);
    if (raw != null) {
      db.initializeTimeZones();
      final s = _Settings.read(raw);
      if (s.ready) {
        return _calendarAt(s, s.now);
      }
    }
  } catch (_) {
    /* No usable location. */
  }
  return (
    base: mercyHijriBase(DateTime.now(), null),
    zone: 'civil',
    label: '',
    next: null,
    mumbai: false,
    solar: false,
  );
}

// Approximate Greater Mumbai region. Coordinates stay on this device.
bool mercyMumbaiArea(String zone, double lat, double lon) =>
    (zone == 'Asia/Kolkata' || zone == 'Asia/Calcutta') &&
    lat >= 18.88 &&
    lat <= 19.30 &&
    lon >= 72.77 &&
    lon <= 72.99;
