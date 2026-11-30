import 'package:flutter/material.dart';

/// Exact color palette extracted from Umrah_Quick_Reference_Hanafi.pdf
class UmrahTheme {
  static const Color background = Color(0xFFFBF8F1);      // Warm parchment page background
  static const Color cardBg = Color(0xFFFFFFFF);          // White card surface
  static const Color cardBorder = Color(0xFFE6DCC4);      // Subtle warm card border
  static const Color divider = Color(0xFFEDE5D3);         // List divider line

  static const Color primaryGreen = Color(0xFF1F4D3A);    // Headings, checkmarks, dark banner bg
  static const Color arabicGreen = Color(0xFF14352A);     // Deep forest green for Arabic text
  static const Color goldAccent = Color(0xFF9A7B2F);      // Eyebrow labels (e.g., IHRAM · 1) & page nums
  static const Color softGold = Color(0xFFE9D49A);        // Accent text on dark green banner

  static const Color pillBg = Color(0xFFF3E9CF);          // Pill badge background
  static const Color pillText = Color(0xFF7A5D17);        // Pill badge text

  static const Color transliteration = Color(0xFF6B5A2E); // Muted olive-gold transliteration
  static const Color textPrimary = Color(0xFF2B2A26);     // Primary body text
  static const Color textSecondary = Color(0xFF3A3934);   // Translation / secondary text
  static const Color textMuted = Color(0xFF6D6A60);       // Subtitles
  static const Color footerText = Color(0xFF9A8F78);      // Page counter (e.g., 1 / 15)

  static const Color noteBg = Color(0xFFFBEFE6);          // Hanafi note / callout background
  static const Color noteBorder = Color(0xFFC46A2B);      // Callout accent border
  static const Color noteText = Color(0xFF5A3415);        // Callout text
}

class UmrahQuickReferenceScreen extends StatefulWidget {
  const UmrahQuickReferenceScreen({super.key});

  @override
  State<UmrahQuickReferenceScreen> createState() =>
      _UmrahQuickReferenceScreenState();
}

