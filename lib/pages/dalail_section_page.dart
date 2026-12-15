import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import '../config/app_theme.dart';
import '../service/api_service.dart';
import '../service/reading_zoom.dart';
import '../widgets/asma_ul_husna_guide.dart';
import '../widgets/asma_an_nabi_guide.dart';

class DalailSectionPage extends StatefulWidget {
  final String title;
  final String slug;

  const DalailSectionPage({super.key, required this.title, required this.slug});

  @override
  State<DalailSectionPage> createState() => _DalailSectionPageState();
}

// These sections have no separate EN/AR markup, so their content stays visible in both modes.
const Set<String> _slugsWithoutArabic = {
  'method-to-read-dalail-al-khayrat',
  'app-asma-ul-husna',
  'app-asma-an-nabi',
};

const Map<String, List<({String heading, String slug})>> _bundledSlugs = {
  'app-first-part-monday': [
    (heading: 'Opening Dua', slug: 'app-openning-dua-for-dalail-al-khayrat'),
    (heading: 'Asma ul-Husna', slug: 'app-asma-ul-husna'),
    (heading: 'Asma an-Nabi', slug: 'app-asma-an-nabi'),
    (heading: 'Monday (first Part)', slug: 'app-first-part-monday'),
  ],
  'app-monday-last-part-dalail-al-khayrat': [
    (
      heading: 'Monday (Last Part)',
      slug: 'app-monday-last-part-dalail-al-khayrat',
    ),
    (heading: 'Completion Dua', slug: 'app-dua-of-completion'),
  ],
};

class _LoadedSection {
  final String slug;
  final String? heading;
  final String html;
  final bool hasArabicToggle;

  const _LoadedSection({
    required this.slug,
    required this.heading,
    required this.html,
    required this.hasArabicToggle,
  });
}

class _DalailSectionPageState extends State<DalailSectionPage> {
  final ApiService _apiService = ApiService();
  late Future<List<_LoadedSection>?> _contentFuture;
  bool _showArabic = false;

  bool get _hasArabicToggle =>
      _bundledSlugs.containsKey(widget.slug) ||
      !_slugsWithoutArabic.contains(widget.slug);

  @override
  void initState() {
    super.initState();
    _contentFuture = _fetchContent();
  }

  Future<String?> _fetchSingleSlug(String slug) async {
    final pages = await _apiService.getPages(slug);
    if (pages == null || pages.isEmpty) return null;
    return pages[0].content;
  }

  Future<List<_LoadedSection>?> _fetchContent() async {
    final bundle = _bundledSlugs[widget.slug];
    if (bundle == null) {
      final html = await _fetchSingleSlug(widget.slug);
      if (html == null || html.trim().isEmpty) return null;
      return [
        _LoadedSection(
          slug: widget.slug,
          heading: null,
          html: html,
          hasArabicToggle: !_slugsWithoutArabic.contains(widget.slug),
        ),
      ];
    }

    final sections = <_LoadedSection>[];
    for (final part in bundle) {
      final partHtml = await _fetchSingleSlug(part.slug);
      if (partHtml != null && partHtml.trim().isNotEmpty) {
        sections.add(
          _LoadedSection(
            slug: part.slug,
            heading: part.heading,
            html: partHtml,
            hasArabicToggle: !_slugsWithoutArabic.contains(part.slug),
          ),
        );
      }
    }

    return sections.isEmpty ? null : sections;
  }

