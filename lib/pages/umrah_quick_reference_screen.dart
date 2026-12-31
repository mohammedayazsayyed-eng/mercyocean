import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Arabic font used in the PDF. Add Amiri to pubspec.yaml (see notes) and
/// keep this name. If the font is missing the app falls back to the system
/// Arabic font, so nothing breaks.
const String _arabicFont = 'Amiri';

/// Latin font. null = system font (San Francisco on iPhone, Roboto on
/// Android). Set to 'Inter' only if you also bundle Inter.
const String? _latinFont = null;

/// One piece of text with optional bold / italic (as in the PDF).
class _S {
  final String t;
  final bool b;
  final bool i;
  const _S(this.t, {this.b = false, this.i = false});
}

/// Brightness-aware color palette for Umrah Quick Reference (Day & Night modes)
class _UmrahColors {
  final bool isDark;
  const _UmrahColors(this.isDark);

  Color get background =>
      isDark ? const Color(0xFF121614) : const Color(0xFFFBF8F1);
  Color get cardBg =>
      isDark ? const Color(0xFF1B221F) : const Color(0xFFFFFFFF);
  Color get cardBorder =>
      isDark ? const Color(0xFF2D3833) : const Color(0xFFE6DCC4);
  Color get divider =>
      isDark ? const Color(0xFF28322D) : const Color(0xFFEDE5D3);

  Color get primaryGreen =>
      isDark ? const Color(0xFF7AC9A6) : const Color(0xFF1F4D3A);
  Color get endTileBg => const Color(0xFF1F4D3A);
  Color get arabicGreen =>
      isDark ? const Color(0xFFE6F2EC) : const Color(0xFF14352A);
  Color get goldAccent =>
      isDark ? const Color(0xFFE0C068) : const Color(0xFF9A7B2F);
  Color get softGold => const Color(0xFFE9D49A);

  Color get pillBg =>
      isDark ? const Color(0xFF2E2819) : const Color(0xFFF3E9CF);
  Color get pillText =>
      isDark ? const Color(0xFFE5C773) : const Color(0xFF7A5D17);

  Color get transliteration =>
      isDark ? const Color(0xFFCBB989) : const Color(0xFF6B5A2E);
  Color get textPrimary =>
      isDark ? const Color(0xFFECECE8) : const Color(0xFF2B2A26);
  Color get textSecondary =>
      isDark ? const Color(0xFFC8C7C0) : const Color(0xFF3A3934);
  Color get textMuted =>
      isDark ? const Color(0xFF9A9A92) : const Color(0xFF6D6A60);
  Color get footerText =>
      isDark ? const Color(0xFF8C897E) : const Color(0xFF9A8F78);

  Color get noteBg =>
      isDark ? const Color(0xFF2A2018) : const Color(0xFFFBEFE6);
  Color get noteBorder =>
      isDark ? const Color(0xFFD98245) : const Color(0xFFC46A2B);
  Color get noteText =>
      isDark ? const Color(0xFFF0D4BC) : const Color(0xFF5A3415);
}

enum _Madhhab { hanafi, shafii }

class UmrahQuickReferenceScreen extends StatefulWidget {
  const UmrahQuickReferenceScreen({super.key});

  @override
  State<UmrahQuickReferenceScreen> createState() =>
      _UmrahQuickReferenceScreenState();
}

class _UmrahQuickReferenceScreenState extends State<UmrahQuickReferenceScreen> {
  static const String _prefKey = 'umrah_quick_reference_madhhab';
  static const int _totalPages = 15;

  final PageController _pageController = PageController();
  int _currentPage = 0;

  bool _loaded = false;

  /// null = the reader has not chosen a school yet (the chooser is shown).
  _Madhhab? _madhhab;

  bool get _shafi => _madhhab == _Madhhab.shafii;

  _UmrahColors get _c =>
      _UmrahColors(Theme.of(context).brightness == Brightness.dark);

  @override
  void initState() {
    super.initState();
    _loadChoice();
  }

