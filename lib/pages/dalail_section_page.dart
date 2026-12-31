import 'dalail_recitation.dart';
import 'package:mercyocean/widgets/mercy_reader.dart';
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
  'app-sunday-dalail-al-khayrat': [
    (heading: '', slug: 'app-sunday-dalail-al-khayrat'),
    (heading: 'Completion Dua', slug: 'app-dua-of-completion'),
  ],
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
  late final DalailSession? _session = DalailSession.forPage(widget.slug);
  @override
  void dispose() {
    _session?.dispose();
    super.dispose();
  }

  Widget _reading(_LoadedSection section, bool dark, double scale) {
    final a = _session;
    if (a == null) {
      return _buildSection(section, dark);
    }
    final slug = section.slug;
    final ar = _showArabic;
    final monday = a.name == 'monday-first';
    Widget opening(List<_Phrase> lines, int end) =>
        _Opening(a, lines, end, ar, key: ValueKey(lines.first.$1));
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.gold,
        ),
      ),
    );
    if (slug == 'app-asma-an-nabi') {
      return _buildSection(section, dark);
    }
    if (slug == 'app-openning-dua-for-dalail-al-khayrat') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          opening(_longOpening, 111400),
          ExpansionTile(
            title: const Text('Full written version'),
            children: [_buildSection(section, dark)],
          ),
        ],
      );
    }
    if (slug == 'app-asma-ul-husna' ||
        a.name == 'friday' && slug == widget.slug) {
      final shift = monday ? 0 : 54480;
      List<_Phrase> shifted(List<_Phrase> lines) => [
        for (final l in lines) (l.$1 - shift, l.$2, l.$3),
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!monday) ...[
            heading('Opening Dua'),
            opening(_shortOpening, 55700),
            heading('Asma ul-Husna'),
          ],
          opening(shifted(_beforeNames), 132490 - shift),
          MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.noScaling),
            child: AsmaUlHusnaGuide(audio: a),
          ),
          opening(shifted(_afterNames), 577250 - shift),
          if (monday)
            ExpansionTile(
              title: const Text('Additional written duas'),
              children: [_additional(section, dark)],
            ),
          if (!monday) ...[
            heading('Friday'),
            _mainReading(section, dark, scale, a),
          ],
        ],
      );
    }
    if (slug != widget.slug) {
      return _mainReading(section, dark, scale, a);
    }
    final slow = a.name == 'sunday';
    final showDua = !monday && a.name != 'monday-last';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showDua) ...[
          heading('Opening Dua'),
          opening(slow ? _longOpening : _shortOpening, slow ? 111400 : 55700),
          heading(a.name[0].toUpperCase() + a.name.substring(1)),
        ],
        _mainReading(section, dark, scale, a),
      ],
    );
  }

  Widget _additional(_LoadedSection section, bool dark) {
    final cleaned = _cleanHtml(section.html, dark, slug: section.slug);
    final split = _splitAtNames(cleaned);
    if (split == null) {
      return _buildSectionHtml(section, dark);
    }
    return _buildSectionHtml(
      section,
      dark,
      cleanedHtml: split.before + split.after,
    );
  }

  Widget _mainReading(
    _LoadedSection section,
    bool dark,
    double scale,
    DalailSession a,
  ) {
    final body = _buildSection(section, dark);
    final main = DalailGuide(
      session: a,
      slug: section.slug,
      arabic: _showArabic,
      scale: scale,
      child: body,
    );
    final t = _basmala[a.name];
    if (t == null || section.slug != widget.slug) {
      return main;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Opening(
          a,
          [(t.$1, _shortOpening.first.$2, _shortOpening.first.$3)],
          t.$2,
          _showArabic,
        ),
        main,
      ],
    );
  }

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
      String? partHtml;
      try {
        partHtml = await _fetchSingleSlug(part.slug);
      } catch (_) {
        if (part.slug != 'app-dua-of-completion' || sections.isEmpty) {
          rethrow;
        }
        continue;
      }
      if (widget.slug == 'app-sunday-dalail-al-khayrat' &&
          part.slug == widget.slug &&
          (partHtml == null || partHtml.trim().isEmpty)) {
        return null;
      }
      if (partHtml != null && partHtml.trim().isNotEmpty) {
        sections.add(
          _LoadedSection(
            slug: part.slug,
            heading: part.heading.isEmpty ? null : part.heading,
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

    // Render both ﷻ and ﷺ in alKitab so they display cleanly on iOS/Android
    html = html.replaceAllMapped(
      RegExp(r'([\uFDFA\uFDFB])'),
      (m) =>
          '<span style="font-family: \'alKitab\'; font-size: 20px;">${m[1]}</span>',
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
              const MercyTextBar(),
              Expanded(child: _buildBody(isDark)),
              if (_session != null) DalailControls(session: _session),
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
              child: AsmaAnNabiGuide(
                audio: _session,
                closingLine: split.closingLine,
              ),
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
      final isNamesList =
          chunk.contains('\uFDFB') ||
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
      final next = RegExp(
        r'<h[1-6]\b',
        caseSensitive: false,
      ).firstMatch(html.substring(pos));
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
  ({String before, String closingLine, String after})? _splitAtProphetNames(
    String html,
  ) {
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

    return (before: before, closingLine: closingLine, after: after);
  }

  Widget _buildSectionHtml(
    _LoadedSection section,
    bool isDark, {
    String? cleanedHtml,
  }) {
    final hideEnglishParagraphs = section.hasArabicToggle && _showArabic;
    final showArabicBlocks = !section.hasArabicToggle || _showArabic;

    return Html(
      data:
          mercyPassages(
            cleanedHtml ?? _cleanHtml(section.html, isDark, slug: section.slug),
          ).replaceAllMapped(
            RegExp(
              r'<br/>(?:<span style="font-size: 10px;">&#8203;</span>)?<br/>',
            ),
            (m) => '${m[0]}\u2063',
          ),
      style: {
        'span.mercy-flower': Style(
          color: isDark ? const Color(0xffdcba70) : const Color(0xff967024),
        ),

        'body': Style(
          fontFamily: 'Nunito',
          fontSize: FontSize(18),
          color: isDark ? AppColors.darkText : AppColors.lightText,
          lineHeight: LineHeight(1.8),
          margin: Margins.zero,
          padding: HtmlPaddings.zero,
          textAlign: TextAlign.left,
        ),
        'p': Style(
          color: isDark ? AppColors.darkText : AppColors.lightText,
          fontSize: FontSize(18),
          margin: Margins.only(bottom: 18),
          display: hideEnglishParagraphs ? Display.none : Display.block,
          direction: TextDirection.ltr,
          textAlign: TextAlign.left,
        ),
        '*[lang="ar"]': Style(
          fontFamily: 'alKitab',
          fontSize: FontSize(24),
          lineHeight: LineHeight(2.1),
          textAlign: TextAlign.right,
          direction: TextDirection.rtl,
          margin: Margins.only(bottom: 13),
          display: showArabicBlocks ? Display.block : Display.none,
        ),
        'div': Style(color: isDark ? AppColors.darkText : AppColors.lightText),
        'p.arabic-content': Style(
          fontFamily: 'alKitab',
          fontSize: FontSize(24),
          fontWeight: const FontWeight(500),
          lineHeight: LineHeight(2.1),
          direction: TextDirection.rtl,
          display: showArabicBlocks ? Display.block : Display.none,
          textAlign: TextAlign.right,
          margin: Margins.only(bottom: 13),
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
        'img': Style(width: Width(100, Unit.percent), display: Display.block),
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
              child: MercyScroll(
                section: 'dalail_section_page.${widget.slug}',
                arabic: _showArabic,
                scale: scale,
                padding: const EdgeInsets.fromLTRB(21, 8, 21, 40),
                child: MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(scale)),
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
                        _reading(sections[i], isDark, scale),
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

typedef _Phrase = (int, String, String);

class _Opening extends StatefulWidget {
  final DalailSession session;
  final List<_Phrase> lines;
  final int end;
  final bool arabic;
  const _Opening(this.session, this.lines, this.end, this.arabic, {super.key});
  @override
  State<_Opening> createState() => _OpeningState();
}

class _OpeningState extends State<_Opening> {
  final keys = <int, GlobalKey>{};
  int current = -1;
  int? revealed;
  List<int> get starts {
    switch (widget.lines.length) {
      case 17:
        return const [0, 5, 9, 12, 15];
      case 16:
        return const [0, 4, 8, 11, 14];
      case 4:
        return const [0, 3];
      default:
        return const [0];
    }
  }

  @override
  void initState() {
    super.initState();
    widget.session.addListener(update);
    update();
  }

  @override
  void didUpdateWidget(_Opening oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      oldWidget.session.removeListener(update);
      widget.session.addListener(update);
    }
    if (oldWidget.arabic != widget.arabic) {
      revealed = null;
    }
    update();
  }

  @override
  void dispose() {
    widget.session.removeListener(update);
    super.dispose();
  }

  void update() {
    final a = widget.session;
    final ms = a.elapsed;
    final next =
        a.ready && !a.loading && !a.done && a.solo == null && ms < widget.end
        ? starts.lastIndexWhere((i) => widget.lines[i].$1 <= ms)
        : -1;
    if (next != current) {
      setState(() {
        current = next;
      });
    }
    if (next < 0) {
      revealed = null;
      return;
    }
    if (revealed == next) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || current != next || revealed == next) {
        return;
      }
      final target = keys[next]?.currentContext;
      if (target == null) {
        return;
      }
      final scroll = Scrollable.maybeOf(target);
      if (scroll == null || scroll.position.isScrollingNotifier.value) {
        return;
      }
      revealed = next;
      Scrollable.ensureVisible(
        target,
        alignment: .25,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) {
    final ar = widget.arabic;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final groups = starts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int k = 0; k < groups.length; k++)
          AnimatedContainer(
            key: keys.putIfAbsent(k, () => GlobalKey()),
            duration: const Duration(milliseconds: 130),
            margin: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              color: k == current
                  ? const Color(0x45d9ad44)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (
                  int i = groups[k];
                  i <
                      (k + 1 < groups.length
                          ? groups[k + 1]
                          : widget.lines.length);
                  i++
                )
                  Semantics(
                    button: true,
                    selected: k == current,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        revealed = null;
                        widget.session.playFrom(widget.lines[i].$1, 'opening');
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 5,
                        ),
                        constraints: const BoxConstraints(minHeight: 44),
                        child: Text(
                          ar ? widget.lines[i].$2 : widget.lines[i].$3,
                          textDirection: ar
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          textAlign: TextAlign.start,
                          style: TextStyle(
                            fontSize: ar ? 24 : 18,
                            height: ar ? 2 : 1.75,
                            fontFamily: ar ? 'alKitab' : 'Nunito',
                            color: dark
                                ? AppColors.darkText
                                : AppColors.lightText,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

const _basmala = <String, (int, int)>{
  'monday-first': (1734050, 1738200),
  'monday-last': (650, 4600),
  'tuesday': (58100, 61300),
  'wednesday': (57800, 59600),
  'thursday': (57100, 58500),
  'friday': (527050, 529900),
  'saturday': (57700, 60100),
  'sunday': (112350, 115950),
};
const _shortOpening = <_Phrase>[
  (
    5600,
    'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
    'Bismi Llāhi r-Raḥmāni r-Raḥīm',
  ),
  (
    8150,
    'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
    'Al-ḥamdu liLlāhi Rabbi l-ʿālamīn',
  ),
  (
    11000,
    'حَسْبِيَ اللَّهُ وَنِعْمَ الْوَكِيلُ',
    'Ḥasbiya Llāhu wa niʿma l-wakīl',
  ),
  (
    13250,
    'وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ الْعَلِيِّ الْعَظِيمِ',
    'Wa lā ḥawla wa lā quwwata illā biLlāhi l-ʿAliyyi l-ʿAẓīm',
  ),
  (
    16650,
    'اللَّهُمَّ إِنِّي أَبْرَأُ مِنْ حَوْلِي وَقُوَّتِي إِلَى حَوْلِكَ وَقُوَّتِكَ',
    'Allāhumma innī abraʾu min ḥawlī wa quwwatī ilā ḥawlika wa quwwatik',
  ),
  (
    20900,
    'اللَّهُمَّ إِنِّي أَتَقَرَّبُ إِلَيْكَ بِالصَّلَاةِ عَلَى سَيِّدِنَا مُحَمَّدٍ',
    'Allāhumma innī ataqarrabu ilayka biṣ-ṣalāti ʿalā Sayyidinā Muḥammadin',
  ),
  (
    24800,
    'عَبْدِكَ وَنَبِيِّكَ وَرَسُولِكَ سَيِّدِ الْمُرْسَلِينَ',
    'ʿAbdika wa nabiyyika wa rasūlika Sayyidi l-mursalīn',
  ),
  (
    28350,
    'صَلَّى اللَّهُ تَعَالَى وَسَلَّمَ عَلَيْهِ وَعَلَيْهِمْ أَجْمَعِينَ',
    'Ṣallā Llāhu taʿālā wa sallama ʿalayhi wa ʿalayhim ajmaʿīn',
  ),
  (
    31950,
    'امْتِثَالًا لِأَمْرِكَ وَتَصْدِيقًا لَهُ وَمَحَبَّةً فِيهِ',
    'Imtithālan li-amrika wa taṣdīqan lahu wa maḥabbatan fīh',
  ),
  (
    36100,
    'وَشَوْقًا إِلَيْهِ وَتَعْظِيمًا لِقَدْرِهِ',
    'Wa shawqan ilayhi wa taʿẓīman liqadrih',
  ),
  (
    38750,
    'وَلِكَوْنِهِ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ أَهْلًا لِذَلِكَ',
    'Wa likawnihi ṣallā Llāhu ʿalayhi wa sallama ahlan lidhālik',
  ),
  (42050, 'فَتَقَبَّلْهَا مِنِّي بِفَضْلِكَ', 'Fataqabbalhā minnī bifaḍlik'),
  (
    44250,
    'وَاجْعَلْنِي مِنْ عِبَادِكَ الصَّالِحِينَ',
    'Wajʿalnī min ʿibādika ṣ-ṣāliḥīn',
  ),
  (
    46550,
    'وَوَفِّقْنِي لِقِرَاءَتِهَا عَلَى الدَّوَامِ بِجَاهِهِ عِنْدَكَ',
    'Wa waffiqnī liqirāʾatihā ʿalā d-dawāmi bijāhihi ʿindak',
  ),
  (
    50050,
    'وَصَلَّى اللَّهُ عَلَى سَيِّدِنَا مُحَمَّدٍ',
    'Wa ṣallā Llāhu ʿalā Sayyidinā Muḥammadin',
  ),
  (
    52300,
    'وَعَلَى آلِهِ وَصَحْبِهِ أَجْمَعِينَ',
    'Wa ʿalā ālihi wa ṣaḥbihi ajmaʿīn',
  ),
];
const _longOpening = <_Phrase>[
  (
    2100,
    'أَعُوذُ بِاللَّهِ مِنَ الشَّيْطَانِ الرَّجِيمِ',
    'Aʿūdhu biLlāhi mina sh-shayṭāni r-rajīm',
  ),
  (
    7250,
    'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
    'Bismi Llāhi r-Raḥmāni r-Raḥīm',
  ),
  (
    12300,
    'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
    'Al-ḥamdu liLlāhi Rabbi l-ʿālamīn',
  ),
  (
    17000,
    'حَسْبِيَ اللَّهُ وَنِعْمَ الْوَكِيلُ',
    'Ḥasbiya Llāhu wa niʿma l-wakīl',
  ),
  (
    21250,
    'وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ الْعَلِيِّ الْعَظِيمِ',
    'Wa lā ḥawla wa lā quwwata illā biLlāhi l-ʿAliyyi l-ʿAẓīm',
  ),
  (
    28650,
    'اللَّهُمَّ إِنِّي أَبْرَأُ مِنْ حَوْلِي وَقُوَّتِي إِلَى حَوْلِكَ وَقُوَّتِكَ',
    'Allāhumma innī abraʾu min ḥawlī wa quwwatī ilā ḥawlika wa quwwatik',
  ),
  (
    38600,
    'اللَّهُمَّ إِنِّي أَتَقَرَّبُ إِلَيْكَ بِالصَّلَاةِ عَلَى سَيِّدِنَا مُحَمَّدٍ',
    'Allāhumma innī ataqarrabu ilayka biṣ-ṣalāti ʿalā Sayyidinā Muḥammadin',
  ),
  (
    48300,
    'عَبْدِكَ وَنَبِيِّكَ وَرَسُولِكَ سَيِّدِ الْمُرْسَلِينَ',
    'ʿAbdika wa nabiyyika wa rasūlika Sayyidi l-mursalīn',
  ),
  (
    55150,
    'صَلَّى اللَّهُ تَعَالَى وَسَلَّمَ عَلَيْهِ وَعَلَيْهِمْ أَجْمَعِينَ',
    'Ṣallā Llāhu taʿālā wa sallama ʿalayhi wa ʿalayhim ajmaʿīn',
  ),
  (
    62700,
    'امْتِثَالًا لِأَمْرِكَ وَتَصْدِيقًا لَهُ وَمَحَبَّةً فِيهِ',
    'Imtithālan li-amrika wa taṣdīqan lahu wa maḥabbatan fīh',
  ),
  (
    70000,
    'وَشَوْقًا إِلَيْهِ وَتَعْظِيمًا لِقَدْرِهِ',
    'Wa shawqan ilayhi wa taʿẓīman liqadrih',
  ),
  (
    76200,
    'وَلِكَوْنِهِ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ أَهْلًا لِذَلِكَ',
    'Wa likawnihi ṣallā Llāhu ʿalayhi wa sallama ahlan lidhālik',
  ),
  (84600, 'فَتَقَبَّلْهَا مِنِّي بِفَضْلِكَ', 'Fataqabbalhā minnī bifaḍlik'),
  (
    88000,
    'وَاجْعَلْنِي مِنْ عِبَادِكَ الصَّالِحِينَ',
    'Wajʿalnī min ʿibādika ṣ-ṣāliḥīn',
  ),
  (
    94550,
    'وَوَفِّقْنِي لِقِرَاءَتِهَا عَلَى الدَّوَامِ بِجَاهِهِ عِنْدَكَ',
    'Wa waffiqnī liqirāʾatihā ʿalā d-dawāmi bijāhihi ʿindak',
  ),
  (
    102300,
    'وَصَلَّى اللَّهُ عَلَى سَيِّدِنَا مُحَمَّدٍ',
    'Wa ṣallā Llāhu ʿalā Sayyidinā Muḥammadin',
  ),
  (106600, 'وَآلِهِ وَصَحْبِهِ أَجْمَعِينَ', 'Wa ālihi wa ṣaḥbihi ajmaʿīn'),
];
const _beforeNames = <_Phrase>[
  (
    113200,
    'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
    'Bismi Llāhi r-Raḥmāni r-Raḥīm',
  ),
  (
    121450,
    'هُوَ اللَّهُ الَّذِي لَا إِلَٰهَ إِلَّا هُوَ جَلَّ جَلَالُهُ',
    'Huwa Llāhu lladhī lā ilāha illā Huwa jalla jalāluh',
  ),
];
const _afterNames = <_Phrase>[
  (556650, 'ذُو الْجَلَالِ وَالْإِكْرَامِ', 'Dhu l-Jalāli wa l-Ikrām'),
  (
    561300,
    'الَّذِي لَمْ يَلِدْ وَلَمْ يُولَدْ',
    'Alladhī lam yalid wa lam yūlad',
  ),
  (
    564550,
    'وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ',
    'Wa lam yakun lahu kufuwan aḥad',
  ),
  (
    568400,
    'لَيْسَ كَمِثْلِهِ شَيْءٌ وَهُوَ السَّمِيعُ الْبَصِيرُ',
    'Laysa kamithlihi shayʾun wa Huwa s-Samīʿu l-Baṣīr',
  ),
];
