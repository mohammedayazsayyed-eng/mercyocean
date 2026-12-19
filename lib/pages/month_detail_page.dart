import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_theme.dart';
import '../service/api_service.dart';
import '../utils/html_text_utils.dart';
import '../widgets/dua_audio_bar.dart';
import 'grand_dua_page.dart';

class MonthDetailPage extends StatefulWidget {
  final String title;
  final String slug;

  const MonthDetailPage({super.key, required this.title, required this.slug});

  @override
  State<MonthDetailPage> createState() => _MonthDetailPageState();
}

class _MonthDetailPageState extends State<MonthDetailPage> {
  static const String _shabanSlug = 'adab-of-the-night-baraah-15th-of-shaban';
  static const String _shabanAudioUrl =
      'https://pub-51e5db1746bd40cabed10bc6f62928e5.r2.dev/shaban_dua.mp3';

  final ApiService _apiService = ApiService();
  late Future<String?> _contentFuture;

  AudioPlayer? _audioPlayer;
  StreamSubscription<PlayerState>? _playerStateSub;
  Future<void>? _audioPrepFuture;
  bool _isAudioLoaded = false;
  bool _waitingToPlay = false;

  bool get _isShaban => widget.slug == _shabanSlug;

  @override
  void initState() {
    super.initState();
    _contentFuture = _fetchContent();
    if (_isShaban) {
      _audioPlayer = AudioPlayer();
      _playerStateSub = _audioPlayer!.playerStateStream.listen((state) {
        if (!mounted) return;
        if (state.processingState == ProcessingState.completed) {
          _audioPlayer?.pause();
          _audioPlayer?.seek(Duration.zero);
        }
      });
      _audioPrepFuture = _prepareShabanAudio();
    }
  }

  Future<File> _cachedAudioFile() async {
    final dir = await getTemporaryDirectory();
    return File('${dir.path}/shaban_dua.mp3');
  }

  Future<void> _cacheAudioInBackground(File target) async {
    final temp = File('${target.path}.part');
    try {
      await Dio().download(_shabanAudioUrl, temp.path);
      if (await temp.exists() && await temp.length() > 0) {
        await temp.rename(target.path);
      }
    } catch (_) {
      if (await temp.exists()) {
        await temp.delete();
      }
    }
  }

  Future<void> _prepareShabanAudio() async {
    final player = _audioPlayer;
    if (player == null) return;

    try {
      final cached = await _cachedAudioFile();
      if (await cached.exists() && await cached.length() > 0) {
        await player.setFilePath(cached.path);
        _isAudioLoaded = true;
        return;
      }

      // First visit: preload quietly from R2 and cache locally for instant future opens
      unawaited(_cacheAudioInBackground(cached));
      await player.setUrl(_shabanAudioUrl);
      _isAudioLoaded = true;
    } catch (e) {
      debugPrint('Sha\'ban Dua audio preload error: $e');
    }
  }

