import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:mercyocean/config/audio_config.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qcf_quran_plus/qcf_quran_plus.dart';

/// A downloaded Surah joined into ONE audio file, so it plays as smoothly as
/// a Juz. [starts] holds, in milliseconds, where each ayah begins in the file:
/// starts[0] is ayah 1, starts[1] is ayah 2 ... and the last value is the total
/// length (so it has verseCount + 1 entries).
class MergedSurah {
  final String path;
  final List<int> starts;
  MergedSurah(this.path, this.starts);
}

class OfflineQuranAudioService {
  static final Dio _dio = Dio();

  static String ayahUrl(int surah, int ayah) {
    final s = surah.toString().padLeft(3, '0');
    final a = ayah.toString().padLeft(3, '0');
    return '${AudioConfig.baseUrl}/qari/$s$a.mp3';
  }

  static Future<Directory> _surahDir(int surah) async {
    final base = await getApplicationDocumentsDirectory();
    final s = surah.toString().padLeft(3, '0');
    return Directory('${base.path}/offline_quran/naqshbandi/$s');
  }

  /// Returns local file path if this specific ayah is downloaded, else null.
  static Future<String?> localAyahPath(int surah, int ayah) async {
    final dir = await _surahDir(surah);
    final a = ayah.toString().padLeft(3, '0');
    final file = File('${dir.path}/$a.mp3');
    if (await file.exists() && await file.length() > 0) {
      return file.path;
    }
    return null;
  }

  /// Returns true only if every ayah of the Surah is downloaded.
  static Future<bool> isSurahDownloaded(int surah) async {
    final dir = await _surahDir(surah);
    if (!await dir.exists()) return false;
    final total = getVerseCount(surah);
    for (int a = 1; a <= total; a++) {
      final padded = a.toString().padLeft(3, '0');
      final file = File('${dir.path}/$padded.mp3');
      if (!await file.exists() || await file.length() == 0) {
        return false;
      }
    }
    return true;
  }

  /// Downloads all ayahs of a Surah, then joins them into one file.
  static Future<void> downloadSurah({
    required int surah,
    required void Function(double progress) onProgress,
    CancelToken? cancelToken,
  }) async {
    final dir = await _surahDir(surah);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    final total = getVerseCount(surah);
    int completed = 0;

    for (int a = 1; a <= total; a++) {
      if (cancelToken?.isCancelled ?? false) break;

      final padded = a.toString().padLeft(3, '0');
      final finalPath = '${dir.path}/$padded.mp3';
      final file = File(finalPath);

      if (!await file.exists() || await file.length() == 0) {
        final tempPath = '$finalPath.part';
        await _dio.download(
          ayahUrl(surah, a),
          tempPath,
          cancelToken: cancelToken,
        );
        final tempFile = File(tempPath);
        if (await tempFile.exists()) {
          await tempFile.rename(finalPath);
        }
      }

      completed++;
      onProgress(completed / total);
    }

    // Join the ayahs into one smooth file. If this fails for any reason the
    // separate ayah files still work, so it is safe to ignore the error.
    if (!(cancelToken?.isCancelled ?? false)) {
      try {
        await ensureMerged(surah);
      } catch (_) {}
    }
  }

  static final Map<int, Future<MergedSurah?>> _building = {};

  /// The one-file version of a downloaded Surah (built on first use if it does
  /// not exist yet, for example for Surahs downloaded before this update).
  /// Returns null if the Surah is not fully downloaded or cannot be joined;
  /// the caller then plays ayah by ayah instead.
  static Future<MergedSurah?> ensureMerged(int surah) {
    return _building[surah] ??= _ensureMerged(surah).whenComplete(() {
      _building.remove(surah);
    });
  }

  static Future<MergedSurah?> _ensureMerged(int surah) async {
    final dir = await _surahDir(surah);
    final total = getVerseCount(surah);
    final mp3 = File('${dir.path}/merged.mp3');
    final idx = File('${dir.path}/merged.json');

    if (await mp3.exists() && await idx.exists()) {
      try {
        final j = jsonDecode(await idx.readAsString()) as Map<String, dynamic>;
        final starts = List<int>.from(j['starts'] as List);
        if (starts.length == total + 1 && await mp3.length() > 0) {
          return MergedSurah(mp3.path, starts);
        }
      } catch (_) {}
    }

    if (!await isSurahDownloaded(surah)) return null;

    final dirPath = dir.path;
    final starts = await Isolate.run(() => _mergeSurahFiles(dirPath, total));
    if (starts == null) return null;
    await idx.writeAsString(jsonEncode({'v': 1, 'starts': starts}));
    return MergedSurah(mp3.path, starts);
  }

  /// Deletes a downloaded Surah to free up device storage.
  static Future<void> deleteSurah(int surah) async {
    final dir = await _surahDir(surah);
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }
}

// ---------------------------------------------------------------------------
// Joining the ayah MP3 files (runs in the background, no plugins used).
// ---------------------------------------------------------------------------

class _Frame {
  final int length;
  final int samples;
  final int sampleRate;
  final bool mono;
  final bool mpeg1;
  _Frame(this.length, this.samples, this.sampleRate, this.mono, this.mpeg1);
}

class _Mp3Scan {
  final int start; // first audio byte to keep
  final int end; // one past the last audio byte to keep
  final int samples;
  final int sampleRate;
  final bool mono;
  final bool mpeg1;
  _Mp3Scan(
    this.start,
    this.end,
    this.samples,
    this.sampleRate,
    this.mono,
    this.mpeg1,
  );
}

