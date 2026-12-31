import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:just_audio/just_audio.dart';
import 'package:qcf_quran_plus/qcf_quran_plus.dart';
import '../widgets/quran_reading_style.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:share_plus/share_plus.dart';
import '../service/audio_speed.dart';
import '../service/reading_zoom.dart';
import '../service/offline_quran_audio_service.dart';
import '../service/quran_audio_service.dart';
import '../service/qari_clip_cache.dart';
import '../service/surah_names.dart';
import '../widgets/sajdah_glow_wrapper.dart';
import 'juz_list_screen.dart';

class SurahListReaderScreen extends StatefulWidget {
  final int initialSurah;
  final int? highlightAyah;

  const SurahListReaderScreen({
    super.key,
    this.initialSurah = 1,
    this.highlightAyah,
  });

  @override
  State<SurahListReaderScreen> createState() => _SurahListReaderScreenState();
}

class _SurahListReaderScreenState extends State<SurahListReaderScreen>
    with WidgetsBindingObserver {
  late int _selectedSurah;
  final ValueNotifier<List<HighlightVerse>> _highlightsNotifier = ValueNotifier(
    [],
  );
  final ItemScrollController _itemScrollController = ItemScrollController();

  // --- Auto-Play State ---
  final AudioPlayer _audioPlayer = AudioPlayer();
  StreamSubscription<PlayerState>? _playerStateSubscription;
  bool _isPlaying = false;
  int _currentPlayingAyah = 0;
  int _playSessionId = 0;

  // --- Downloaded Surah: played as one playlist (works with the screen locked) ---
  bool _playlistMode = false;
  int _playlistStartAyah = 1;
  StreamSubscription<int?>? _playlistIndexSub;

  // --- Downloaded Surah joined into ONE file (as smooth as a Juz) ---
  // _mergedStarts[i] = where ayah i+1 begins in the file, in milliseconds.
  List<int>? _mergedStarts;
  StreamSubscription<Duration>? _positionSub;

  // --- Qari Abdur Rahman Naqshbandi (one MP3 per juz, played by position) ---
  final QuranAudioService _qari = QuranAudioService();
  StreamSubscription<AyahTiming?>? _qariAyahSub;
  StreamSubscription<PlayerState>? _qariStateSub;
  bool _qariLive = false; // the juz recording has taken over from the clip
  AyahTiming? _handoverTo;

  // --- Offline Download State ---
  bool _isSurahDownloaded = false;
  bool _isCoveredByJuz = false;
  bool _isDownloadingSurah = false;
  double _downloadProgress = 0.0;
  CancelToken? _downloadCancelToken;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    audioSpeedNotifier.addListener(_applySpeed);
    _selectedSurah = widget.initialSurah;

    if (widget.highlightAyah != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _highlightAndScrollToAyah(widget.highlightAyah!);
      });
    }

    _playerStateSubscription = _audioPlayer.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        _onAyahAudioCompleted();
      }
    });

    // The player moves from ayah to ayah by itself in playlist mode; follow it.
    _playlistIndexSub = _audioPlayer.currentIndexStream.listen((i) {
      if (!_playlistMode || _mergedStarts != null) return;
      if (i == null || !mounted || !_isPlaying) return;
      final ayah = _playlistStartAyah + i;
      if (ayah == _currentPlayingAyah) return;
      _currentPlayingAyah = ayah;
      final state = WidgetsBinding.instance.lifecycleState;
      if (state == null || state == AppLifecycleState.resumed) {
        _highlightAndScrollToAyah(ayah);
        setState(() {});
      }
    });

    // In one-file mode, follow the playing position to highlight the ayah.
    _positionSub = _audioPlayer.positionStream.listen((pos) {
      final starts = _mergedStarts;
      if (starts == null || !mounted || !_isPlaying) return;
      final ayah = _ayahAtPosition(starts, pos);
      if (ayah == _currentPlayingAyah) return;
      _currentPlayingAyah = ayah;
      final state = WidgetsBinding.instance.lifecycleState;
      if (state == null || state == AppLifecycleState.resumed) {
        _highlightAndScrollToAyah(ayah);
        setState(() {});
      }
    });

    _qariAyahSub = _qari.activeAyahStream().listen(_onQariAyah);
    _qariStateSub = _qari.player.playerStateStream.listen((state) {
      // the last file (juz 30) finished: nothing left to continue into
      if (state.processingState == ProcessingState.completed &&
          _qari.loadedFileIndex == 29) {
        _stopPlay();
      }
    });

    _checkOfflineStatus();
  }

  Set<int> _juzNumbersForSurah(int surah) {
    final firstJuz = getJuzNumber(surah, 1);
    final lastJuz = getJuzNumber(surah, getVerseCount(surah));
    return {for (int j = firstJuz; j <= lastJuz; j++) j};
  }

  Future<void> _checkOfflineStatus() async {
    final juzNums = _juzNumbersForSurah(_selectedSurah);
    bool coveredByJuz = true;
    for (final j in juzNums) {
      if (!await QuranAudioService.isJuzDownloaded(j)) {
        coveredByJuz = false;
        break;
      }
    }

    final surahDownloaded = await OfflineQuranAudioService.isSurahDownloaded(
      _selectedSurah,
    );

    if (mounted) {
      setState(() {
        _isCoveredByJuz = coveredByJuz;
        _isSurahDownloaded = coveredByJuz || surahDownloaded;
      });
    }
  }

  Future<void> _handleDownloadTap() async {
    final surah = _selectedSurah;

    // If already downloading, tap cancels it
    if (_isDownloadingSurah) {
      _downloadCancelToken?.cancel();
      setState(() {
        _isDownloadingSurah = false;
        _downloadProgress = 0.0;
      });
      return;
    }

    // If already downloaded, handle Juz-covered vs individual Surah
    if (_isSurahDownloaded) {
      if (_isCoveredByJuz) {
        final juzNums = _juzNumbersForSurah(surah).toList()..sort();
        final juzLabel = juzNums.map((j) => 'Juz $j').join(', ');

        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Included in Downloaded Juz'),
            content: Text(
              'Surah ${surahRoman(surah)} is available offline as part of $juzLabel. '
              'To remove it, manage $juzLabel from the Juz wise screen.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
              ),
            ],
          ),
        );
        return;
      }

      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Remove Offline Audio?'),
          content: Text(
            'Delete downloaded audio for Surah ${surahRoman(surah)} to free up storage?',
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
        await OfflineQuranAudioService.deleteSurah(surah);
        await _checkOfflineStatus();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Offline audio removed')),
          );
        }
      }
      return;
    }

    // Surahs are no longer downloaded one by one: the Juz recording gives
    // smooth, gap-free listening, so point the user to the right Juz.
    await _showJuzDownloadHint(surah);
  }

  // Tells the user which Juz to download for offline listening of this Surah.
  Future<void> _showJuzDownloadHint(int surah) async {
    final needed = <int>[];
    for (final j in _juzNumbersForSurah(surah).toList()..sort()) {
      if (!await QuranAudioService.isJuzDownloaded(j)) needed.add(j);
    }
    if (!mounted) return;

    final juzLabel = needed.isEmpty
        ? 'its Juz'
        : needed.length == 1
        ? 'Juz ${needed.first}'
        : needed.map((j) => 'Juz $j').join(' and ');
    final plural = needed.length > 1;

    final openJuzList = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Download for Offline'),
        content: Text(
          'Surah ${surahRoman(surah)} is part of $juzLabel.\n\n'
          'To listen to it offline with smooth, continuous recitation, '
          'download ${plural ? 'these Juz' : 'this Juz'} from:\n\n'
          'Quran \u2192 Juz wise \u2192 Juz list \u2192 $juzLabel',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Not now'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Open Juz list'),
          ),
        ],
      ),
    );

    if (openJuzList == true && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const JuzListScreen()),
      );
    }
  }

  String _ayahAudioUrl(int surahNumber, int verseNumber) {
    final surahPart = surahNumber.toString().padLeft(3, '0');
    final ayahPart = verseNumber.toString().padLeft(3, '0');
    return 'https://pub-51e5db1746bd40cabed10bc6f62928e5.r2.dev/qari/$surahPart$ayahPart.mp3';
  }

  // Highlights an ayah and scrolls to it
  void _highlightAndScrollToAyah(int ayahNumber) {
    if (_itemScrollController.isAttached) {
      _itemScrollController.scrollTo(
        index: ayahNumber,
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeInOutCubic,
        alignment: 0.25,
      );
    }

    final highlightColor = Theme.of(context).brightness == Brightness.dark
        ? Colors.amber.withValues(alpha: 0.5)
        : const Color(0xFF8D6E63).withValues(alpha: 0.3);

    _highlightsNotifier.value = [
      HighlightVerse(
        surah: _selectedSurah,
        verseNumber: ayahNumber,
        page: 0,
        color: highlightColor,
      ),
    ];
  }

  // Debug messages are switched off; set to true to see handover details.
  static const bool _showDebug = false;
  void _debugNote(String m) {
    if (!_showDebug || !mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(duration: const Duration(milliseconds: 1500), content: Text(m)),
    );
  }

  // While this clip plays, load the juz recording at the NEXT ayah so it
  // can take over the moment the clip ends (continuous recitation).
  Future<void> _prepareHandover(int surah, int ayah, int sessionId) async {
    try {
      await _qari.init();
      if (!mounted || sessionId != _playSessionId || !_isPlaying) return;
      final next = _qari.nextAfter(surah, ayah);
      _handoverTo = next;
      if (next != null) _qari.prepareAt(next.surah, next.ayah);
    } catch (_) {
      if (sessionId == _playSessionId) {
        _handoverTo = null;
      }
    }
  }

  // Sets the audio of one ayah. Checks offline downloads first, then falls back
  // to QariClipCache or streaming.
  Future<void> _setAyahSource(int surah, int ayah) async {
    final offlinePath = await OfflineQuranAudioService.localAyahPath(
      surah,
      ayah,
    );
    if (offlinePath != null) {
      await _audioPlayer.setFilePath(offlinePath);
      return;
    }

    final cache = QariClipCache.instance;
    final path = await cache.cachedPath(surah, ayah);
    if (path != null) {
      await _audioPlayer.setFilePath(path);
    } else {
      await _audioPlayer.setUrl(_ayahAudioUrl(surah, ayah));
    }
    final total = getVerseCount(surah);
    for (int n = ayah + 1; n <= ayah + 2 && n <= total; n++) {
      unawaited(cache.prefetch(surah, n));
    }
  }

  void _applySpeed() => _audioPlayer.setSpeed(audioSpeedNotifier.value);

  Future<void> _togglePlay(int startAyah) async {
    if (_isPlaying && _currentPlayingAyah == startAyah) {
      await _stopPlay();
      return;
    }

    final sessionId = ++_playSessionId;
    _currentPlayingAyah = startAyah;
    setState(() => _isPlaying = true);
    _highlightAndScrollToAyah(_currentPlayingAyah);

    try {
      _qariLive = false;
      _handoverTo = null;
      _playlistMode = false;
      _mergedStarts = null;
      _qari.cancelPrepared();
      await _qari.player.pause();
      if (!mounted || sessionId != _playSessionId || !_isPlaying) return;

      final isAyahJuzOffline = await QuranAudioService.isJuzDownloaded(
        getJuzNumber(_selectedSurah, _currentPlayingAyah),
      );
      if (!mounted || sessionId != _playSessionId || !_isPlaying) return;

      // Play straight from the juz recording if its Juz is downloaded offline,
      // or when starting ayah 1 of a short surah online
      if (isAyahJuzOffline ||
          (_currentPlayingAyah == 1 &&
              getVerseCount(_selectedSurah) <= 60 &&
              !_isSurahDownloaded)) {
        await _audioPlayer.stop();
        if (!mounted || sessionId != _playSessionId || !_isPlaying) return;
        _qariLive = false;
        await _qari.playAyah(_selectedSurah, _currentPlayingAyah);
        if (!mounted || sessionId != _playSessionId || !_isPlaying) return;
        _qariLive = true;
        return;
      }

      // A fully downloaded Surah plays as ONE joined file (smooth, no gaps,
      // keeps playing with the screen locked). If it cannot be joined, it plays
      // as a native playlist of ayahs instead.
      if (_isSurahDownloaded && await _startMergedPlayback(sessionId)) {
        return;
      }
      if (_isSurahDownloaded && await _startOfflinePlaylist(sessionId)) {
        return;
      }

      await _setAyahSource(_selectedSurah, _currentPlayingAyah);
      if (!mounted || sessionId != _playSessionId || !_isPlaying) return;

      await _audioPlayer.setSpeed(audioSpeedNotifier.value);
      if (!_isSurahDownloaded) {
        await _prepareHandover(_selectedSurah, _currentPlayingAyah, sessionId);
        if (!mounted || sessionId != _playSessionId || !_isPlaying) return;
      }

      await _audioPlayer.play();
    } catch (e) {
      if (mounted && sessionId == _playSessionId) {
        setState(() => _isPlaying = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 8),
            content: Text('Unable to play: $e'),
          ),
        );
      }
    }
  }

  // Advances to the next Ayah once the current one finishes playing
  Future<void> _onAyahAudioCompleted() async {
    if (!mounted || !_isPlaying) return;
    if (_qariLive) return; // the juz recording is in control now
    if (_playlistMode || _mergedStarts != null) {
      // the whole downloaded Surah has finished
      await _stopPlay();
      return;
    }
    final sessionId = _playSessionId;

    if (!_isSurahDownloaded) {
      if (_handoverTo == null) {
        _debugNote('handover: no target');
      } else {
        final next = _handoverTo!;
        final sw = Stopwatch()..start();
        final ok = await _qari.playPrepared();
        if (!mounted || sessionId != _playSessionId || !_isPlaying) return;
        _debugNote(
          ok
              ? 'handover OK: juz recording took over (${sw.elapsedMilliseconds} ms)'
              : 'handover FAILED (${sw.elapsedMilliseconds} ms):${_qari.lastPrepError ?? "not ready in time"}',
        );
        if (ok) {
          _qariLive = true;
          _handoverTo = null;
          _onQariAyah(next);
          return;
        }
      }
    }

    final maxAyahs = getVerseCount(_selectedSurah);
    final nextAyah = _currentPlayingAyah + 1;

    if (nextAyah > maxAyahs) {
      await _stopPlay();
      return;
    }

    _currentPlayingAyah = nextAyah;
    _highlightAndScrollToAyah(_currentPlayingAyah);
    setState(() {});

    try {
      await _setAyahSource(_selectedSurah, _currentPlayingAyah);
      if (!mounted || sessionId != _playSessionId || !_isPlaying) return;

      await _audioPlayer.setSpeed(audioSpeedNotifier.value);
      if (!_isSurahDownloaded) {
        await _prepareHandover(_selectedSurah, _currentPlayingAyah, sessionId);
        if (!mounted || sessionId != _playSessionId || !_isPlaying) return;
      }

      await _audioPlayer.play();
    } catch (e) {
      if (sessionId == _playSessionId) {
        await _stopPlay();
      }
    }
  }

  // Called as the Qari's recording moves from ayah to ayah: highlights it and,
  // when the recitation carries on into the next surah, follows it.
  void _onQariAyah(AyahTiming? t) {
    if (t == null || !mounted || !_isPlaying) return;
    if (!_qariLive) return;
    if (t.surah == _selectedSurah && t.ayah == _currentPlayingAyah) return;

    final sessionId = _playSessionId;
    _currentPlayingAyah = t.ayah;

    if (t.surah == _selectedSurah) {
      _highlightAndScrollToAyah(t.ayah);
      setState(() {});
      return;
    }

    setState(() {
      _selectedSurah = t.surah;
      _highlightsNotifier.value = [];
    });
    _checkOfflineStatus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isPlaying || sessionId != _playSessionId) return;
      if (_itemScrollController.isAttached) {
        _itemScrollController.jumpTo(index: 0);
      }
      _highlightAndScrollToAyah(t.ayah);
    });
  }

  // Which ayah is playing at this position of the joined file.
  int _ayahAtPosition(List<int> starts, Duration pos) {
    final ms =
        pos.inMilliseconds + 100; // small lead so the highlight is on time
    int lo = 0;
    int hi = starts.length - 2; // last ayah index
    if (hi < 0) return 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (starts[mid] <= ms) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo + 1;
  }

  // Plays the downloaded Surah as ONE file, starting at the tapped ayah.
  // Returns false if the joined file is not available, so the caller can use
  // the ayah playlist instead.
  Future<bool> _startMergedPlayback(int sessionId) async {
    final surah = _selectedSurah;
    final first = _currentPlayingAyah;

    MergedSurah? merged;
    try {
      merged = await OfflineQuranAudioService.ensureMerged(surah);
    } catch (_) {
      merged = null;
    }
    if (!mounted || sessionId != _playSessionId || !_isPlaying) return true;
    if (merged == null || first < 1 || first >= merged.starts.length) {
      return false;
    }

    try {
      await _audioPlayer.setFilePath(
        merged.path,
        initialPosition: Duration(milliseconds: merged.starts[first - 1]),
      );
    } catch (_) {
      return false;
    }
    if (!mounted || sessionId != _playSessionId || !_isPlaying) return true;

    _mergedStarts = merged.starts;
    await _audioPlayer.setSpeed(audioSpeedNotifier.value);
    if (!mounted || sessionId != _playSessionId || !_isPlaying) return true;

    await _audioPlayer.play();
    return true;
  }

  // A downloaded Surah is handed to the player as ONE playlist, so the phone's
  // audio system moves from ayah to ayah by itself. That keeps it playing with
  // the screen locked (a clip loaded one by one from Dart code gets cut off
  // there). Returns false if any ayah file is missing, so the caller can use
  // the old one-by-one way.
  Future<bool> _startOfflinePlaylist(int sessionId) async {
    final surah = _selectedSurah;
    final first = _currentPlayingAyah;
    final total = getVerseCount(surah);
    final sources = <AudioSource>[];
    for (int a = first; a <= total; a++) {
      final path = await OfflineQuranAudioService.localAyahPath(surah, a);
      if (path == null) return false;
      sources.add(AudioSource.file(path));
    }
    if (sources.isEmpty) return false;
    if (!mounted || sessionId != _playSessionId || !_isPlaying) return true;

    _playlistStartAyah = first;
    await _audioPlayer.setAudioSources(sources, initialIndex: 0);
    if (!mounted || sessionId != _playSessionId || !_isPlaying) return true;

    _playlistMode = true;
    await _audioPlayer.setSpeed(audioSpeedNotifier.value);
    if (!mounted || sessionId != _playSessionId || !_isPlaying) return true;

    await _audioPlayer.play();
    return true;
  }

  // Back from the lock screen: show the ayah that is being recited now.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        mounted &&
        (_playlistMode || _mergedStarts != null) &&
        _isPlaying &&
        _currentPlayingAyah > 0) {
      final starts = _mergedStarts;
      if (starts != null) {
        _currentPlayingAyah = _ayahAtPosition(starts, _audioPlayer.position);
      }
      _highlightAndScrollToAyah(_currentPlayingAyah);
      setState(() {});
    }
  }

  Future<void> _stopPlay() async {
    final sessionId = ++_playSessionId;
    _isPlaying = false; // first, so no player event can start another ayah
    _playlistMode = false;
    _mergedStarts = null;
    _qariLive = false;
    _handoverTo = null;
    _qari.cancelPrepared();
    await _qari.player.stop();
    await _audioPlayer.stop();
    if (!mounted || sessionId != _playSessionId) return;
    setState(() {
      _currentPlayingAyah = 0;
    });
    _highlightsNotifier.value = [];
  }

  Future<void> _copyAyah(int surahNumber, int verseNumber) async {
    String text = getVerse(surahNumber, verseNumber, verseEndSymbol: true);
    text +=
        '\n\nSurah ${getSurahNameEnglish(surahNumber)} ($surahNumber:$verseNumber)';
    text += '\n\nMercy Oceans App\nNaqshbandi Sufi Order';
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Ayah copied')));
    }
  }

  Future<void> _shareAyah(int surahNumber, int verseNumber) async {
    final text = getVerse(surahNumber, verseNumber, verseEndSymbol: true);
    final surahName = getSurahNameEnglish(surahNumber);
    await SharePlus.instance.share(
      ShareParams(
        text:
            '$text\n\nSurah $surahName ($surahNumber:$verseNumber)\n\nMercy Oceans App\nNaqshbandi Sufi Order',
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _playlistIndexSub?.cancel();
    _positionSub?.cancel();
    _playSessionId++;
    _downloadCancelToken?.cancel();
    _highlightsNotifier.dispose();
    _playerStateSubscription?.cancel();
    _qariAyahSub?.cancel();
    _qariStateSub?.cancel();
    audioSpeedNotifier.removeListener(_applySpeed);
    _qari.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: MediaQuery.textScalerOf(context).scale(56.0) + 40.0,
        title: Padding(
          padding: const EdgeInsets.only(top: 14),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: _selectedSurah,
              isExpanded: true,
              dropdownColor: Theme.of(context).cardColor,
              iconEnabledColor: primaryColor,
              style: TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.bold,
                fontFamily: 'alKitab',
                fontSize: 20,
              ),
              items: List.generate(114, (index) {
                int surahNum = index + 1;
                return DropdownMenuItem(
                  value: surahNum,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '$surahNum.${surahRoman(surahNum)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: primaryColor,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'Poppins',
                            fontSize: 15,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        getSurahNameArabic(surahNum),
                        style: TextStyle(
                          color: primaryColor,
                          fontFamily: 'alKitab',
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                );
              }),
              onChanged: (value) async {
                if (value != null && value != _selectedSurah) {
                  await _stopPlay();
                  if (!mounted) return;

                  setState(() {
                    _selectedSurah = value;
                    _highlightsNotifier.value = [];
                  });
                  _checkOfflineStatus();

                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted && _itemScrollController.isAttached) {
                      _itemScrollController.jumpTo(index: 0);
                    }
                  });
                }
              },
            ),
          ),
        ),
        centerTitle: true,
        actions: [
          QuranFontButton(
            color: primaryColor,
            onChanged: () {
              final active = _highlightsNotifier.value;
              if (active.isNotEmpty && _itemScrollController.isAttached) {
                _itemScrollController.jumpTo(
                  index: active.first.verseNumber,
                  alignment: 0.25,
                );
              }
            },
          ),
          IconButton(
            tooltip: _isDownloadingSurah
                ? 'Cancel download'
                : _isCoveredByJuz
                ? 'Available offline via downloaded Juz'
                : _isSurahDownloaded
                ? 'Downloaded offline (tap to delete)'
                : 'How to download this Surah for offline listening',
            onPressed: _handleDownloadTap,
            icon: _isDownloadingSurah
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      value: _downloadProgress > 0 ? _downloadProgress : null,
                      strokeWidth: 2.5,
                      color: primaryColor,
                    ),
                  )
                : Icon(
                    _isSurahDownloaded
                        ? Icons.download_done_rounded
                        : Icons.download_for_offline_outlined,
                    color: _isSurahDownloaded
                        ? const Color(0xFFD4AF37)
                        : primaryColor,
                  ),
          ),
          AudioSpeedButton(color: primaryColor),
        ],
      ),
      body: SafeArea(
        child: ReadingPinchZoom(
          child: ListenableBuilder(
            listenable: Listenable.merge([
              readingZoomNotifier,
              QuranReadingStyle.indoPak,
            ]),
            builder: (context, child) {
              final scale = readingZoomNotifier.value;
              final useIndoPak = QuranReadingStyle.indoPak.value;
              return QuranSurahListView(
                basmallahBuilder: useIndoPak
                    ? (context, number) => indoPakOpening(context, number)
                    : null,
                surahNumber: _selectedSurah,
                highlights: _highlightsNotifier.value,
                itemScrollController: _itemScrollController,
                fontSize: 25 * scale,
                initialScrollIndex: widget.highlightAyah ?? 0,
                isTajweed: true,
                isDarkMode: isDark,
                ayahBuilder:
                    (
                      context,
                      surahNumber,
                      verseNumber,
                      pageNumber,
                      othmanicText,
                      isHighlighted,
                      highlightColor,
                    ) {
                      final bool isCurrentlyPlaying =
                          _isPlaying && _currentPlayingAyah == verseNumber;
                      final bool isSajdah = isSajdahAyah(
                        surahNumber,
                        verseNumber,
                      );

                      return SajdahGlowWrapper(
                        isSajdah: isSajdah,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: isSajdah
                              ? EdgeInsets.zero
                              : const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                          decoration: BoxDecoration(
                            color: isHighlighted
                                ? highlightColor.withValues(alpha: 0.15)
                                : Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isHighlighted
                                  ? highlightColor
                                  : isSajdah
                                  ? const Color(0xFFD4AF37)
                                  : primaryColor.withValues(alpha: 0.1),
                              width: (isHighlighted || isSajdah) ? 1.5 : 1,
                            ),
                            boxShadow: [
                              if (!isDark && !isHighlighted)
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.03),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: primaryColor.withValues(alpha: 0.05),
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(15),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        if (!useIndoPak || surahNumber != 1) Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: primaryColor.withValues(
                                              alpha: 0.1,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Text(
                                            ' $verseNumber',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: primaryColor,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                        if (isSajdah) const SajdahBadge(),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        // Dynamic Play/Pause Button
                                        InkWell(
                                          onTap: () => _togglePlay(verseNumber),
                                          child: Icon(
                                            isCurrentlyPlaying
                                                ? Icons.pause_circle_filled
                                                : Icons.play_circle_outline,
                                            size: 26,
                                            color: isCurrentlyPlaying
                                                ? const Color(0xFFD4AF37)
                                                : primaryColor,
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        InkWell(
                                          onTap: () => _copyAyah(
                                            surahNumber,
                                            verseNumber,
                                          ),
                                          child: Icon(
                                            Icons.copy,
                                            size: 18,
                                            color: primaryColor,
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        InkWell(
                                          onTap: () => _shareAyah(
                                            surahNumber,
                                            verseNumber,
                                          ),
                                          child: Icon(
                                            Icons.share_outlined,
                                            size: 18,
                                            color: primaryColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: useIndoPak
                                    ? IndoPakVerse(
                                        surah: surahNumber,
                                        ayah: verseNumber,
                                        fontSize: 25 * scale,
                                      )
                                    : othmanicText,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
              );
            },
          ),
        ),
      ),
    );
  }
}
