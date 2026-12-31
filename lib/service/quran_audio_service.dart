import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:mercyocean/config/audio_config.dart';

import 'audio_speed.dart';

class AyahTiming {
  final int surah;
  final int ayah;
  final int fileIndex;
  final int startMs;
  final int? endMs;

  const AyahTiming({
    required this.surah,
    required this.ayah,
    required this.fileIndex,
    required this.startMs,
    this.endMs,
  });

  String get key => '$surah:$ayah';
}

/// Plays Qari Abdur Rahman Naqshbandi's 30 per-juz MP3s with ayah-level
/// control, using the timing index in assets/data/qari_timings.json.
class QuranAudioService {
  static String get _baseUrl => AudioConfig.baseUrl;
  static const String _assetPath = 'assets/data/qari_timings.json';
  static final Dio _dio = Dio();

  final AudioPlayer player = AudioPlayer();

  List<String> _files = [];
  final Map<String, AyahTiming> _byKey = {};
  final Map<int, List<AyahTiming>> _byFileIndex = {};
  final List<AyahTiming> _ordered = [];
  final Map<String, int> _orderIndex = {};
  Future<void>? _preparing;
  AyahTiming? _preparedFor;
  String? lastPrepError;
  int? _loadedFileIndex;
  bool _isLoaded = false;
  int _playToken = 0;
  StreamSubscription<PlayerState>? _stateSub;

  int? get loadedFileIndex => _loadedFileIndex;

  // ---------------------------------------------------------------------------
  // Offline Juz Download Helpers (juzNo is 1..30)
  // ---------------------------------------------------------------------------

  // the bucket's files are named like "01. cüz.mp3" (ü written as u + U+0308)
  static String juzUrl(int juzNo) {
    final nn = juzNo.toString().padLeft(2, '0');
    return '$_baseUrl/${Uri.encodeComponent('$nn. cu\u0308z.mp3')}';
  }