const List<int> _br1 = [
  0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320,
];
const List<int> _br2 = [
  0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160,
];
const List<int> _sr1 = [44100, 48000, 32000];

/// Reads an MP3 frame header at [p]. Only MPEG Layer III is accepted.
_Frame? _frameAt(Uint8List b, int p) {
  if (p + 4 > b.length) return null;
  if (b[p] != 0xFF || (b[p + 1] & 0xE0) != 0xE0) return null;
  final ver = (b[p + 1] >> 3) & 3; // 0 = MPEG 2.5, 2 = MPEG 2, 3 = MPEG 1
  final layer = (b[p + 1] >> 1) & 3; // 1 = Layer III
  if (ver == 1 || layer != 1) return null;
  final br = (b[p + 2] >> 4) & 0xF;
  final srIndex = (b[p + 2] >> 2) & 3;
  final pad = (b[p + 2] >> 1) & 1;
  if (br == 0 || br == 15 || srIndex == 3) return null;
  final mpeg1 = ver == 3;
  final sampleRate = mpeg1
      ? _sr1[srIndex]
      : (ver == 2 ? _sr1[srIndex] ~/ 2 : _sr1[srIndex] ~/ 4);
  final bitrate = (mpeg1 ? _br1[br] : _br2[br]) * 1000;
  final length = (mpeg1 ? 144 : 72) * bitrate ~/ sampleRate + pad;
  final mono = ((b[p + 3] >> 6) & 3) == 3;
  return _Frame(length, mpeg1 ? 1152 : 576, sampleRate, mono, mpeg1);
}

/// Finds the real audio of one MP3 file: skips the ID3 tag in front, the
/// silent "Xing/Info" header frame and any tag at the end, and counts the
/// exact length. Returns null if the file does not look like a normal MP3.
_Mp3Scan? _scanMp3(Uint8List b) {
  final len = b.length;
  int pos = 0;
  if (len >= 10 && b[0] == 0x49 && b[1] == 0x44 && b[2] == 0x33) {
    final size =
        ((b[6] & 0x7F) << 21) |
        ((b[7] & 0x7F) << 14) |
        ((b[8] & 0x7F) << 7) |
        (b[9] & 0x7F);
    pos = 10 + size;
    if ((b[5] & 0x10) != 0) pos += 10;
  }

  // find the first real frame (it must be followed by another valid frame)
  int guard = 0;
  while (pos < len && guard < 4096) {
    final f = _frameAt(b, pos);
    if (f != null && _frameAt(b, pos + f.length) != null) break;
    pos++;
    guard++;
  }
  if (pos >= len) return null;

  var first = _frameAt(b, pos);
  if (first == null) return null;

  // a "Xing"/"Info" frame is just a silent header: leave it out
  final side = first.mpeg1 ? (first.mono ? 17 : 32) : (first.mono ? 9 : 17);
  final t = pos + 4 + side;
  if (t + 4 <= len) {
    final tag = String.fromCharCodes(b.sublist(t, t + 4));
    if (tag == 'Xing' || tag == 'Info') {
      pos += first.length;
      first = _frameAt(b, pos);
      if (first == null) return null;
    }
  }

  final start = pos;
  final sampleRate = first.sampleRate;
  final mono = first.mono;
  final mpeg1 = first.mpeg1;
  int samples = 0;
  while (true) {
    final f = _frameAt(b, pos);
    if (f == null || pos + f.length > len) break;
    if (f.sampleRate != sampleRate || f.mono != mono || f.mpeg1 != mpeg1) {
      return null;
    }
    pos += f.length;
    samples += f.samples;
  }
  if (samples == 0) return null;

  // whatever is left must be a small tag (ID3v1 is 128 bytes), not audio
  final rest = len - pos;
  if (rest > 400) return null;

  return _Mp3Scan(start, pos, samples, sampleRate, mono, mpeg1);
}

/// Joins 001.mp3 ... NNN.mp3 of one Surah folder into merged.mp3.
/// Returns where each ayah starts (ms, with the total length as last entry),
/// or null if anything looks wrong (the caller then keeps the separate files).
Future<List<int>?> _mergeSurahFiles(String dirPath, int total) async {
  final outFile = File('$dirPath/merged.mp3');
  final partFile = File('$dirPath/merged.mp3.part');
  IOSink? sink;
  try {
    sink = partFile.openWrite();
    final starts = <int>[0];
    double acc = 0;
    int? sr;
    bool? mono;
    bool? mpeg1;
    for (int a = 1; a <= total; a++) {
      final padded = a.toString().padLeft(3, '0');
      final bytes = await File('$dirPath/$padded.mp3').readAsBytes();
      final x = _scanMp3(bytes);
      if (x == null) throw const FormatException('unreadable mp3');
      if (sr != null &&
          (x.sampleRate != sr || x.mono != mono || x.mpeg1 != mpeg1)) {
        throw const FormatException('mixed audio formats');
      }
      sr = x.sampleRate;
      mono = x.mono;
      mpeg1 = x.mpeg1;
      sink.add(Uint8List.sublistView(bytes, x.start, x.end));
      acc += x.samples * 1000.0 / x.sampleRate;
      starts.add(acc.round());
    }
    await sink.close();
    sink = null;
    if (await outFile.exists()) await outFile.delete();
    await partFile.rename(outFile.path);
    return starts;
  } catch (_) {
    try {
      await sink?.close();
    } catch (_) {}
    try {
      if (await partFile.exists()) await partFile.delete();
    } catch (_) {}
    return null;
  }
}