  String _cleanHtml(String rawHtml, bool isDark, {String? slug}) {
    var html = rawHtml
        .replaceAll(
          // Matches the whole <style> ... </style> block and deletes it
          RegExp(r'<style\b[^>]*>[\s\S]*?</style>', caseSensitive: false),
          '',
        )
        .replaceAllMapped(
          // Matches <strong> whose text begins with a digit, e.g. "1. Step"
          RegExp(
            r'<strong\b([^>]*)>(\s*\d[^<]*)</strong>',
            caseSensitive: false,
          ),
          // Injects a green inline color so numbered steps stand out
          (m) =>
              '<strong${m[1]} style="color: ${isDark ? '#4ADE80' : '#0E7C3A'};">${m[2]}</strong>',
        );

    // Ensure Asma ul-Husna uses ﷻ (\uFDFB) and Asma an-Nabi uses ﷺ (\uFDFA)
    if (slug == 'app-asma-ul-husna') {
      html = html.replaceAll('\uFDFA', '\uFDFB');
    } else if (slug == 'app-asma-an-nabi') {
      html = html.replaceAll('\uFDFB', '\uFDFA');
    }

    // Render both ﷻ and ﷺ in Neirizi so they display cleanly on iOS/Android
    html = html.replaceAllMapped(
      RegExp(r'([\uFDFA\uFDFB])'),
      (m) =>
          '<span style="font-family: \'Neirizi\'; font-size: 20px;">${m[1]}</span>',
    );

    return html;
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

          const SizedBox(width: 8),
          Expanded(
            child: ShaderMask(
              shaderCallback: (bounds) =>
                  AppGradients.goldShimmer.createShader(bounds),
              child: Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),

          ReadingZoomButton(color: AppColors.gold, boxed: true),

          if (_hasArabicToggle) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => setState(() => _showArabic = !_showArabic),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSurface
                      : AppColors.lightSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.6),
                    width: 1.2,
                  ),
                  boxShadow: isDark
                      ? AppShadows.cardShadowDark
                      : AppShadows.cardShadowLight,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // EN button
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOut,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: !_showArabic
                            ? AppColors.gold
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                        border: !_showArabic
                            ? null
                            : Border.all(
                                color: AppColors.gold.withValues(alpha: 0.4),
                                width: 1,
                              ),
                      ),
                      child: Text(
                        'EN',
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: !_showArabic
                              ? Colors.white
                              : isDark
                              ? AppColors.darkSubText
                              : Colors.black,
                        ),
                      ),
                    ),
                    // AR button
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOut,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _showArabic
                            ? AppColors.gold
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                        border: _showArabic
                            ? null
                            : Border.all(
                                color: AppColors.gold.withValues(alpha: 0.4),
                                width: 1,
                              ),
                      ),
                      child: Text(
                        'AR',
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _showArabic
                              ? Colors.white
                              : isDark
                              ? AppColors.darkSubText
                              : Colors.black,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// In the Monday (first Part) page, the written lists of Names inside
  /// Asma ul-Husna and Asma an-Nabi are replaced by their guided cards.
  Widget _buildSection(_LoadedSection section, bool isDark) {
    if (widget.slug == 'app-first-part-monday' &&
        section.slug == 'app-asma-ul-husna') {
      final cleaned = _cleanHtml(section.html, isDark, slug: section.slug);
      final split = _splitAtNames(cleaned);
      if (split != null) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (split.before.trim().isNotEmpty)
              _buildSectionHtml(section, isDark, cleanedHtml: split.before),
            MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.noScaling),
              child: const AsmaUlHusnaGuide(),
            ),
            if (split.after.trim().isNotEmpty)
              _buildSectionHtml(section, isDark, cleanedHtml: split.after),
          ],
        );
      }
    }

    if (widget.slug == 'app-first-part-monday' &&
        section.slug == 'app-asma-an-nabi') {
      final cleaned = _cleanHtml(section.html, isDark, slug: section.slug);
      final split = _splitAtProphetNames(cleaned);
      if (split != null) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (split.before.trim().isNotEmpty)
              _buildSectionHtml(section, isDark, cleanedHtml: split.before),
            MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.noScaling),
              child: AsmaAnNabiGuide(closingLine: split.closingLine),
            ),
            if (split.after.trim().isNotEmpty)
              _buildSectionHtml(section, isDark, cleanedHtml: split.after),
          ],
        );
      }
    }

    return _buildSectionHtml(section, isDark);
  }

  /// Splits the section at the "The Names of Allah" heading.
  ({String before, String after})? _splitAtNames(String html) {
    final heading = RegExp(
      r'<(h[1-6]|p|div)\b[^>]*>(?:\s|<[^>]+>)*The Names of Allah(?:\s|<[^>]+>)*</\1>',
      caseSensitive: false,
    ).firstMatch(html);
    if (heading == null) return null;

    final before = html.substring(0, heading.start);
    var pos = heading.end;

    final paragraph = RegExp(
      r'\s*<p\b[^>]*>[\s\S]*?</p>',
      caseSensitive: false,
    );
    var consumed = false;
    while (true) {
      final m = paragraph.matchAsPrefix(html, pos);
      if (m == null) break;
      final chunk = m.group(0)!.toLowerCase();
      final isNamesList = chunk.contains('\uFDFB') ||
          chunk.contains('جلاله') ||
          chunk.contains('jalalah') ||
          chunk.contains('jalaluh') ||
          chunk.contains('lang="ar"') ||
          chunk.contains("lang='ar'") ||
          chunk.contains('arabic-content');
      if (!isNamesList) break;
      pos = m.end;
      consumed = true;
    }

    if (!consumed) {
      final next = RegExp(r'<h[1-6]\b', caseSensitive: false)
          .firstMatch(html.substring(pos));
      pos = next == null ? html.length : pos + next.start;
    }

    return (before: before, after: html.substring(pos));
  }

  String _decodeHtmlEntities(String input) {
    return input
        .replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'), (m) {
          final code = int.tryParse(m[1]!, radix: 16);
          return code != null ? String.fromCharCode(code) : m[0]!;
        })
        .replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
          final code = int.tryParse(m[1]!);
          return code != null ? String.fromCharCode(code) : m[0]!;
        })
        .replaceAll('&rsquo;', '’')
        .replaceAll('&lsquo;', '‘')
        .replaceAll('&rdquo;', '”')
        .replaceAll('&ldquo;', '“')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('\u00A0', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'");
  }

  /// Splits Asma an-Nabi right after "ashrafu asmā’ihi" and ends after
  /// "Salla Llahu ... wa sallam", leaving "Allahumma ya Rabbi bijahi..." below.
  ({
    String before,
    String closingLine,
    String after,
  })? _splitAtProphetNames(String html) {
    final startMatch = RegExp(
      r'ashrafu(?:[\s\u00A0]|&nbsp;|<[^>]+>)+asm[^\s<]{1,15}ihi',
      caseSensitive: false,
    ).firstMatch(html);
    if (startMatch == null) return null;

    final endMatch = RegExp(
      r'[sṣ]all[^\s<]{1,6}(?:[\s\u00A0]|&nbsp;|<[^>]+>)+a?ll[^\s<]{1,6}hu[\s\S]{5,140}?wa(?:[\s\u00A0]|&nbsp;|<[^>]+>)+sallam[a]?',
      caseSensitive: false,
    ).firstMatch(html.substring(startMatch.end));
    if (endMatch == null) return null;

    final namesStart = startMatch.end;
    final closingStart = startMatch.end + endMatch.start;
    final closingEnd = startMatch.end + endMatch.end;

    final before = '${html.substring(0, namesStart)}</p>';
    final closingLine = _decodeHtmlEntities(
      html
          .substring(closingStart, closingEnd)
          .replaceAll(RegExp(r'<[^>]*>'), ' '),
    ).replaceAll(RegExp(r'\s+'), ' ').trim();

    var after = html.substring(closingEnd).trim();
    after = after.replaceFirst(RegExp(r'^[\s❁❃❀•*]+'), '');
    if (after.isNotEmpty && !after.startsWith('<')) {
      after = '<p>$after';
    }

    return (
      before: before,
      closingLine: closingLine,
      after: after,
    );
  }

  Widget _buildSectionHtml(
    _LoadedSection section,
    bool isDark, {
    String? cleanedHtml,
  }) {
    final hideEnglishParagraphs = section.hasArabicToggle && _showArabic;
    final showArabicBlocks = !section.hasArabicToggle || _showArabic;

    return Html(
      data: cleanedHtml ?? _cleanHtml(section.html, isDark, slug: section.slug),
      style: {
        'body': Style(
          fontFamily: 'Nunito',
          fontSize: FontSize(18),
          color: isDark ? AppColors.darkText : AppColors.lightText,
          lineHeight: LineHeight(1.7),
          margin: Margins.zero,
          padding: HtmlPaddings.zero,
          textAlign: TextAlign.justify,
        ),
        'p': Style(
          color: isDark ? AppColors.darkText : AppColors.lightText,
          fontSize: FontSize(18),
          margin: Margins.only(bottom: 12),
          display: hideEnglishParagraphs ? Display.none : Display.block,
          direction: TextDirection.ltr,
          textAlign: TextAlign.justify,
        ),
        '*[lang="ar"]': Style(
          fontFamily: 'Neirizi',
          fontSize: FontSize(20),
          lineHeight: LineHeight(2.0),
          textAlign: TextAlign.justify,
          direction: TextDirection.rtl,
          margin: Margins.zero,
          display: showArabicBlocks ? Display.block : Display.none,
        ),
        'div': Style(
          color: isDark ? AppColors.darkText : AppColors.lightText,
        ),
        'p.arabic-content': Style(
          fontFamily: 'Neirizi',
          fontSize: FontSize(22),
          fontWeight: const FontWeight(500),
          lineHeight: LineHeight(2.0),
          direction: TextDirection.rtl,
          display: showArabicBlocks ? Display.block : Display.none,
          textAlign: TextAlign.justify,
          margin: Margins.zero,
          color: isDark ? AppColors.darkText : AppColors.lightText,
        ),
        'h1': Style(
          fontFamily: 'Poppins',
          color: AppColors.gold,
          fontSize: FontSize(20),
          fontWeight: FontWeight.w700,
        ),
        'h2': Style(
          fontFamily: 'Poppins',
          color: AppColors.gold,
          fontSize: FontSize(22),
          fontWeight: FontWeight.w700,
        ),
        'h3': Style(
          fontFamily: 'Poppins',
          color: AppColors.gold,
          fontSize: FontSize(20),
          fontWeight: FontWeight.w700,
        ),
        'h4': Style(
          fontFamily: 'Poppins',
          color: AppColors.gold,
          fontSize: FontSize(18),
          fontWeight: FontWeight.w700,
        ),
        'img': Style(
          width: Width(100, Unit.percent),
          display: Display.block,
        ),
      },
    );
  }

  Widget _buildBody(bool isDark) {
    return FutureBuilder<List<_LoadedSection>?>(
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

        final sections = snapshot.data!;

        return ValueListenableBuilder<double>(
          valueListenable: readingZoomNotifier,
          builder: (context, scale, _) {
            return ReadingPinchZoom(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (int i = 0; i < sections.length; i++) ...[
                        if (i > 0)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Divider(
                              color: AppColors.gold.withValues(alpha: 0.35),
                              thickness: 1,
                            ),
                          ),
                        if (sections[i].heading != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(
                              sections[i].heading!,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                color: AppColors.gold,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        _buildSection(sections[i], isDark),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}