  Future<void> _loadChoice() async {
    _Madhhab? saved;
    try {
      final prefs = await SharedPreferences.getInstance();
      final v = prefs.getString(_prefKey);
      if (v == 'hanafi') saved = _Madhhab.hanafi;
      if (v == 'shafii') saved = _Madhhab.shafii;
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _madhhab = saved;
      _loaded = true;
    });
  }

  Future<void> _choose(_Madhhab m) async {
    setState(() => _madhhab = m);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefKey,
        m == _Madhhab.shafii ? 'shafii' : 'hanafi',
      );
    } catch (_) {}
  }

  void _goToPage(int pageNumber1Based) {
    final index = (pageNumber1Based - 1).clamp(0, _totalPages - 1);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  PreferredSizeWidget _appBar({bool showContents = false}) {
    return AppBar(
      backgroundColor: _c.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: _c.primaryGreen,
      title: Text(
        'Umrah Quick Reference',
        style: TextStyle(
          color: _c.primaryGreen,
          fontWeight: FontWeight.w700,
          fontSize: 17,
        ),
      ),
      actions: [
        if (showContents)
          TextButton.icon(
            onPressed: () => _goToPage(1),
            icon: Icon(Icons.list_alt_rounded, size: 18, color: _c.goldAccent),
            label: Text(
              'Contents',
              style: TextStyle(
                color: _c.goldAccent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        backgroundColor: _c.background,
        appBar: _appBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_madhhab == null) return _buildChooser();

    return Scaffold(
      backgroundColor: _c.background,
      appBar: _appBar(showContents: _currentPage != 0),
      body: Column(
        children: [
          _buildSchoolSwitch(),
          Expanded(
            child: PageView(
              controller: _pageController,
              onPageChanged: (i) => setState(() => _currentPage = i),
              children: [
                _buildPage1Cover(),
                _buildPage2Sources(),
                _buildPage3Ihram1(),
                _buildPage4Ihram2(),
                _buildPage5Ihram3(),
                _buildPage6Ihram4(),
                _buildPage7Tawaf5(),
                _buildPage8Tawaf6(),
                _buildPage9Tawaf7(),
                _buildPage10Tawaf8(),
                _buildPage11Tawaf9(),
                _buildPage12Sai10(),
                _buildPage13Sai11(),
                _buildPage14Sai12(),
                _buildPage15Farewell13(),
              ],
            ),
          ),
          _buildBottomBar(),
        ],
      ),
    );
  }

  // ===========================================================================
  // SCHOOL CHOOSER (first open) + SWITCH (always visible at the top)
  // ===========================================================================

  Widget _schoolCard(_Madhhab m, String title, String subtitle) {
    return InkWell(
      onTap: () => _choose(m),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        decoration: BoxDecoration(
          color: _c.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _c.cardBorder),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: _c.primaryGreen,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: _c.textMuted,
                      fontSize: 13.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: _c.goldAccent),
          ],
        ),
      ),
    );
  }

  Widget _buildChooser() {
    return Scaffold(
      backgroundColor: _c.background,
      appBar: _appBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 24, 18, 28),
          child: DefaultTextStyle.merge(
            style: const TextStyle(fontFamily: _latinFont),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'لَبَّيْكَ اللَّهُمَّ لَبَّيْكَ',
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: _arabicFont,
                    color: _c.primaryGreen,
                    fontSize: 32,
                    height: 1.6,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Umrah\nQuick Reference',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _c.primaryGreen,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Which school do you follow?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _c.textSecondary,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 18),
                _schoolCard(
                  _Madhhab.hanafi,
                  'Hanafi',
                  'Hanafi school · after Mulla \'Ali al-Qari\'s al-Maslak al-Mutaqassit',
                ),
                _schoolCard(
                  _Madhhab.shafii,
                  'Shafi\'i',
                  'Shafi\'i school · after Imam al-Nawawi\'s al-Idah',
                ),
                const SizedBox(height: 6),
                Text(
                  'You can change this at any time from the top of the next screen.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _c.textMuted,
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _switchButton(_Madhhab m, String label) {
    final selected = _madhhab == m;
    return Expanded(
      child: InkWell(
        onTap: selected ? null : () => _choose(m),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? _c.primaryGreen : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: _latinFont,
              color: selected
                  ? (_c.isDark ? const Color(0xFF121614) : Colors.white)
                  : _c.primaryGreen,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSchoolSwitch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 2, 18, 8),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: _c.cardBg,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: _c.cardBorder),
        ),
        child: Row(
          children: [
            _switchButton(_Madhhab.hanafi, 'Hanafi'),
            _switchButton(_Madhhab.shafii, 'Shafi\'i'),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: _c.background,
        border: Border(top: BorderSide(color: _c.divider)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: _currentPage > 0
                  ? () => _goToPage(_currentPage)
                  : null,
              icon: const Icon(Icons.chevron_left_rounded),
              color: _c.primaryGreen,
              disabledColor: _c.cardBorder,
            ),
            Text(
              '${_currentPage + 1} / $_totalPages',
              style: TextStyle(
                color: _c.footerText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
            IconButton(
              onPressed: _currentPage < _totalPages - 1
                  ? () => _goToPage(_currentPage + 2)
                  : null,
              icon: const Icon(Icons.chevron_right_rounded),
              color: _c.primaryGreen,
              disabledColor: _c.cardBorder,
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // REUSABLE PDF-MATCHING UI COMPONENTS
  // ===========================================================================

  /// Builds spans from segments. Bold / italic follow the PDF. The sign
  /// ﷺ is always drawn with the Arabic font so it never shows as a tiny box.
  List<InlineSpan> _spans(List<_S> segs, TextStyle base, {Color? boldColor}) {
    final out = <InlineSpan>[];
    for (final s in segs) {
      final style = base.copyWith(
        fontWeight: s.b ? FontWeight.w700 : base.fontWeight,
        fontStyle: s.i ? FontStyle.italic : base.fontStyle,
        color: (s.b && boldColor != null) ? boldColor : base.color,
      );
      final parts = s.t.split('ﷺ');
      for (var k = 0; k < parts.length; k++) {
        if (parts[k].isNotEmpty) {
          out.add(TextSpan(text: parts[k], style: style));
        }
        if (k < parts.length - 1) {
          out.add(
            TextSpan(
              text: 'ﷺ',
              style: style.copyWith(
                fontFamily: _arabicFont,
                fontStyle: FontStyle.normal,
                fontSize: (base.fontSize ?? 14) * 1.2,
              ),
            ),
          );
        }
      }
    }
    return out;
  }

  Widget _rich(
    List<_S> segs,
    TextStyle base, {
    Color? boldColor,
    TextAlign? align,
  }) {
    return Text.rich(
      TextSpan(children: _spans(segs, base, boldColor: boldColor)),
      textAlign: align,
    );
  }

  Widget _plain(String text, TextStyle style, {TextAlign? align}) {
    return _rich([_S(text)], style, align: align);
  }

  Widget _pageShell({required List<Widget> children}) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontFamily: _latinFont),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }

  /// Small gold eyebrow + green title + (optional) dark-green banner, as in the PDF.
  Widget _sectionHeader(String eyebrow, String title, {List<_S>? banner}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow,
            style: TextStyle(
              color: _c.goldAccent,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              color: _c.primaryGreen,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          if (banner != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: _c.endTileBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: _rich(
                banner,
                const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.45,
                ),
                boldColor: _c.softGold,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _card({required List<Widget> children, EdgeInsets? padding}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _c.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _c.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _pill(String label) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: _c.pillBg,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: _c.pillText,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  /// Arabic in the PDF is regular weight (Amiri). `big` = the shorter du'as
  /// that the PDF sets in the larger size.
  Widget _arabic(String text, {bool big = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        text,
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.right,
        style: TextStyle(
          fontFamily: _arabicFont,
          color: _c.arabicGreen,
          fontSize: big ? 28 : 24,
          height: 1.8,
          fontWeight: FontWeight.w400,
        ),
      ),
    );
  }

  Widget _translit(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: _plain(
        text,
        TextStyle(
          color: _c.transliteration,
          fontSize: 14,
          fontStyle: FontStyle.italic,
          height: 1.45,
        ),
      ),
    );
  }

  Widget _translation(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: _plain(
        text,
        TextStyle(color: _c.textSecondary, fontSize: 14, height: 1.45),
      ),
    );
  }

  Widget _duaCard({
    String? pill,
    required String arabic,
    String? transliteration,
    String? translation,
    String? footnote,
    bool big = false,
  }) {
    return _card(
      children: [
        if (pill != null) _pill(pill),
        _arabic(arabic, big: big),
        if (transliteration != null) _translit(transliteration),
        if (translation != null) _translation(translation),
        if (footnote != null) ...[
          const SizedBox(height: 8),
          _plain(
            footnote,
            TextStyle(color: _c.textMuted, fontSize: 12.5, height: 1.4),
          ),
        ],
      ],
    );
  }

  Widget _checkItem(List<_S> segs, {bool showDivider = true}) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1, right: 10),
                child: Text(
                  '✓',
                  style: TextStyle(
                    color: _c.primaryGreen,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Expanded(
                child: _rich(
                  segs,
                  TextStyle(
                    color: _c.textPrimary,
                    fontSize: 14.5,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showDivider) Divider(height: 1, color: _c.divider),
      ],
    );
  }

  /// Peach box with orange left edge ("Already in Makkah?", "Hanafi note:").
  Widget _noteBox(List<_S> segs) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _c.noteBg,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: _c.noteBorder, width: 4)),
      ),
      child: _rich(
        segs,
        TextStyle(color: _c.noteText, fontSize: 13.5, height: 1.45),
      ),
    );
  }

  /// Plain grey line under a card (page 5 and page 11 in the PDF).
  Widget _footNote(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
      child: _plain(
        text,
        TextStyle(color: _c.textMuted, fontSize: 12.5, height: 1.45),
      ),
    );
  }

  // ===========================================================================
  // PAGES 1–15 (EXACT WORD-FOR-WORD CONTENT)
  // ===========================================================================

  Widget _buildPage1Cover() {
    final toc = <(String, int)>[
      ('1 · Ihram: preparing', 3),
      ('2 · Ihram: niyyah', 4),
      ('3 · Talbiyah', 5),
      ('4 · In ihram & entering the Haram', 6),
      ('5 · Before tawaf', 7),
      ('6 · Starting at the Black Stone', 8),
      ('7 · During each round', 9),
      ('8 · Rukn Yamani → Black Stone', 10),
      ('9 · After tawaf: Maqam & Zamzam', 11),
      ('10 · Sa\'i: going up Safa', 12),
      ('11 · On Safa & Marwah', 13),
      ('12 · Green lights & finishing', 14),
      ('13 · Farewell tawaf', 15),
    ];

    return _pageShell(
      children: [
        const SizedBox(height: 6),
        Text(
          'لَبَّيْكَ اللَّهُمَّ لَبَّيْكَ',
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: _arabicFont,
            color: _c.primaryGreen,
            fontSize: 32,
            height: 1.6,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Umrah\nQuick Reference',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _c.primaryGreen,
            fontSize: 30,
            fontWeight: FontWeight.w800,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 10),
        _rich(
          [
            const _S('Ihram, Tawaf & Sa\'i: what to do and what to say.\n'),
            _S(
              _shafi
                  ? 'Shafi\'i school · after Imam al-Nawawi\'s '
                  : 'Hanafi school · after Mulla \'Ali al-Qari\'s ',
            ),
            _S(_shafi ? 'al-Idah' : 'al-Maslak al-Mutaqassit', i: true),
          ],
          TextStyle(color: _c.textMuted, fontSize: 13.5, height: 1.45),
          align: TextAlign.center,
        ),
        const SizedBox(height: 18),
        ...toc.map(
          (item) => InkWell(
            onTap: () => _goToPage(item.$2),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              margin: const EdgeInsets.only(bottom: 7),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: _c.cardBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _c.cardBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      item.$1,
                      style: TextStyle(
                        color: _c.primaryGreen,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${item.$2}',
                    style: TextStyle(
                      color: _c.goldAccent,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'In every part, you may also recite whatever you wish: salawat, tahleel, istighfar, tasbih, Quran, or du\'a in your own language. Sincere dhikr and du\'a are what count most.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _c.textMuted,
            fontSize: 13,
            fontStyle: FontStyle.italic,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  Widget _buildPage2Sources() {
    final sources = _shafi
        ? <(String, String)>[
            ('al-Idah fi Manasik al-Hajj wa al-\'Umrah', 'Imam al-Nawawi'),
            ('al-Adhkar', 'Imam al-Nawawi'),
            ('Sahih al-Bukhari', 'Imam al-Bukhari'),
            ('Sahih Muslim', 'Imam Muslim'),
            ('Sunan Abi Dawud', 'Imam Abu Dawud'),
            ('Sunan Ibn Majah', 'Imam Ibn Majah'),
          ]
        : <(String, String)>[
            (
              'al-Maslak al-Mutaqassit fi al-Mansak al-Mutawassit',
              'Mulla \'Ali al-Qari',
            ),
            ('Lubab al-Manasik', 'Rahmatullah al-Sindi'),
            ('Radd al-Muhtar \'ala al-Durr al-Mukhtar', 'Ibn \'Abidin'),
            ('Maraqi al-Falah', 'Hasan al-Shurunbulali'),
            ('al-Hidayah', 'Burhan al-Din al-Marghinani'),
            ('Sahih Muslim', 'Imam Muslim'),
            ('Sunan Abi Dawud', 'Imam Abu Dawud'),
            ('Sunan Ibn Majah', 'Imam Ibn Majah'),
          ];

    return _pageShell(
      children: [
        _sectionHeader('SOURCES', 'References'),
        _card(
          children: [
            for (var i = 0; i < sources.length; i++) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1, right: 10),
                      child: Text(
                        '✓',
                        style: TextStyle(
                          color: _c.primaryGreen,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sources[i].$1,
                            style: TextStyle(
                              color: _c.textPrimary,
                              fontSize: 14.5,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            sources[i].$2,
                            style: TextStyle(
                              color: _c.textMuted,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (i < sources.length - 1) Divider(height: 1, color: _c.divider),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildPage3Ihram1() {
    return _pageShell(
      children: [
        _sectionHeader(
          'IHRAM · 1',
          'Preparing for ihram',
          banner: [
            const _S('Before the miqat.', b: true),
            const _S(
              ' Flying in? Get ready before boarding and make the niyyah when the crew announce the miqat.',
            ),
          ],
        ),
        _card(
          children: [
            _checkItem([
              const _S('Grooming:', b: true),
              const _S(' trim nails, moustache and underarm/pubic hair.'),
            ]),
            _checkItem([
              const _S('Ghusl', b: true),
              const _S(
                ' with the intention of ihram (sunnah). If you can\'t, wudu.',
              ),
            ]),
            _checkItem([
              const _S('Perfume the body', b: true),
              const _S(
                ', not the ihram cloths. Scent that stays on from before is fine.',
              ),
            ]),
            _shafi
                ? _checkItem([
                    const _S('Men:', b: true),
                    const _S(
                      ' remove stitched clothing. Wear the izar (lower cloth) and rida\' (upper cloth), white and clean, with sandals that leave the ankle bones and the top of the foot uncovered.',
                    ),
                  ])
                : _checkItem([
                    const _S('Men:', b: true),
                    const _S(
                      ' remove stitched clothing. Wear the izar (lower cloth) and rida\' (upper cloth), white and clean, with sandals that leave the raised bone on top of the foot uncovered.',
                    ),
                  ]),
            _shafi
                ? _checkItem([
                    const _S('Women:', b: true),
                    const _S(
                      ' normal modest clothing. No niqab and no gloves while in ihram.',
                    ),
                  ])
                : _checkItem([
                    const _S('Women:', b: true),
                    const _S(
                      ' normal modest clothing with the head covered. Nothing may touch the face. Gloves and socks are allowed in our school.',
                    ),
                  ]),
            _checkItem([
              const _S('2 rak\'ahs sunnat al-ihram', b: true),
              const _S(' (not at a disliked time). '),
              const _S('1st:', b: true),
              const _S(' al-Kafirun. '),
              const _S('2nd:', b: true),
              const _S(' al-Ikhlas.'),
            ], showDivider: false),
          ],
        ),
        _shafi
            ? _noteBox([
                const _S('Already in Makkah?', b: true),
                const _S(
                  ' For another umrah you must go out to the Hill (outside the Haram boundary). The best place in our school is Ji\'ranah, then Tan\'im (Masjid \'A\'ishah).',
                ),
              ])
            : _noteBox([
                const _S('Already in Makkah?', b: true),
                const _S(
                  ' For another umrah you must go out to the Hill (outside the Haram boundary). The best place in our school is Tan\'im (Masjid \'A\'ishah).',
                ),
              ]),
      ],
    );
  }

  Widget _buildPage4Ihram2() {
    return _pageShell(
      children: [
        _sectionHeader(
          'IHRAM · 2',
          'Niyyah of umrah',
          banner: _shafi
              ? [
                  const _S('At the miqat', b: true),
                  const _S(
                    ', best done as you set off. The intention in your heart is what counts. Saying it aloud is sunnah.',
                  ),
                ]
              : [
                  const _S('At the miqat', b: true),
                  const _S(
                    ', after the 2 rak\'ahs. In our school, ihram begins only when the ',
                  ),
                  const _S('niyyah is joined with the talbiyah', b: true),
                  const _S('.'),
                ],
        ),
        if (_shafi) ...[
          _duaCard(
            pill: 'Niyyah',
            big: true,
            arabic: 'نَوَيْتُ الْعُمْرَةَ وَأَحْرَمْتُ بِهَا لِلَّهِ تَعَالَى',
            transliteration:
                'Nawaytu-l-\'umrata wa aḥramtu bihā lillāhi ta\'ālā.',
            translation:
                'I intend umrah and enter into ihram for it, for the sake of Allah Most High.',
          ),
          _duaCard(
            pill: 'Then immediately',
            big: true,
            arabic: 'لَبَّيْكَ اللَّهُمَّ عُمْرَةً',
            transliteration: 'Labbayka-llāhumma \'umrah.',
            translation: 'Here I am, O Allah, for umrah.',
          ),
          _duaCard(
            pill: 'Optional condition, if you fear illness or being stopped',
            arabic:
                'اللَّهُمَّ فَإِنْ حَبَسَنِي حَابِسٌ فَمَحِلِّي حَيْثُ حَبَسْتَنِي',
            transliteration:
                'Allāhumma fa in ḥabasanī ḥābisun fa maḥillī ḥaythu ḥabastanī.',
            translation:
                'O Allah, if anything prevents me, my place of release is wherever You stop me.',
            footnote: 'From the Prophet ﷺ to Duba\'ah (Bukhari & Muslim).',
          ),
        ] else ...[
          _duaCard(
            pill: 'Niyyah',
            big: true,
            arabic:
                'اللَّهُمَّ إِنِّي أُرِيدُ الْعُمْرَةَ فَيَسِّرْهَا لِي وَتَقَبَّلْهَا مِنِّي',
            transliteration:
                'Allāhumma innī urīdu-l-\'umrata fa yassirhā lī wa taqabbalhā minnī.',
            translation:
                'O Allah, I intend umrah, so make it easy for me and accept it from me.',
          ),
          _card(
            children: [
              _pill('Then immediately say the talbiyah (section 3)'),
              _arabic(big: true, 'لَبَّيْكَ اللَّهُمَّ لَبَّيْكَ ...'),
              const SizedBox(height: 8),
              Text(
                'You are now in ihram. Saying the talbiyah at least once is a condition of ihram in our school. Repeating it is sunnah.',
                style: TextStyle(
                  color: _c.textSecondary,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
            ],
          ),
          _card(
            children: [
              _pill('Good to know'),
              Text(
                'Make the niyyah before crossing the miqat. Crossing it without ihram means you must go back to it, or a dam (sacrifice) becomes due.',
                style: TextStyle(
                  color: _c.textSecondary,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildPage5Ihram3() {
    return _pageShell(
      children: [
        _sectionHeader(
          'IHRAM · 3',
          'Talbiyah',
          banner: [
            const _S('From the niyyah until you start tawaf.', b: true),
            const _S(
              ' Say it often, especially when climbing, descending, or meeting people. Men aloud, women softly.',
            ),
          ],
        ),
        _duaCard(
          pill: 'Repeat it, ideally 3 times each time',
          big: true,
          arabic:
              'لَبَّيْكَ اللَّهُمَّ لَبَّيْكَ، لَبَّيْكَ لَا شَرِيكَ لَكَ لَبَّيْكَ، إِنَّ الْحَمْدَ وَالنِّعْمَةَ لَكَ وَالْمُلْكَ، لَا شَرِيكَ لَكَ',
          transliteration:
              'Labbayka-llāhumma labbayk, labbayka lā sharīka laka labbayk, inna-l-ḥamda wa-n-ni\'mata laka wa-l-mulk, lā sharīka lak.',
          translation:
              'Here I am, O Allah, here I am. Here I am, You have no partner, here I am. All praise and blessings are Yours, and the dominion. You have no partner.',
        ),
        _duaCard(
          pill: 'After the talbiyah: salawat, then',
          arabic:
              'اللَّهُمَّ إِنِّي أَسْأَلُكَ رِضَاكَ وَالْجَنَّةَ، وَأَعُوذُ بِكَ مِنْ سَخَطِكَ وَالنَّارِ',
          transliteration:
              'Allāhumma innī as\'aluka riḍāka wa-l-jannah, wa a\'ūdhu bika min sakhaṭika wa-n-nār.',
          translation:
              'O Allah, I ask You for Your pleasure and Paradise, and I seek refuge in You from Your anger and the Fire.',
        ),
        _footNote(
          _shafi
              ? 'For umrah, stop the talbiyah once you begin tawaf.'
              : 'For umrah, stop the talbiyah when you begin istilam of the Black Stone at the start of tawaf.',
        ),
      ],
    );
  }

  Widget _buildPage6Ihram4() {
    return _pageShell(
      children: [
        _sectionHeader('IHRAM · 4', 'In ihram & entering the Haram'),
        _card(
          children: [
            _pill('Not allowed while in ihram'),
            Text(
              _shafi
                  ? 'Perfume · cutting hair or nails · stitched clothing and covering the head (men) · covering the face and wearing gloves (women) · hunting · marriage contracts · intimacy. Avoid arguing and bad speech.'
                  : 'Perfume · cutting hair or nails · stitched clothing and covering the head and face (men) · anything touching the face (women) · hunting · marriage contracts · intimacy. Avoid arguing and bad speech.',
              style: TextStyle(
                color: _c.textPrimary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
        ),
        _duaCard(
          pill: 'Entering Masjid al-Haram: right foot first',
          arabic:
              'بِسْمِ اللَّهِ، وَالصَّلَاةُ وَالسَّلَامُ عَلَى رَسُولِ اللَّهِ، اللَّهُمَّ افْتَحْ لِي أَبْوَابَ رَحْمَتِكَ',
          transliteration:
              'Bismillāh, wa-ṣ-ṣalātu wa-s-salāmu \'alā rasūlillāh. Allāhumma-ftaḥ lī abwāba raḥmatik.',
          translation:
              'In the name of Allah, and peace and blessings on the Messenger of Allah. O Allah, open for me the doors of Your mercy.',
        ),
        _duaCard(
          pill:
              'On first seeing the Kaaba: raise your hands, then make any du\'a',
          arabic:
              'اللَّهُمَّ زِدْ هَذَا الْبَيْتَ تَشْرِيفًا وَتَعْظِيمًا وَتَكْرِيمًا وَمَهَابَةً، وَزِدْ مَنْ شَرَّفَهُ وَكَرَّمَهُ مِمَّنْ حَجَّهُ أَوِ اعْتَمَرَهُ تَشْرِيفًا وَتَكْرِيمًا وَتَعْظِيمًا وَبِرًّا',
          transliteration:
              'Allāhumma zid hādha-l-bayta tashrīfan wa ta\'ẓīman wa takrīman wa mahābah, wa zid man sharrafahū wa karramahū mimman ḥajjahū awi-\'tamarahū tashrīfan wa takrīman wa ta\'ẓīman wa birrā.',
          translation:
              'O Allah, increase this House in honour, greatness, nobility and awe, and increase those who honour it, among those who come for hajj or umrah, in honour, nobility, greatness and righteousness.',
        ),
      ],
    );
  }

  Widget _buildPage7Tawaf5() {
    return _pageShell(
      children: [
        _sectionHeader('TAWAF · 5', 'Before you start'),
        _card(
          children: [
            _shafi
                ? _checkItem([
                    const _S('Wudu:', b: true),
                    const _S(
                      ' required for tawaf. If it breaks, renew it and continue from where you stopped.',
                    ),
                  ])
                : _checkItem([
                    const _S('Niyyah of tawaf', b: true),
                    const _S(' is a condition. '),
                    const _S('Wudu', b: true),
                    const _S(
                      ' is wajib. If it breaks, renew it and continue from where you stopped.',
                    ),
                  ]),
            _checkItem([
              const _S('\'Awrah covered', b: true),
              const _S(', and clothes and body free of najasah.'),
            ]),
            _checkItem([
              const _S('Idtiba\' (men, tawaf followed by sa\'i):', b: true),
              const _S(
                ' ihram cloth under the right armpit, over the left shoulder. Cover both shoulders again for the 2 rak\'ahs.',
              ),
            ]),
            _checkItem([
              const _S('Kaaba on your left', b: true),
              const _S(
                ' the whole time. Don\'t face it or turn your back to it while walking.',
              ),
            ]),
            _shafi
                ? _checkItem([
                    const _S('Stay outside the Hijr Isma\'il', b: true),
                    const _S(
                      ' (the low semicircular wall). A round through it doesn\'t count.',
                    ),
                  ])
                : _checkItem([
                    const _S('Stay outside the Hatim', b: true),
                    const _S(
                      ' (the low semicircular wall). A round through it is deficient, so redo that round.',
                    ),
                  ]),
            _shafi
                ? _checkItem([
                    const _S('Start and end at the Black Stone line.', b: true),
                    const _S(
                      ' Look for the green light on the mosque wall facing the Stone\'s corner.',
                    ),
                  ])
                : _checkItem([
                    const _S('Start a little before the Black Stone', b: true),
                    const _S(
                      ' (on the Yemeni Corner side), so your whole body passes it. The green light on the mosque wall marks the line.',
                    ),
                  ]),
            _checkItem([
              const _S('7 rounds.', b: true),
              const _S(
                ' If you\'re unsure of the count, go with the lower number.',
              ),
            ]),
            _checkItem([
              const _S('Raml (men):', b: true),
              const _S(
                ' brisk, short steps in rounds 1–3, if you can do it without pushing anyone.',
              ),
            ], showDivider: false),
          ],
        ),
        _shafi
            ? _noteBox([
                const _S('Shafi\'i note:', b: true),
                const _S(
                  ' skin contact with a non-mahram breaks wudu in our school. Many Shafi\'i scholars allow following another school on this point in the crowd. Ask your scholar if you\'re unsure.',
                ),
              ])
            : _noteBox([
                const _S('Hanafi note:', b: true),
                const _S(
                  ' wudu is wajib for tawaf but not a condition of it. A tawaf done without wudu needs expiation, so redo it if you can. Touching the opposite sex doesn\'t break wudu in our school, though avoid it out of respect.',
                ),
              ]),
      ],
    );
  }

  Widget _buildPage8Tawaf6() {
    return _pageShell(
      children: [
        _sectionHeader(
          'TAWAF · 6',
          'Starting at the Black Stone',
          banner: _shafi
              ? const [
                  _S('Where:', b: true),
                  _S(' stand just before the Black Stone corner, facing it.'),
                ]
              : null,
        ),
        _duaCard(
          pill: 'Intention',
          arabic:
              'اللَّهُمَّ إِنِّي أُرِيدُ طَوَافَ بَيْتِكَ الْحَرَامِ فَيَسِّرْهُ لِي وَتَقَبَّلْهُ مِنِّي',
          transliteration:
              'Allāhumma innī urīdu ṭawāfa baytika-l-ḥarām, fa yassirhu lī wa taqabbalhu minnī.',
          translation:
              'O Allah, I intend tawaf of Your Sacred House. Make it easy for me and accept it from me.',
        ),
        _shafi
            ? _duaCard(
                pill:
                    'Point to the Stone with your right hand, then kiss your hand',
                big: true,
                arabic: 'بِسْمِ اللَّهِ وَاللَّهُ أَكْبَرُ',
                transliteration: 'Bismillāhi wallāhu akbar.',
                translation: 'In the name of Allah, and Allah is the Greatest.',
              )
            : _duaCard(
                pill:
                    'Raise both hands to your ears as at takbir, then lower them and say',
                arabic:
                    'بِسْمِ اللَّهِ، اللَّهُ أَكْبَرُ، لَا إِلَهَ إِلَّا اللَّهُ، وَلِلَّهِ الْحَمْدُ',
                transliteration:
                    'Bismillāh, Allāhu akbar, lā ilāha illallāh, wa lillāhi-l-ḥamd.',
                translation:
                    'In the name of Allah. Allah is the Greatest. There is no god but Allah, and to Allah belongs all praise.',
                footnote:
                    'Then kiss the Stone if you can. If not, hold your palms toward it and kiss your hands.',
              ),
        _duaCard(
          pill: 'Then add',
          arabic:
              'اللَّهُمَّ إِيمَانًا بِكَ، وَتَصْدِيقًا بِكِتَابِكَ، وَوَفَاءً بِعَهْدِكَ، وَاتِّبَاعًا لِسُنَّةِ نَبِيِّكَ مُحَمَّدٍ ﷺ',
          transliteration:
              'Allāhumma īmānan bika, wa taṣdīqan bi kitābika, wa wafā\'an bi \'ahdika, wattibā\'an li sunnati nabiyyika Muḥammad ﷺ.',
          translation:
              'O Allah, out of faith in You, belief in Your Book, keeping Your covenant, and following the Sunnah of Your Prophet Muhammad ﷺ.',
        ),
      ],
    );
  }

  Widget _buildPage9Tawaf7() {
    return _pageShell(
      children: [
        _sectionHeader(
          'TAWAF · 7',
          'During each round',
          banner: _shafi
              ? [
                  const _S('Every time you pass the Black Stone:', b: true),
                  const _S(' point, kiss your hand, and say '),
                  const _S('Bismillāhi wallāhu akbar', i: true),
                  const _S('.'),
                ]
              : [
                  const _S('Every time you pass the Black Stone:', b: true),
                  const _S(' face it, hold your palms toward it, say '),
                  const _S('Bismillāhi Allāhu akbar', i: true),
                  const _S(', and kiss your hands.'),
                ],
        ),
        _duaCard(
          pill: 'Dhikr, repeat as you walk',
          arabic:
              'سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَلَا إِلَهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
          transliteration:
              'Subḥānallāh, walḥamdulillāh, wa lā ilāha illallāh, wallāhu akbar, wa lā ḥawla wa lā quwwata illā billāh.',
          translation:
              'Glory be to Allah, praise be to Allah, there is no god but Allah, Allah is the Greatest, and there is no power or strength except through Allah.',
        ),
        _card(
          children: [
            _pill('The du\'a of Ibrahim, who built this House'),
            _arabic(
              'رَبَّنَا تَقَبَّلْ مِنَّا إِنَّكَ أَنْتَ السَّمِيعُ الْعَلِيمُ',
            ),
            _translit('Rabbanā taqabbal minnā innaka anta-s-samī\'u-l-\'alīm.'),
            _translation(
              'Our Lord, accept from us. You are the All-Hearing, the All-Knowing. (2:127)',
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Divider(height: 1, color: _c.divider),
            ),
            _arabic(
              'رَبَّنَا ظَلَمْنَا أَنْفُسَنَا وَإِنْ لَمْ تَغْفِرْ لَنَا وَتَرْحَمْنَا لَنَكُونَنَّ مِنَ الْخَاسِرِينَ',
            ),
            _translit(
              'Rabbanā ẓalamnā anfusanā wa in lam taghfir lanā wa tarḥamnā la nakūnanna mina-l-khāsirīn.',
            ),
            _translation(
              'Our Lord, we have wronged ourselves. If You do not forgive us and have mercy on us, we will surely be among the losers. (7:23)',
            ),
          ],
        ),
        _noteBox([
          const _S('You are free to recite more.', b: true),
          const _S(
            ' The words above are suggestions. During tawaf you may also read salawat, tahleel (Lā ilāha illallāh), istighfar, tasbih, Quran, or make du\'a in any language and in your own words.',
          ),
        ]),
      ],
    );
  }

  Widget _buildPage10Tawaf8() {
    return _pageShell(
      children: [
        _sectionHeader(
          'TAWAF · 8',
          'Rukn Yamani → Black Stone',
          banner: _shafi
              ? [
                  const _S('At the Yemeni Corner', b: true),
                  const _S(
                    ' (the corner before the Black Stone): touch it with your right hand if it\'s easy. Don\'t push. Then, walking toward the Black Stone, say:',
                  ),
                ]
              : [
                  const _S('At the Yemeni Corner', b: true),
                  const _S(
                    ' (the corner before the Black Stone): touch it with your right hand (or both hands) if it\'s easy. Don\'t kiss it, and don\'t point if you can\'t reach it. Then, walking toward the Black Stone, say:',
                  ),
                ],
        ),
        _duaCard(
          pill: 'Every round, on this stretch',
          big: true,
          arabic:
              'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
          transliteration:
              'Rabbanā ātinā fi-d-dunyā ḥasanatan wa fi-l-ākhirati ḥasanatan wa qinā \'adhāba-n-nār.',
          translation:
              'Our Lord, give us good in this world and good in the Hereafter, and protect us from the punishment of the Fire. (2:201)',
          footnote: 'From the Prophet ﷺ (Abu Dawud).',
        ),
        _duaCard(
          pill: 'Salawat, any time',
          arabic:
              'اللَّهُمَّ صَلِّ عَلَى سَيِّدِنَا مُحَمَّدٍ وَعَلَى آلِ سَيِّدِنَا مُحَمَّدٍ',
          transliteration:
              'Allāhumma ṣalli \'alā sayyidinā Muḥammad wa \'alā āli sayyidinā Muḥammad.',
        ),
      ],
    );
  }

  Widget _buildPage11Tawaf9() {
    return _pageShell(
      children: [
        _sectionHeader(
          'TAWAF · 9',
          'After the 7th round',
          banner: [
            const _S('Cover your right shoulder.', b: true),
            const _S(' Head toward Maqam Ibrahim.'),
          ],
        ),
        _duaCard(
          pill: 'Walking to the Maqam',
          arabic: 'وَاتَّخِذُوا مِنْ مَقَامِ إِبْرَاهِيمَ مُصَلًّى',
          transliteration: 'Wattakhidhū min maqāmi Ibrāhīma muṣallā.',
          translation:
              'Take the station of Ibrahim as a place of prayer. (2:125)',
        ),
        _card(
          children: [
            _pill(
              _shafi
                  ? '2 rak\'ahs of tawaf'
                  : '2 rak\'ahs of tawaf (wajib in our school)',
            ),
            _rich([
              _S(
                _shafi
                    ? 'Behind the Maqam if possible. If it\'s crowded, anywhere in the Masjid is fine.\n\n'
                    : 'Behind the Maqam if possible. If it\'s crowded, anywhere in the Masjid is fine. Not at a makruh time: after Fajr, wait until sunrise has passed.\n\n',
              ),
              _S('1st rak\'ah:', b: true),
              _S(' al-Fatihah + '),
              _S('al-Kafirun', i: true),
              _S(' (Qul yā ayyuha-l-kāfirūn)\n'),
              _S('2nd rak\'ah:', b: true),
              _S(' al-Fatihah + '),
              _S('al-Ikhlas', i: true),
              _S(' (Qul huwallāhu aḥad)'),
            ], TextStyle(color: _c.textPrimary, fontSize: 14, height: 1.5)),
          ],
        ),
        _duaCard(
          pill: 'Zamzam: face the qiblah, say Bismillah, drink in 3 sips',
          arabic:
              'اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا، وَرِزْقًا وَاسِعًا، وَشِفَاءً مِنْ كُلِّ دَاءٍ',
          transliteration:
              'Allāhumma innī as\'aluka \'ilman nāfi\'an, wa rizqan wāsi\'an, wa shifā\'an min kulli dā\'.',
          translation:
              'O Allah, I ask You for beneficial knowledge, abundant provision, and a cure for every illness.',
          footnote:
              '"Zamzam water is for whatever it is drunk for" (Ibn Majah). Ask for what you need.',
        ),
        _footNote(
          'Sunnah: go back and point to the Black Stone once more before heading to Safa.',
        ),
      ],
    );
  }

  Widget _buildPage12Sai10() {
    final steps = <(String, String, bool)>[
      ('1', 'Safa →\nMarwah', false),
      ('2', 'Marwah →\nSafa', false),
      ('3', 'S → M', false),
      ('4', 'M → S', false),
      ('5', 'S → M', false),
      ('6', 'M → S', false),
      ('7', 'S → M\nEND', true),
    ];

    return _pageShell(
      children: [
        _sectionHeader(
          'SA\'I · 10',
          'Going up Safa',
          banner: [
            const _S('First time only', b: true),
            const _S(', as you approach Safa:'),
          ],
        ),
        _card(
          children: [
            _arabic(
              big: true,
              'إِنَّ الصَّفَا وَالْمَرْوَةَ مِنْ شَعَائِرِ اللَّهِ',
            ),
            _translit('Inna-ṣ-ṣafā wa-l-marwata min sha\'ā\'irillāh.'),
            _translation(
              'Indeed, Safa and Marwah are among the symbols of Allah. (2:158)',
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Divider(height: 1, color: _c.divider),
            ),
            _arabic(big: true, 'أَبْدَأُ بِمَا بَدَأَ اللَّهُ بِهِ'),
            _translit('Abda\'u bimā bada\'allāhu bih.'),
            _translation('I begin with what Allah began with.'),
          ],
        ),
        _card(
          children: [
            _pill('How to count'),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.8,
              children: steps.map((s) {
                final isEnd = s.$3;
                return Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: isEnd ? _c.endTileBg : _c.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isEnd ? _c.endTileBg : _c.cardBorder,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        s.$1,
                        style: TextStyle(
                          color: isEnd ? _c.softGold : _c.primaryGreen,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          s.$2,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isEnd ? Colors.white : _c.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            _rich([
              const _S(
                'Odd lengths end at Marwah, even lengths at Safa. You finish at ',
              ),
              const _S('Marwah', b: true),
              _S(
                _shafi
                    ? '. Wudu is recommended but not required, and you may rest if you need to.'
                    : '. Sa\'i is wajib in our school. Wudu is recommended, and you may rest if you need to.',
              ),
            ], TextStyle(color: _c.textMuted, fontSize: 13, height: 1.45)),
          ],
        ),
      ],
    );
  }

  Widget _buildPage13Sai11() {
    return _pageShell(
      children: [
        _sectionHeader(
          'SA\'I · 11',
          'On Safa & on Marwah',
          banner: [
            const _S('Every time', b: true),
            const _S(
              ' you reach either hill: face the Kaaba and raise your hands as in du\'a (not as in takbir).',
            ),
          ],
        ),
        _duaCard(
          pill: 'Say 3 times, with your own du\'a between each',
          arabic:
              'اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ\n'
              'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ، أَنْجَزَ وَعْدَهُ، وَنَصَرَ عَبْدَهُ، وَهَزَمَ الْأَحْزَابَ وَحْدَهُ',
          transliteration:
              'Allāhu akbar ×3. Lā ilāha illallāhu waḥdahu lā sharīka lah, lahu-l-mulku wa lahu-l-ḥamd, wa huwa \'alā kulli shay\'in qadīr. Lā ilāha illallāhu waḥdah, anjaza wa\'dah, wa naṣara \'abdah, wa hazama-l-aḥzāba waḥdah.',
          translation:
              'Allah is the Greatest. There is no god but Allah alone, with no partner. His is the dominion and His is the praise, and He has power over all things. There is no god but Allah alone. He fulfilled His promise, gave victory to His servant, and alone defeated the confederates.',
          footnote: 'From the Prophet ﷺ (Muslim, hadith of Jabir).',
        ),
      ],
    );
  }

  Widget _buildPage14Sai12() {
    return _pageShell(
      children: [
        _sectionHeader(
          'SA\'I · 12',
          'Green lights & finishing',
          banner: [
            const _S('Between the green lights', b: true),
            const _S(', men jog moderately. Women walk normally.'),
          ],
        ),
        _duaCard(
          pill: 'Between the green lights',
          big: true,
          arabic:
              'رَبِّ اغْفِرْ وَارْحَمْ، إِنَّكَ أَنْتَ الْأَعَزُّ الْأَكْرَمُ',
          transliteration: 'Rabbighfir warḥam, innaka anta-l-a\'azzu-l-akram.',
          translation:
              'My Lord, forgive and have mercy. You are the Most Mighty, the Most Generous.',
          footnote: 'Reported from Ibn Mas\'ud and Ibn \'Umar.',
        ),
        _card(
          children: [
            _pill('Rest of the walk'),
            Text(
              'Any dhikr, Quran, salawat, or personal du\'a. The tawaf duas in sections 7–8 work here too.',
              style: TextStyle(
                color: _c.textPrimary,
                fontSize: 14,
                height: 1.45,
              ),
            ),
          ],
        ),
        _card(
          children: [
            _pill('After the 7th length (at Marwah)'),
            _rich([
              _S(
                _shafi ? 'Halq or taqsir.' : 'Halq or taqsir (wajib).',
                b: true,
              ),
              _S(
                _shafi
                    ? ' In the Shafi\'i school this is a rukn of umrah: at least 3 hairs must be removed. Shaving is better for men. Face the qiblah and start with the right side.'
                    : ' Shave or trim at least a quarter of the head. Shaving the whole head is better for men. Women cut a fingertip\'s length from the ends, ideally of all their hair. Face the qiblah and start with the right side.',
              ),
            ], TextStyle(color: _c.textPrimary, fontSize: 14, height: 1.45)),
            const SizedBox(height: 12),
            _arabic(
              'الْحَمْدُ لِلَّهِ الَّذِي بِنِعْمَتِهِ تَتِمُّ الصَّالِحَاتُ',
            ),
            _translit('Alḥamdulillāhi-lladhī bi ni\'matihī tatimmu-ṣ-ṣāliḥāt.'),
            _translation(
              'Praise be to Allah, by whose grace good deeds are completed.',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPage15Farewell13() {
    return _pageShell(
      children: [
        _sectionHeader(
          'BEFORE LEAVING MAKKAH · 13',
          'Farewell tawaf (Tawaf al-Wada\')',
          banner: _shafi
              ? [
                  const _S('Before leaving Makkah:', b: true),
                  const _S(' make this tawaf the last thing you do.'),
                ]
              : [
                  const _S('If you perform it,', b: true),
                  const _S(
                    ' make it the last thing you do before leaving Makkah.',
                  ),
                ],
        ),
        _card(
          children: [
            _shafi
                ? _checkItem([
                    const _S('In the relied-upon Shafi\'i position it is '),
                    const _S('wajib', b: true),
                    const _S(' for anyone leaving Makkah on a journey.'),
                  ])
                : _checkItem([
                    const _S('In our school it is '),
                    const _S('wajib only after Hajj', b: true),
                    const _S(
                      ', for pilgrims from outside the miqat. After umrah it is ',
                    ),
                    const _S('recommended', b: true),
                    const _S(', a fitting farewell to the House.'),
                  ]),
            _checkItem([
              const _S('7 rounds, same duas as sections 6–8. '),
              const _S('No', b: true),
              const _S(' idtiba\', raml, or sa\'i.'),
            ]),
            _shafi
                ? _checkItem([
                    const _S(
                      'Pray 2 rak\'ahs, drink Zamzam, then leave. A short delay for necessities (packing, food, a congregational prayer) is fine. Staying on for other things means repeating it.',
                    ),
                  ])
                : _checkItem([
                    const _S(
                      'Pray the 2 rak\'ahs, drink Zamzam, then leave with your heart attached to the House.',
                    ),
                  ]),
            _checkItem([
              const _S('Women in menses are exempt.'),
            ], showDivider: false),
          ],
        ),
        _duaCard(
          pill: 'Parting du\'a',
          arabic:
              'اللَّهُمَّ لَا تَجْعَلْهُ آخِرَ الْعَهْدِ بِبَيْتِكَ الْحَرَامِ',
          transliteration:
              'Allāhumma lā taj\'alhu ākhira-l-\'ahdi bi baytika-l-ḥarām.',
          translation:
              'O Allah, don\'t make this my last visit to Your Sacred House.',
        ),
      ],
    );
  }
}