class _UmrahQuickReferenceScreenState extends State<UmrahQuickReferenceScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  static const int _totalPages = 15;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: UmrahTheme.background,
      appBar: AppBar(
        backgroundColor: UmrahTheme.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: UmrahTheme.primaryGreen,
        title: const Text(
          'Umrah Quick Reference',
          style: TextStyle(
            color: UmrahTheme.primaryGreen,
            fontWeight: FontWeight.w700,
            fontSize: 17,
          ),
        ),
        actions: [
          if (_currentPage != 0)
            TextButton.icon(
              onPressed: () => _goToPage(1),
              icon: const Icon(Icons.list_alt_rounded,
                  size: 18, color: UmrahTheme.goldAccent),
              label: const Text(
                'Contents',
                style: TextStyle(
                  color: UmrahTheme.goldAccent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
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

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: UmrahTheme.background,
        border: Border(top: BorderSide(color: UmrahTheme.divider)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed:
                  _currentPage > 0 ? () => _goToPage(_currentPage) : null,
              icon: const Icon(Icons.chevron_left_rounded),
              color: UmrahTheme.primaryGreen,
              disabledColor: UmrahTheme.cardBorder,
            ),
            Text(
              '${_currentPage + 1} / $_totalPages',
              style: const TextStyle(
                color: UmrahTheme.footerText,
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
              color: UmrahTheme.primaryGreen,
              disabledColor: UmrahTheme.cardBorder,
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // REUSABLE PDF-MATCHING UI COMPONENTS
  // ===========================================================================

  Widget _pageShell({required List<Widget> children}) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _sectionHeader(String eyebrow, String title, {String? subtitle}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow,
            style: const TextStyle(
              color: UmrahTheme.goldAccent,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              color: UmrahTheme.primaryGreen,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                color: UmrahTheme.textSecondary,
                fontSize: 14.5,
                height: 1.45,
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
        color: UmrahTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: UmrahTheme.cardBorder),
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
          color: UmrahTheme.pillBg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: UmrahTheme.pillText,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _arabic(String text, {double size = 24}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        text,
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.right,
        style: TextStyle(
          color: UmrahTheme.arabicGreen,
          fontSize: size,
          height: 1.75,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _translit(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        text,
        style: const TextStyle(
          color: UmrahTheme.transliteration,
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
      child: Text(
        text,
        style: const TextStyle(
          color: UmrahTheme.textSecondary,
          fontSize: 14,
          height: 1.45,
        ),
      ),
    );
  }

  Widget _duaCard({
    String? pill,
    required String arabic,
    String? transliteration,
    String? translation,
    String? footnote,
  }) {
    return _card(
      children: [
        if (pill != null) _pill(pill),
        _arabic(arabic),
        if (transliteration != null) _translit(transliteration),
        if (translation != null) _translation(translation),
        if (footnote != null) ...[
          const SizedBox(height: 8),
          Text(
            footnote,
            style: const TextStyle(
              color: UmrahTheme.textMuted,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }

  Widget _checkItem(String text, {bool showDivider = true}) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1, right: 10),
                child: Text(
                  '✓',
                  style: TextStyle(
                    color: UmrahTheme.primaryGreen,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(
                    color: UmrahTheme.textPrimary,
                    fontSize: 14.5,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showDivider) const Divider(height: 1, color: UmrahTheme.divider),
      ],
    );
  }

  Widget _noteBox(String text) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: UmrahTheme.noteBg,
        borderRadius: BorderRadius.circular(12),
        border: const Border(
          left: BorderSide(color: UmrahTheme.noteBorder, width: 4),
        ),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: UmrahTheme.noteText,
          fontSize: 13.5,
          height: 1.45,
        ),
      ),
    );
  }

  Widget _darkBanner({required String label, required String body}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: UmrahTheme.primaryGreen,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: UmrahTheme.softGold,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              height: 1.45,
            ),
          ),
        ],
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
        const Text(
          'لَبَّيْكَ اللَّهُمَّ لَبَّيْكَ',
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: UmrahTheme.goldAccent,
            fontSize: 22,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Umrah\nQuick Reference',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: UmrahTheme.primaryGreen,
            fontSize: 30,
            fontWeight: FontWeight.w800,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Ihram, Tawaf & Sa\'i: what to do and what to say.\nHanafi school · after Mulla \'Ali al-Qari\'s al-Maslak al-Mutaqassit',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: UmrahTheme.textMuted,
            fontSize: 13.5,
            height: 1.45,
          ),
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
                color: UmrahTheme.cardBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: UmrahTheme.cardBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      item.$1,
                      style: const TextStyle(
                        color: UmrahTheme.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${item.$2}',
                    style: const TextStyle(
                      color: UmrahTheme.goldAccent,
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
        const Text(
          'In every part, you may also make du\'a in your own language. Sincere du\'a is what counts most.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: UmrahTheme.textMuted,
            fontSize: 13,
            fontStyle: FontStyle.italic,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  Widget _buildPage2Sources() {
    final sources = <(String, String)>[
      ('al-Maslak al-Mutaqassit fi al-Mansak al-Mutawassit', 'Mulla \'Ali al-Qari'),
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
                    const Padding(
                      padding: EdgeInsets.only(top: 1, right: 10),
                      child: Text(
                        '✓',
                        style: TextStyle(
                          color: UmrahTheme.primaryGreen,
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
                            style: const TextStyle(
                              color: UmrahTheme.textPrimary,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            sources[i].$2,
                            style: const TextStyle(
                              color: UmrahTheme.textMuted,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (i < sources.length - 1)
                const Divider(height: 1, color: UmrahTheme.divider),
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
          subtitle:
              'Before the miqat. Flying in? Get ready before boarding and make the niyyah when the crew announce the miqat.',
        ),
        _card(
          children: [
            _checkItem(
              'Grooming: trim nails, moustache and underarm/pubic hair.',
            ),
            _checkItem(
              'Ghusl with the intention of ihram (sunnah). If you can\'t, wudu.',
            ),
            _checkItem(
              'Perfume the body, not the ihram cloths. Scent that stays on from before is fine.',
            ),
            _checkItem(
              'Men: remove stitched clothing. Wear the izar (lower cloth) and rida\' (upper cloth), white and clean, with sandals that leave the raised bone on top of the foot uncovered.',
            ),
            _checkItem(
              'Women: normal modest clothing with the head covered. Nothing may touch the face. Gloves and socks are allowed in our school.',
            ),
            _checkItem(
              '2 rak\'ahs sunnat al-ihram (not at a disliked time). 1st: al-Kafirun. 2nd: al-Ikhlas.',
              showDivider: false,
            ),
          ],
        ),
        _noteBox(
          'Already in Makkah? For another umrah you must go out to the Hill (outside the Haram boundary). The best place in our school is Tan\'im (Masjid \'A\'ishah).',
        ),
      ],
    );
  }

  Widget _buildPage4Ihram2() {
    return _pageShell(
      children: [
        _sectionHeader(
          'IHRAM · 2',
          'Niyyah of umrah',
          subtitle:
              'At the miqat, after the 2 rak\'ahs. In our school, ihram begins only when the niyyah is joined with the talbiyah.',
        ),
        _duaCard(
          pill: 'Niyyah',
          arabic: 'اللَّهُمَّ إِنِّي أُرِيدُ الْعُمْرَةَ فَيَسِّرْهَا لِي وَتَقَبَّلْهَا مِنِّي',
          transliteration:
              'Allāhumma innī urīdu-l-\'umrata fa yassirhā lī wa taqabbalhā minnī.',
          translation:
              'O Allah, I intend umrah, so make it easy for me and accept it from me.',
        ),
        _card(
          children: [
            _pill('Then immediately say the talbiyah (section 3)'),
            _arabic('لَبَّيْكَ اللَّهُمَّ لَبَّيْكَ ...'),
            const SizedBox(height: 8),
            const Text(
              'You are now in ihram. Saying the talbiyah at least once is a condition of ihram in our school. Repeating it is sunnah.',
              style: TextStyle(
                color: UmrahTheme.textSecondary,
                fontSize: 14,
                height: 1.45,
              ),
            ),
          ],
        ),
        _card(
          children: [
            _pill('Good to know'),
            const Text(
              'Make the niyyah before crossing the miqat. Crossing it without ihram means you must go back to it, or a dam (sacrifice) becomes due.',
              style: TextStyle(
                color: UmrahTheme.textSecondary,
                fontSize: 14,
                height: 1.45,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPage5Ihram3() {
    return _pageShell(
      children: [
        _sectionHeader(
          'IHRAM · 3',
          'Talbiyah',
          subtitle:
              'From the niyyah until you start tawaf. Say it often, especially when climbing, descending, or meeting people. Men aloud, women softly.',
        ),
        _duaCard(
          pill: 'Repeat it, ideally 3 times each time',
          arabic:
              'لَبَّيْكَ اللَّهُمَّ لَبَّيْكَ، لَبَّيْكَ لَا شَرِيكَ لَكَ لَبَّيْكَ، إِنَّ الْحَمْدَ وَالنِّعْمَةَ لَكَ وَالْمُلْكَ، لَا شَرِيكَ لَكَ',
          transliteration:
              'Labbayka-llāhumma labbayk, labbayka lā sharīka laka labbayk, inna-l-ḥamda wa-n-ni\'mata laka wa-l-mulk, lā sharīka lak.',
          translation:
              'Here I am, O Allah, here I am. Here I am, You have no partner, here I am. All praise and blessings are Yours, and the dominion. You have no partner.',
        ),
        _duaCard(
          pill: 'After the talbiyah: salawat, then',
          arabic:
              'اللَّهُمَّ إِنِّي أَسْأَلُكَ رِضَاكَ وَالْجَنَّةَ، وَأَعُوذُ بِكَ مِنْ سَخَطِكَ وَالنَّارِ',
          transliteration:
              'Allāhumma innī as\'aluka riḍāka wa-l-jannah, wa a\'ūdhu bika min sakhaṭika wa-n-nār.',
          translation:
              'O Allah, I ask You for Your pleasure and Paradise, and I seek refuge in You from Your anger and the Fire.',
        ),
        _noteBox(
          'For umrah, stop the talbiyah when you begin istilam of the Black Stone at the start of tawaf.',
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
            const Text(
              'Perfume · cutting hair or nails · stitched clothing and covering the head and face (men) · anything touching the face (women) · hunting · marriage contracts · intimacy. Avoid arguing and bad speech.',
              style: TextStyle(
                color: UmrahTheme.textPrimary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
        ),
        _duaCard(
          pill: 'Entering Masjid al-Haram: right foot first',
          arabic:
              'بِسْمِ اللَّهِ، وَالصَّلَاةُ وَالسَّلَامُ عَلَى رَسُولِ اللَّهِ، اللَّهُمَّ افْتَحْ لِي أَبْوَابَ رَحْمَتِكَ',
          transliteration:
              'Bismillāh, wa-ṣ-ṣalātu wa-s-salāmu \'alā rasūlillāh. Allāhumma-ftaḥ lī abwāba raḥmatik.',
          translation:
              'In the name of Allah, and peace and blessings on the Messenger of Allah. O Allah, open for me the doors of Your mercy.',
        ),
        _duaCard(
          pill: 'On first seeing the Kaaba: raise your hands, then make any du\'a',
          arabic:
              'اللَّهُمَّ زِدْ هَذَا الْبَيْتَ تَشْرِيفًا وَتَعْظِيمًا وَتَكْرِيمًا وَمَهَابَةً، وَزِدْ مَنْ شَرَّفَهُ وَكَرَّمَهُ مِمَّنْ حَجَّهُ أَوِ اعْتَمَرَهُ تَشْرِيفًا وَتَكْرِيمًا وَتَعْظِيمًا وَبِرًّا',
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
            _checkItem(
              'Niyyah of tawaf is a condition. Wudu is wajib. If it breaks, renew it and continue from where you stopped.',
            ),
            _checkItem(
              '\'Awrah covered, and clothes and body free of najasah.',
            ),
            _checkItem(
              'Idtiba\' (men, tawaf followed by sa\'i): ihram cloth under the right armpit, over the left shoulder. Cover both shoulders again for the 2 rak\'ahs.',
            ),
            _checkItem(
              'Kaaba on your left the whole time. Don\'t face it or turn your back to it while walking.',
            ),
            _checkItem(
              'Stay outside the Hatim (the low semicircular wall). A round through it is deficient, so redo that round.',
            ),
            _checkItem(
              'Start a little before the Black Stone (on the Yemeni Corner side), so your whole body passes it. The green light on the mosque wall marks the line.',
            ),
            _checkItem(
              '7 rounds. If you\'re unsure of the count, go with the lower number.',
            ),
            _checkItem(
              'Raml (men): brisk, short steps in rounds 1–3, if you can do it without pushing anyone.',
              showDivider: false,
            ),
          ],
        ),
        _noteBox(
          'Hanafi note: wudu is wajib for tawaf but not a condition of it. A tawaf done without wudu needs expiation, so redo it if you can. Touching the opposite sex doesn\'t break wudu in our school, though avoid it out of respect.',
        ),
      ],
    );
  }

  Widget _buildPage8Tawaf6() {
    return _pageShell(
      children: [
        _sectionHeader('TAWAF · 6', 'Starting at the Black Stone'),
        _duaCard(
          pill: 'Intention',
          arabic:
              'اللَّهُمَّ إِنِّي أُرِيدُ طَوَافَ بَيْتِكَ الْحَرَامِ فَيَسِّرْهُ لِي وَتَقَبَّلْهُ مِنِّي',
          transliteration:
              'Allāhumma innī urīdu ṭawāfa baytika-l-ḥarām, fa yassirhu lī wa taqabbalhu minnī.',
          translation:
              'O Allah, I intend tawaf of Your Sacred House. Make it easy for me and accept it from me.',
        ),
        _duaCard(
          pill: 'Raise both hands to your ears as at takbir, then lower them and say',
          arabic: 'بِسْمِ اللَّهِ، اللَّهُ أَكْبَرُ، لَا إِلَهَ إِلَّا اللَّهُ، وَلِلَّهِ الْحَمْدُ',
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
              'اللَّهُمَّ إِيمَانًا بِكَ، وَتَصْدِيقًا بِكِتَابِكَ، وَوَفَاءً بِعَهْدِكَ، وَاتِّبَاعًا لِسُنَّةِ نَبِيِّكَ مُحَمَّدٍ ﷺ',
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
          subtitle:
              'Every time you pass the Black Stone: face it, hold your palms toward it, say Bismillāhi Allāhu akbar, and kiss your hands.',
        ),
        _duaCard(
          pill: 'Dhikr, repeat as you walk',
          arabic:
              'سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَلَا إِلَهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
          transliteration:
              'Subḥānallāh, walḥamdulillāh, wa lā ilāha illallāh, wallāhu akbar, wa lā ḥawla wa lā quwwata illā billāh.',
          translation:
              'Glory be to Allah, praise be to Allah, there is no god but Allah, Allah is the Greatest, and there is no power or strength except through Allah.',
        ),
        _card(
          children: [
            _pill('The du\'a of Ibrahim, who built this House'),
            _arabic('رَبَّنَا تَقَبَّلْ مِنَّا إِنَّكَ أَنْتَ السَّمِيعُ الْعَلِيمُ'),
            _translit('Rabbanā taqabbal minnā innaka anta-s-samī\'u-l-\'alīm.'),
            _translation(
              'Our Lord, accept from us. You are the All-Hearing, the All-Knowing. (2:127)',
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Divider(height: 1, color: UmrahTheme.divider),
            ),
            _arabic(
              'رَبَّنَا ظَلَمْنَا أَنْفُسَنَا وَإِنْ لَمْ تَغْفِرْ لَنَا وَتَرْحَمْنَا لَنَكُونَنَّ مِنَ الْخَاسِرِينَ',
            ),
            _translit(
              'Rabbanā ẓalamnā anfusanā wa in lam taghfir lanā wa tarḥamnā la nakūnanna mina-l-khāsirīn.',
            ),
            _translation(
              'Our Lord, we have wronged ourselves. If You do not forgive us and have mercy on us, we will surely be among the losers. (7:23)',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPage10Tawaf8() {
    return _pageShell(
      children: [
        _sectionHeader(
          'TAWAF · 8',
          'Rukn Yamani → Black Stone',
          subtitle:
              'At the Yemeni Corner (the corner before the Black Stone): touch it with your right hand (or both hands) if it\'s easy. Don\'t kiss it, and don\'t point if you can\'t reach it. Then, walking toward the Black Stone, say:',
        ),
        _duaCard(
          pill: 'Every round, on this stretch',
          arabic:
              'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
          transliteration:
              'Rabbanā ātinā fi-d-dunyā ḥasanatan wa fi-l-ākhirati ḥasanatan wa qinā \'adhāba-n-nār.',
          translation:
              'Our Lord, give us good in this world and good in the Hereafter, and protect us from the punishment of the Fire. (2:201)',
          footnote: 'From the Prophet ﷺ (Abu Dawud).',
        ),
        _duaCard(
          pill: 'Salawat, any time',
          arabic: 'اللَّهُمَّ صَلِّ عَلَى سَيِّدِنَا مُحَمَّدٍ وَعَلَى آلِ سَيِّدِنَا مُحَمَّدٍ',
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
          subtitle: 'Cover your right shoulder. Head toward Maqam Ibrahim.',
        ),
        _duaCard(
          pill: 'Walking to the Maqam',
          arabic: 'وَاتَّخِذُوا مِنْ مَقَامِ إِبْرَاهِيمَ مُصَلًّى',
          transliteration: 'Wattakhidhū min maqāmi Ibrāhīma muṣallā.',
          translation: 'Take the station of Ibrahim as a place of prayer. (2:125)',
        ),
        _card(
          children: [
            _pill('2 rak\'ahs of tawaf (wajib in our school)'),
            const Text(
              'Behind the Maqam if possible. If it\'s crowded, anywhere in the Masjid is fine. Not at a makruh time: after Fajr, wait until sunrise has passed.\n\n'
              '1st rak\'ah: al-Fatihah + al-Kafirun (Qul yā ayyuha-l-kāfirūn)\n'
              '2nd rak\'ah: al-Fatihah + al-Ikhlas (Qul huwallāhu aḥad)',
              style: TextStyle(
                color: UmrahTheme.textPrimary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
        ),
        _duaCard(
          pill: 'Zamzam: face the qiblah, say Bismillah, drink in 3 sips',
          arabic:
              'اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا، وَرِزْقًا وَاسِعًا، وَشِفَاءً مِنْ كُلِّ دَاءٍ',
          transliteration:
              'Allāhumma innī as\'aluka \'ilman nāfi\'an, wa rizqan wāsi\'an, wa shifā\'an min kulli dā\'.',
          translation:
              'O Allah, I ask You for beneficial knowledge, abundant provision, and a cure for every illness.',
          footnote:
              '"Zamzam water is for whatever it is drunk for" (Ibn Majah). Ask for what you need.',
        ),
        _noteBox(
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
          subtitle: 'First time only, as you approach Safa:',
        ),
        _card(
          children: [
            _arabic('إِنَّ الصَّفَا وَالْمَرْوَةَ مِنْ شَعَائِرِ اللَّهِ'),
            _translit('Inna-ṣ-ṣafā wa-l-marwata min sha\'ā\'irillāh.'),
            _translation(
              'Indeed, Safa and Marwah are among the symbols of Allah. (2:158)',
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Divider(height: 1, color: UmrahTheme.divider),
            ),
            _arabic('أَبْدَأُ بِمَا بَدَأَ اللَّهُ بِهِ'),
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
              childAspectRatio: 0.95,
              children: steps.map((s) {
                final isEnd = s.$3;
                return Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: isEnd ? UmrahTheme.primaryGreen : UmrahTheme.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isEnd ? UmrahTheme.primaryGreen : UmrahTheme.cardBorder,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        s.$1,
                        style: TextStyle(
                          color: isEnd ? UmrahTheme.softGold : UmrahTheme.primaryGreen,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        s.$2,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isEnd ? Colors.white : UmrahTheme.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            const Text(
              'Odd lengths end at Marwah, even lengths at Safa. You finish at Marwah. Sa\'i is wajib in our school. Wudu is recommended, and you may rest if you need to.',
              style: TextStyle(
                color: UmrahTheme.textSecondary,
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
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
          subtitle:
              'Every time you reach either hill: face the Kaaba and raise your hands as in du\'a (not as in takbir).',
        ),
        _duaCard(
          pill: 'Say 3 times, with your own du\'a between each',
          arabic:
              'اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ\n'
              'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ، أَنْجَزَ وَعْدَهُ، وَنَصَرَ عَبْدَهُ، وَهَزَمَ الْأَحْزَابَ وَحْدَهُ',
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
          subtitle:
              'Between the green lights, men jog moderately. Women walk normally.',
        ),
        _duaCard(
          pill: 'Between the green lights',
          arabic: 'رَبِّ اغْفِرْ وَارْحَمْ، إِنَّكَ أَنْتَ الْأَعَزُّ الْأَكْرَمُ',
          transliteration: 'Rabbighfir warḥam, innaka anta-l-a\'azzu-l-akram.',
          translation:
              'My Lord, forgive and have mercy. You are the Most Mighty, the Most Generous.',
          footnote: 'Reported from Ibn Mas\'ud and Ibn \'Umar.',
        ),
        _card(
          children: [
            _pill('Rest of the walk'),
            const Text(
              'Any dhikr, Quran, salawat, or personal du\'a. The tawaf duas in sections 7–8 work here too.',
              style: TextStyle(
                color: UmrahTheme.textPrimary,
                fontSize: 14,
                height: 1.45,
              ),
            ),
          ],
        ),
        _card(
          children: [
            _pill('After the 7th length (at Marwah)'),
            const Text(
              'Halq or taqsir (wajib). Shave or trim at least a quarter of the head. Shaving the whole head is better for men. Women cut a fingertip\'s length from the ends, ideally of all their hair. Face the qiblah and start with the right side.',
              style: TextStyle(
                color: UmrahTheme.textPrimary,
                fontSize: 14,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
            _arabic('الْحَمْدُ لِلَّهِ الَّذِي بِنِعْمَتِهِ تَتِمُّ الصَّالِحَاتُ'),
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
          // NOTE: Remove or customize this personal travel line before publishing to general users:
          subtitle:
              'Your Tuesday 14:35 train: if you do it, make it the last thing before heading to the station.',
        ),
        _card(
          children: [
            _checkItem(
              'In our school it is wajib only after Hajj, for pilgrims from outside the miqat. After umrah it is recommended, a fitting farewell to the House.',
            ),
            _checkItem(
              '7 rounds, same duas as sections 6–8. No idtiba\', raml, or sa\'i.',
            ),
            _checkItem(
              'Pray the 2 rak\'ahs, drink Zamzam, then leave with your heart attached to the House.',
            ),
            _checkItem(
              'Women in menses are exempt.',
              showDivider: false,
            ),
          ],
        ),
        _duaCard(
          pill: 'Parting du\'a',
          arabic: 'اللَّهُمَّ لَا تَجْعَلْهُ آخِرَ الْعَهْدِ بِبَيْتِكَ الْحَرَامِ',
          transliteration: 'Allāhumma lā taj\'alhu ākhira-l-\'ahdi bi baytika-l-ḥarām.',
          translation:
              'O Allah, don\'t make this my last visit to Your Sacred House.',
        ),
      ],
    );
  }
}
