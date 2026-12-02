import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:qcf_quran_plus/qcf_quran_plus.dart';

import '../service/quran_audio_service.dart';
import 'juz_data.dart';
import 'juz_reader_screen.dart';

class JuzListScreen extends StatefulWidget {
  const JuzListScreen({super.key});

  @override
  State<JuzListScreen> createState() => _JuzListScreenState();
}

class _JuzListScreenState extends State<JuzListScreen> {
  final Set<int> _downloaded = {};
  final Map<int, double> _progress = {};
  final Map<int, CancelToken> _cancelTokens = {};

  @override
  void initState() {
    super.initState();
    _loadDownloadedStatus();
  }

  Future<void> _loadDownloadedStatus() async {
    final found = <int>{};
    for (int j = 1; j <= kTotalJuz; j++) {
      if (await QuranAudioService.isJuzDownloaded(j)) {
        found.add(j);
      }
    }
    if (mounted) {
      setState(() {
        _downloaded
          ..clear()
          ..addAll(found);
      });
    }
  }

  Future<void> _handleDownloadTap(int juzNo) async {
    // Cancel active download
    if (_cancelTokens.containsKey(juzNo)) {
      _cancelTokens[juzNo]?.cancel();
      _cancelTokens.remove(juzNo);
      setState(() => _progress.remove(juzNo));
      return;
    }

    // Delete already downloaded Juz
    if (_downloaded.contains(juzNo)) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Remove Juz $juzNo Audio?'),
          content: const Text(
            'Delete this downloaded Juz to free up storage on your device?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (confirm == true) {
        await QuranAudioService.deleteJuz(juzNo);
        if (mounted) {
          setState(() => _downloaded.remove(juzNo));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Juz $juzNo offline audio removed')),
          );
        }
      }
      return;
    }

    // Start downloading Juz MP3
    final token = CancelToken();
    _cancelTokens[juzNo] = token;
    setState(() => _progress[juzNo] = 0.0);

    try {
      await QuranAudioService.downloadJuz(
        juzNo,
        cancelToken: token,
        onProgress: (p) {
          if (mounted) setState(() => _progress[juzNo] = p);
        },
      );
      if (mounted && !token.isCancelled) {
        _cancelTokens.remove(juzNo);
        setState(() {
          _progress.remove(juzNo);
          _downloaded.add(juzNo);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Juz $juzNo is now available offline')),
        );
      }
    } catch (_) {
      if (mounted && !token.isCancelled) {
        _cancelTokens.remove(juzNo);
        setState(() => _progress.remove(juzNo));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to download Juz $juzNo')),
        );
      }
    }
  }

  @override
  void dispose() {
    for (final token in _cancelTokens.values) {
      token.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Juz wise',
          style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: kTotalJuz,
          itemBuilder: (context, index) {
            final juzNo = index + 1;
            final segments = juzSegments(juzNo);
            final first = segments.first;

            final names = segments
                .map((s) => getSurahNameEnglish(s.surah))
                .toList();
            final surahPreview = names.length <= 3
                ? names.join(', ')
                : '${names.take(2).join(', ')} ...${names.last}';

            final isDownloading = _progress.containsKey(juzNo);
            final isDownloaded = _downloaded.contains(juzNo);

            return Card(
              elevation: 1,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => JuzReaderScreen(juz: juzNo),
                  ),
                ),
                leading: CircleAvatar(
                  backgroundColor: primaryColor.withValues(alpha: 0.12),
                  child: Text(
                    '$juzNo',
                    style: TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),
                title: Text(
                  'Juz $juzNo',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Poppins',
                  ),
                ),
                subtitle: Text(
                  'Starts: ${getSurahNameEnglish(first.surah)} '
                  '${first.surah}:${first.startAyah}\n$surahPreview',
                  style: const TextStyle(fontFamily: 'Poppins', fontSize: 12),
                ),
                isThreeLine: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      getSurahNameArabic(first.surah),
                      style: TextStyle(
                        color: primaryColor,
                        fontFamily: 'Neirizi',
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: isDownloading
                          ? 'Cancel download'
                          : isDownloaded
                          ? 'Downloaded offline (tap to delete)'
                          : 'Download Juz $juzNo for offline listening',
                      onPressed: () => _handleDownloadTap(juzNo),
                      icon: isDownloading
                          ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                value: _progress[juzNo]! > 0
                                    ? _progress[juzNo]
                                    : null,
                                strokeWidth: 2.5,
                                color: primaryColor,
                              ),
                            )
                          : Icon(
                              isDownloaded
                                  ? Icons.download_done_rounded
                                  : Icons.download_for_offline_outlined,
                              color: isDownloaded
                                  ? const Color(0xFFD4AF37)
                                  : primaryColor,
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
} 