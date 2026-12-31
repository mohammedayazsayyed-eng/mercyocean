import 'dart:convert';
import 'dart:io';
import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef MercyDate = ({int year, int month, int day, bool confirmed});

class MumbaiMonths {
  final int revision;
  final List<DateTime> starts;
  MumbaiMonths._(this.revision, this.starts);
  static final initial = MumbaiMonths._(1, [DateTime.utc(2026, 12, 11)]);
  factory MumbaiMonths.parse(String raw) {
    final j = jsonDecode(raw);
    if (j is! Map ||
        j['calendar'] != 'mumbai-sunni-v1' ||
        j['firstMonth'] != '1448-07' ||
        j['revision'] is! int ||
        j['revision'] < 1) {
      throw const FormatException();
    }
    final a = j['firstDayDates'];
    if (a is! List || a.isEmpty || a.length > 900 || a.first != '2026-12-11') {
      throw const FormatException();
    }
    final dates = <DateTime>[];
    for (final v in a) {
      if (v is! String || !RegExp(r'^\d{4}-\d\d-\d\d$').hasMatch(v)) {
        throw const FormatException();
      }
      final d = DateTime.parse('${v}T00:00:00Z');
      if (d.toIso8601String().substring(0, 10) != v ||
          (dates.isNotEmpty &&
              ![29, 30].contains(d.difference(dates.last).inDays))) {
        throw const FormatException();
      }
      dates.add(d);
    }
    return MumbaiMonths._(j['revision'] as int, dates);
  }
  MercyDate resolve(DateTime base, bool local) {
    if (local) {
      final i = starts.lastIndexWhere((d) => !d.isAfter(base));
      if (i >= 0) {
        final day = base.difference(starts[i]).inDays + 1;
        final n = i + 6;
        if (day <= 30) {
          return (
            year: 1448 + n ~/ 12,
            month: 1 + n % 12,
            day: day,
            confirmed: day < 30 || i + 1 < starts.length,
          );
        }
      }
    }
    final h = HijriCalendar.fromDate(base);
    return (year: h.hYear, month: h.hMonth, day: h.hDay, confirmed: false);
  }
}

class MumbaiFeed {
  static const url =
      'https://www.naqshbandiindia.com/wp-content/uploads/mercy-oceans/mumbai-hijri.json';
  static const key = 'mercy.hijri.mumbai.v1';
  static MumbaiMonths current = MumbaiMonths.initial;
  static DateTime? _checked, _base;
  static Future<void>? _pending;
  static Future<void> restore() async {
    try {
      final raw = await SharedPreferencesAsync().getString(key);
      if (raw != null) {
        final saved = MumbaiMonths.parse(raw);
        if (saved.revision > current.revision) {
          current = saved;
        }
      }
    } catch (_) {
      /* Keep the embedded calendar. */
    }
  }

  static Future<bool> update(DateTime base) async {
    final last = current.revision;
    final now = DateTime.now();
    final day = current.resolve(base, true);
    final interval = day.confirmed && day.day < 29
        ? const Duration(hours: 6)
        : const Duration(minutes: 5);
    if (_pending != null) {
      await _pending;
    } else if (_base != base ||
        _checked == null ||
        now.isBefore(_checked!) ||
        now.difference(_checked!) >= interval) {
      _checked = now;
      _base = base;
      try {
        await (_pending = _fetch(base));
      } finally {
        _pending = null;
      }
    }
    return current.revision != last;
  }

  static Future<void> _fetch(DateTime base) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final raw = await _read(client).timeout(const Duration(seconds: 8));
      final fresh = MumbaiMonths.parse(raw);
      if (fresh.revision <= current.revision ||
          fresh.starts.length < current.starts.length ||
          fresh.starts.last.isAfter(base.add(const Duration(days: 1)))) {
        return;
      }
      current = fresh;
      await SharedPreferencesAsync().setString(key, raw);
    } catch (_) {
      /* An offline device or invalid response keeps the last valid dates. */
    } finally {
      client.close(force: true);
    }
  }

  static Future<String> _read(HttpClient client) async {
    final req = await client.getUrl(Uri.parse(url));
    req.followRedirects = false;
    req.headers.set('Cache-Control', 'no-cache');
    final res = await req.close();
    if (res.statusCode != 200) {
      throw const FormatException();
    }
    final bytes = <int>[];
    await for (final part in res) {
      if (bytes.length + part.length > 32768) {
        throw const FormatException();
      }
      bytes.addAll(part);
    }
    return utf8.decode(bytes);
  }
}