  static Future<String> localJuzPath(int juzNo) async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/qari_juz');
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    final nn = juzNo.toString().padLeft(2, '0');
    return '${folder.path}/juz_$nn.mp3';
  }

  static Future<bool> isJuzDownloaded(int juzNo) async {
    final path = await localJuzPath(juzNo);
    final file = File(path);
    return await file.exists() && await file.length() > 0;
  }

  static Future<String?> _localPathForFileIndex(int fileIndex) async {
    final path = await localJuzPath(fileIndex + 1);
    final file = File(path);
    if (await file.exists() && await file.length() > 0) {
      return path;
    }
    return null;
  }

  static Future<void> downloadJuz(
    int juzNo, {
    required void Function(double progress) onProgress,
    CancelToken? cancelToken,
  }) async {
    final savePath = await localJuzPath(juzNo);
    final tempPath = '$savePath.part';

    await _dio.download(
      juzUrl(juzNo),
      tempPath,
      cancelToken: cancelToken,
      onReceiveProgress: (received, total) {
        if (total > 0) {
          onProgress(received / total);
        }
      },
    );

    final tempFile = File(tempPath);
    if (await tempFile.exists()) {
      await tempFile.rename(savePath);
    }
  }

  static Future<void> deleteJuz(int juzNo) async {
    final path = await localJuzPath(juzNo);
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }

  // ---------------------------------------------------------------------------
  // Playback & Timing
  // ---------------------------------------------------------------------------

  Future<void> init() async {
    if (_isLoaded) return;

    final raw = await rootBundle.loadString(_assetPath);
    final Map<String, dynamic> jsonMap = json.decode(raw);

    _files = List<String>.from(jsonMap['files'] as List);
    final List rows = jsonMap['ayahs'] as List;

    for (int i = 0; i < rows.length; i++) {
      final row = rows[i] as List;
      final int surah = (row[0] as num).toInt();
      final int ayah = (row[1] as num).toInt();
      final int fileIndex = (row[2] as num).toInt();
      final int startMs = (row[3] as num).toInt();

      int? endMs;
      if (i + 1 < rows.length) {
        final nextRow = rows[i + 1] as List;
        if ((nextRow[2] as num).toInt() == fileIndex) {
          endMs = (nextRow[3] as num).toInt();
        }
      }

      final timing = AyahTiming(
        surah: surah,
        ayah: ayah,
        fileIndex: fileIndex,
        startMs: startMs,
        endMs: endMs,
      );
      _byKey[timing.key] = timing;
      _orderIndex[timing.key] = _ordered.length;
      _ordered.add(timing);
      _byFileIndex.putIfAbsent(fileIndex, () => []).add(timing);
    }

    // keep the shared speed setting in sync, and continue into the next
    // juz file when one finishes
    audioSpeedNotifier.addListener(_applySpeed);
    _stateSub = player.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed) {
        _playNextFile();
      }
    });

    _isLoaded = true;
  }

  void _applySpeed() {
    player.setSpeed(audioSpeedNotifier.value);
  }

  String urlForFileIndex(int fileIndex) => juzUrl(fileIndex + 1);

  AyahTiming? timingFor(int surah, int ayah) => _byKey['$surah:$ayah'];

  /// The ayah that follows [surah]:[ayah] in the recording (may be in the next surah).
  AyahTiming? nextAfter(int surah, int ayah) {
    final i = _orderIndex['$surah:$ayah'];
    if (i == null || i + 1 >= _ordered.length) return null;
    return _ordered[i + 1];
  }

  /// Loads the juz recording at the start of [surah]:[ayah] and keeps it paused,
  /// ready to take over with [playPrepared] (continuous recitation after a clip).
  void prepareAt(int surah, int ayah) {
    _preparing = _prepare(surah, ayah);
  }

  Future<void> _setJuzSource(int fileIndex, Duration start) async {
    final localPath = await _localPathForFileIndex(fileIndex);
    if (localPath != null) {
      await player.setFilePath(localPath, initialPosition: start);
    } else {
      await player.setUrl(urlForFileIndex(fileIndex), initialPosition: start);
    }
  }

  Future<void> _prepare(int surah, int ayah) async {
    try {
      await init();
      final target = timingFor(surah, ayah);
      if (target == null) return;
      final token = ++_playToken;
      _preparedFor = null;
      await player.pause();
      final start = Duration(milliseconds: target.startMs);
      if (_loadedFileIndex == target.fileIndex && player.audioSource != null) {
        await player.seek(start);
      } else {
        _loadedFileIndex = null;
        await _setJuzSource(target.fileIndex, start);
        if (token != _playToken) return;
        _loadedFileIndex = target.fileIndex;
      }
      if (token != _playToken) return;
      await player.setSpeed(audioSpeedNotifier.value);
      _preparedFor = target;
    } catch (e) {
      _preparedFor = null;
      lastPrepError = '$e';
    }
  }

  /// Starts the prepared recording. Returns false if it is not ready in time.
  Future<bool> playPrepared(
      {Duration wait = const Duration(milliseconds: 1500)}) async {
    final job = _preparing;
    if (job == null) return false;
    try {
      await job.timeout(wait);
    } catch (_) {
      return false;
    }
    if (_preparedFor == null) return false;
    _preparedFor = null;
    unawaited(player.play());
    return true;
  }

  /// Forgets a pending preparation (a newer tap or stop).
  void cancelPrepared() {
    _playToken++;
    _preparedFor = null;
    _preparing = null;
  }

  /// Plays from a specific surah and ayah, switching juz MP3 if needed.
  Future<void> playAyah(int surah, int ayah) async {
    await init();
    final target = timingFor(surah, ayah);
    if (target == null) return;

    final token = ++_playToken; // a newer tap cancels an older, slower one
    final start = Duration(milliseconds: target.startMs);

    if (_loadedFileIndex == target.fileIndex && player.audioSource != null) {
      await player.seek(start);
    } else {
      _loadedFileIndex = null;
      try {
        await _setJuzSource(target.fileIndex, start);
      } catch (e) {
        _loadedFileIndex = null;
        rethrow;
      }
      if (token != _playToken) return;
      _loadedFileIndex = target.fileIndex;
    }

    await player.setSpeed(audioSpeedNotifier.value);
    if (token != _playToken) return;
    unawaited(player.play());
  }

  Future<void> _playNextFile() async {
    final idx = _loadedFileIndex;
    if (idx == null || idx + 1 >= _files.length) return;
    final next = _byFileIndex[idx + 1];
    if (next == null || next.isEmpty) return;
    await playAyah(next.first.surah, next.first.ayah);
  }

  /// The ayah being recited at [position] in file [fileIndex].
  AyahTiming? activeAyahAt(int fileIndex, Duration position) {
    final list = _byFileIndex[fileIndex];
    if (list == null || list.isEmpty) return null;

    final int posMs = position.inMilliseconds;
    int lo = 0, hi = list.length - 1, ans = 0;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      if (list[mid].startMs <= posMs) {
        ans = mid;
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return list[ans];
  }

  /// Emits the current ayah, only when it changes.
  Stream<AyahTiming?> activeAyahStream() {
    return player.positionStream.map((pos) {
      final idx = _loadedFileIndex;
      return idx == null ? null : activeAyahAt(idx, pos);
    }).distinct((a, b) => a?.key == b?.key);
  }

  Future<void> dispose() async {
    audioSpeedNotifier.removeListener(_applySpeed);
    await _stateSub?.cancel();
    await player.dispose();
  }
}