  Future<void> _toggleShabanAudio() async {
    final player = _audioPlayer;
    if (player == null) return;

    try {
      if (!_isAudioLoaded) {
        setState(() => _waitingToPlay = true);
        _audioPrepFuture ??= _prepareShabanAudio();
        await _audioPrepFuture;
        if (!_isAudioLoaded) {
          await player.setUrl(_shabanAudioUrl);
          _isAudioLoaded = true;
        }
        if (!mounted) return;
        setState(() => _waitingToPlay = false);
      }

      if (player.processingState == ProcessingState.completed) {
        await player.seek(Duration.zero);
        await player.play();
        return;
      }

      if (player.playing) {
        await player.pause();
      } else {
        await player.play();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _waitingToPlay = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to play Dua audio. Check your connection.'),
          ),
        );
      }
    }
  }

  Future<String?> _fetchContent() async {
    final pages = await _apiService.getPages(widget.slug);
    if (pages == null || pages.isEmpty) return null;
    return pages[0].content;
  }

  Future<void> _handleLinkTap(String? url) async {
    if (url == null) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not open link')));
    }
  }

  /// Splits the Sha'ban WordPress HTML into (before, dua, after) so ONLY the
  /// Arabic Dua and its transliteration are inside the tappable highlighted card.
  ({String before, String dua, String after})? _splitShabanDuaHtml(
    String rawHtml,
  ) {
    // Strip any WordPress <audio> block so we never show duplicate players
    final html = rawHtml
        .replaceAll(
          RegExp(
            r'<figure\b[^>]*wp-block-audio[^>]*>[\s\S]*?</figure>',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(
          RegExp(r'<audio\b[^>]*>[\s\S]*?</audio>', caseSensitive: false),
          '',
        );

    // Match ONLY the single <p> containing the Arabic Dua (never crossing other <p> tags)
    final arabicMatch = RegExp(
      r'<p\b[^>]*>(?:(?!</?p\b)[\s\S])*?(?:يا(?:\s|&nbsp;)*ذا(?:\s|&nbsp;)*المن|ظهر(?:\s|&nbsp;)*اللاجئين|شقاوتي)(?:(?!</p>)[\s\S])*?</p>',
      caseSensitive: false,
    ).firstMatch(html);

    if (arabicMatch == null) return null;

    final duaStart = arabicMatch.start;
    int duaEnd = arabicMatch.end;

    // Include immediately following transliteration <p> block(s) of this Dua
    final rest = html.substring(duaEnd);
    final nextParagraph = RegExp(
      r'^\s*(<p\b[^>]*>(?:(?!</p>)[\s\S])*?</p>)',
      caseSensitive: false,
    );

    int offset = 0;
    int matchedEnd = 0;
    for (int i = 0; i < 4; i++) {
      final m = nextParagraph.firstMatch(rest.substring(offset));
      if (m == null) break;
      final pHtml = m.group(1)!;
      final plain = pHtml
          .replaceAll(RegExp(r'<[^>]*>'), '')
          .replaceAll(RegExp(r'&nbsp;|\s+'), '')
          .trim();

      if (plain.isEmpty) {
        offset += m.end;
        continue;
      }

      final isTranslitPart = RegExp(
        r'(?:allahumma|dha.?l\s*manni|dhahru|ummi.?l\s*kitaab|ilahi|tajalli|sahbihi|yamhu)',
        caseSensitive: false,
      ).hasMatch(pHtml);
      if (!isTranslitPart) break;

      offset += m.end;
      matchedEnd = offset;
    }

    duaEnd += matchedEnd;

    return (
      before: html.substring(0, duaStart),
      dua: html.substring(duaStart, duaEnd),
      after: html.substring(duaEnd),
    );
  }

  Map<String, Style> _htmlStyles(bool isDark) => {
    'body': Style(
      fontFamily: 'Nunito',
      fontSize: FontSize(14),
      color: isDark ? AppColors.darkText : AppColors.lightText,
      lineHeight: LineHeight(1.8),
      margin: Margins.zero,
      padding: HtmlPaddings.zero,
    ),
    'p.arabic-content': Style(
      fontFamily: 'Neirizi',
      fontSize: FontSize(15),
      fontWeight: FontWeight.w500,
      lineHeight: LineHeight(2.0),
      direction: TextDirection.rtl,
      textAlign: TextAlign.right,
      color: isDark ? AppColors.darkText : AppColors.lightText,
    ),
    'h1': Style(
      fontFamily: 'Poppins',
      fontSize: FontSize(20),
      fontWeight: FontWeight.w700,
      color: AppColors.gold,
    ),
    'h2': Style(
      fontFamily: 'Poppins',
      fontSize: FontSize(18),
      fontWeight: FontWeight.w700,
      color: AppColors.gold,
    ),
    'h3': Style(
      fontFamily: 'Poppins',
      fontSize: FontSize(16),
      fontWeight: FontWeight.w600,
      color: AppColors.gold,
    ),
    'li': Style(
      fontFamily: 'Nunito',
      fontSize: FontSize(14),
      lineHeight: LineHeight(1.8),
      color: isDark ? AppColors.darkText : AppColors.lightText,
    ),
  };

  Widget _buildHtmlBlock(String html, bool isDark) {
    return Html(
      data: preventHyphenLineBreaks(html),
      onLinkTap: (url, attributes, element) => _handleLinkTap(url),
      style: _htmlStyles(isDark),
    );
  }

  Widget _buildTappableDuaCard(String duaHtml, bool isDark) {
    final player = _audioPlayer!;

    return StreamBuilder<PlayerState>(
      stream: player.playerStateStream,
      builder: (context, snapshot) {
        final state = snapshot.data;
        final isActive =
            (state?.playing ?? false) &&
            state?.processingState != ProcessingState.completed;

        return GestureDetector(
          onTap: _toggleShabanAudio,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: double.infinity,
            margin: const EdgeInsets.symmetric(vertical: 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isActive
                  ? AppColors.gold.withValues(alpha: isDark ? 0.18 : 0.14)
                  : (isDark ? AppColors.darkSurface : AppColors.lightSurface),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isActive
                    ? AppColors.gold
                    : AppColors.gold.withValues(alpha: 0.35),
                width: isActive ? 1.6 : 1.0,
              ),
              boxShadow: isActive
                  ? AppShadows.goldGlow
                  : (isDark
                        ? AppShadows.cardShadowDark
                        : AppShadows.cardShadowLight),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      isActive
                          ? Icons.pause_circle_filled_rounded
                          : Icons.play_circle_outline_rounded,
                      color: AppColors.gold,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isActive
                          ? 'Playing Dua • Tap to pause'
                          : 'Tap Dua to listen',
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.gold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildHtmlBlock(duaHtml, isDark),
              ],
            ),
          ),
        );
      },
    );
  }

  // Gold button under the Sha'ban Dua: opens The Grand Transmitted Dua.
  Widget _buildGrandDuaButton(bool isDark) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const GrandDuaPage()),
      ),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.gold.withValues(alpha: 0.7),
            width: 1.4,
          ),
          boxShadow: isDark
              ? AppShadows.cardShadowDark
              : AppShadows.cardShadowLight,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: AppGradients.goldShimmer,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.menu_book_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Read The Grand Transmitted Dua',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppColors.darkText : AppColors.lightText,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Tap to open • English, Transliteration, Türkçe, Русский',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.gold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: AppColors.gold,
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _playerStateSub?.cancel();
    _audioPlayer?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: isDark
              ? AppGradients.darkBackground
              : AppGradients.lightBackground,
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(context, isDark),
              if (_isShaban && _audioPlayer != null)
                RepaintBoundary(
                  child: DuaAudioBar(
                    player: _audioPlayer!,
                    isLoading: _waitingToPlay,
                    onTogglePlay: _toggleShabanAudio,
                  ),
                ),
              Expanded(child: _buildBody(isDark)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkNavBar : AppColors.lightNavBar,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
        boxShadow: isDark
            ? AppShadows.navBarShadowDark
            : AppShadows.navBarShadowLight,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                borderRadius: BorderRadius.circular(12),
                boxShadow: isDark
                    ? AppShadows.cardShadowDark
                    : AppShadows.cardShadowLight,
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 18,
                color: isDark ? AppColors.darkText : AppColors.lightText,
              ),
            ),
          ),
          const Spacer(),
          ShaderMask(
            shaderCallback: (bounds) =>
                AppGradients.goldShimmer.createShader(bounds),
            child: Text(
              widget.title,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const Spacer(),
          const SizedBox(width: 42),
        ],
      ),
    );
  }

  Widget _buildBody(bool isDark) {
    return FutureBuilder<String?>(
      future: _contentFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.gold),
          );
        }

        if (snapshot.hasError || snapshot.data == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.wifi_off_rounded,
                    color: AppColors.gold,
                    size: 48,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Failed to load content',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => setState(() {
                      _contentFuture = _fetchContent();
                    }),
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            ),
          );
        }

        final rawHtml = snapshot.data!;
        final split = _isShaban ? _splitShabanDuaHtml(rawHtml) : null;

        if (split != null) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (split.before.trim().isNotEmpty)
                  _buildHtmlBlock(split.before, isDark),
                _buildTappableDuaCard(split.dua, isDark),
                _buildGrandDuaButton(isDark),
                if (split.after.trim().isNotEmpty)
                  _buildHtmlBlock(split.after, isDark),
              ],
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_isShaban) _buildGrandDuaButton(isDark),
              _buildHtmlBlock(rawHtml, isDark),
            ],
          ),
        );
      },
    );
  }
}