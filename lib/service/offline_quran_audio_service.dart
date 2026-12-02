import 'dart:io';
import 'package:dio/dio.dart';
import 'package:mercyocean/config/audio_config.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qcf_quran_plus/qcf_quran_plus.dart';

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

  /// Downloads all ayahs of a Surah.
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
  }

  /// Deletes a downloaded Surah to free up device storage.
  static Future<void> deleteSurah(int surah) async {
    final dir = await _surahDir(surah);
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }
}