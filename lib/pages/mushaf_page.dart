import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter/material.dart';
import 'package:mercyocean/service/mushaf_bookmark_service.dart';
import 'package:qcf_quran_plus/qcf_quran_plus.dart';
import '../widgets/quran_reading_style.dart';
import '../service/surah_names.dart';

class MushafScreen extends StatefulWidget {
  final int initialPage;
  final int? highlightSurah;
  final int? highlightAyah;

  const MushafScreen({
    super.key,
    this.initialPage = 1,
    this.highlightSurah,
    this.highlightAyah,
  });

  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> {
  late final Future<MushafPosition?> _start = _load();
  Future<MushafPosition?> _load() async {
    await QuranReadingStyle.ready;
    if (widget.initialPage != 1 ||
        widget.highlightSurah != null ||
        widget.highlightAyah != null)
      return null;
    return MushafPosition.read();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<MushafPosition?>(
    future: _start,
    builder: (context, snap) {
      if (snap.connectionState != ConnectionState.done)
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      return _Reader(
        initialPage: snap.data?.page ?? widget.initialPage,
        highlightSurah: widget.highlightSurah,
        highlightAyah: widget.highlightAyah,
        place: snap.data,
      );
    },
  );
}

class MushafPosition {
  static const key = 'mercy_mushaf_last_v1';
  final IndoPakRef ref;
  final MushafOffset? offset;
  int get page => getPageNumber(ref.$1, ref.$2);
  const MushafPosition(this.ref, this.offset);
  static Future<MushafPosition?> read() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null) return null;
      final m = jsonDecode(raw) as List;
      final s = m[0] as int, a = m[1] as int;
      if (s < 1 || s > 114 || a < 1 || a > getVerseCount(s)) return null;
      MushafOffset? pos;
      if (m.length == 5 &&
          m.skip(2).every((x) => x is num && x.isFinite && x >= 0)) {
        pos = (
          pixels: (m[2] as num).toDouble(),
          width: (m[3] as num).toDouble(),
          height: (m[4] as num).toDouble(),
        );
      }
      return MushafPosition((s, a), pos);
    } catch (_) {
      return null;
    }
  }

  Future<void> save() async {
    try {
      final v = offset;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        key,
        jsonEncode([
          ref.$1,
          ref.$2,
          if (v != null) ...[v.pixels, v.width, v.height],
        ]),
      );
    } catch (e) {
      debugPrint('Could not save Mushaf position: $e');
    }
  }
}

class _Reader extends StatefulWidget {
  final int initialPage;
  final int? highlightSurah, highlightAyah;
  final MushafPosition? place;
  const _Reader({
    required this.initialPage,
    this.highlightSurah,
    this.highlightAyah,
    this.place,
  });
  @override
  State<_Reader> createState() => _ReaderState();
}

class _ReaderState extends State<_Reader> with WidgetsBindingObserver {
  Timer? _saveTimer;
  MushafOffset? _position;
  MushafOffset? _restoreOffset;
  bool _dirty = false;
  void _queueSave() {
    _dirty = true;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 250), _flush);
  }

  void _flush() {
    _saveTimer?.cancel();
    final ref = _reading;
    if (!_dirty || ref == null) return;
    _dirty = false;
    unawaited(MushafPosition(ref, _position).save());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _flush();
  }

  late PageController _pageController;
  final _indoPakFocus = ValueNotifier<IndoPakRef?>(null);

  void _changeQuranStyle() {
    if (!mounted) return;
    _position = null;
    _restoreOffset = null;
    final old = _pageController;
    final ip = QuranReadingStyle.indoPak.value;
    final ref = _reading ?? indoPakPageVerses(_currentPage).first;
    setState(() {
      if (ip) {
        _selectedSurah = ref.$1;
        _indoPakFocus.value = ref;
      } else {
        _indoPakFocus.value = null;
        _selectedSurah = indoPakPageVerses(_currentPage).first.$1;
      }
      _pageController = PageController(
        initialPage: (ip ? ref.$1 : _currentPage) - 1,
        keepPage: false,
      );
      _zoomController.value = Matrix4.identity();
      _mushafScale = 1;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  IndoPakRef? _reading;
  void _surahChanged(int s) {
    _restoreOffset = null;
    _position = null;
    _queueSave();
    final ref = _indoPakFocus.value;
    _reading = ref != null && ref.$1 == s ? ref : (s, 1);
    _currentPage = getPageNumber(s, _reading!.$2);
    setState(() => _selectedSurah = s);
    _hizbTextNotifier.value = '${getSurahName(s)}${getSurahNameArabic(s)}';
  }

  void _record(IndoPakRef ref, MushafOffset pos) {
    if (!mounted ||
        !QuranReadingStyle.indoPak.value ||
        ref.$1 != _selectedSurah)
      return;
    _position = pos;
    _restoreOffset = null;
    _queueSave();
    _reading = ref;
    _currentPage = getPageNumber(ref.$1, ref.$2);
  }

  late ValueNotifier<List<HighlightVerse>> _activeHighlightsNotifier;
  late ValueNotifier<String> _hizbTextNotifier;

  final TransformationController _zoomController = TransformationController();
  double _mushafScale = 1.0;
  bool _showZoomControls = false;

  Timer? _highlightTimer;
  int _selectedSurah = 1;
  int _currentPage = 1;

  bool _selectionMode = false;
  final List<AyahRef> _selectedAyahs = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _currentPage = widget.initialPage;
    QuranReadingStyle.indoPak.addListener(_changeQuranStyle);
    final ip = QuranReadingStyle.indoPak.value;
    final ref = widget.highlightSurah != null && widget.highlightAyah != null
        ? (widget.highlightSurah!, widget.highlightAyah!)
        : widget.place?.ref ?? indoPakPageVerses(widget.initialPage).first;
    _position = _restoreOffset = ip ? widget.place?.offset : null;
    if (widget.place == null) _queueSave();
    _reading = ref;
    if (ip) _indoPakFocus.value = ref;
    _pageController = PageController(
      initialPage: (ip ? ref.$1 : widget.initialPage) - 1,
      keepPage: false,
    );
    _activeHighlightsNotifier = ValueNotifier([]);

    final initialPageData = getPageData(widget.initialPage);
    final initialSurah = ip
        ? ref.$1
        : initialPageData.isNotEmpty
        ? initialPageData[0]['surah'] as int
        : 1;
    _selectedSurah = initialSurah;

    _hizbTextNotifier = ValueNotifier(
      '${getSurahName(initialSurah)}${getSurahNameArabic(initialSurah)}',
    );
    if (widget.highlightSurah != null && widget.highlightAyah != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (QuranReadingStyle.indoPak.value) {
          _indoPakFocus.value = (widget.highlightSurah!, widget.highlightAyah!);
        }
        _triggerTemporaryHighlight(
          widget.highlightSurah!,
          widget.highlightAyah!,
          widget.initialPage,
        );
      });
    }
  }

  void _setMushafZoom(double scale) {
    final clamped = scale.clamp(1.0, 2.5);
    _zoomController.value = Matrix4.diagonal3Values(clamped, clamped, 1.0);
    setState(() => _mushafScale = clamped);
  }

  Color get _selectionColor => Theme.of(context).brightness == Brightness.dark
      ? Colors.lightBlueAccent.withValues(alpha: 0.5)
      : Colors.lightBlueAccent.withValues(alpha: 0.4);

  void _enterSelectionMode() {
    setState(() {
      _selectionMode = true;
      _selectedAyahs.clear();
    });
  }

  void _cancelSelectionMode() {
    setState(() {
      _selectionMode = false;
      _selectedAyahs.clear();
    });
    _activeHighlightsNotifier.value = [];
  }

  bool _isSelected(int surahNumber, int verseNumber) => _selectedAyahs.any(
    (a) => a.surahNumber == surahNumber && a.ayahNumber == verseNumber,
  );

  /// Long-press a line while in selection mode to add/remove it from the
  /// current bookmark selection.
  void _toggleAyahSelection(int surahNumber, int verseNumber, int page) {
    if (_isSelected(surahNumber, verseNumber)) {
      _selectedAyahs.removeWhere(
        (a) => a.surahNumber == surahNumber && a.ayahNumber == verseNumber,
      );
      _activeHighlightsNotifier.value = _activeHighlightsNotifier.value
          .where(
            (h) => !(h.surah == surahNumber && h.verseNumber == verseNumber),
          )
          .toList();
    } else {
      _selectedAyahs.add(
        AyahRef(surahNumber: surahNumber, ayahNumber: verseNumber, page: page),
      );
      _activeHighlightsNotifier.value = [
        ..._activeHighlightsNotifier.value,
        HighlightVerse(
          surah: surahNumber,
          verseNumber: verseNumber,
          page: page,
          color: _selectionColor,
        ),
      ];
    }
    setState(() {});
  }

  Future<String?> _promptBookmarkName() {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Save Bookmark'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Optional name, e.g. Surah Yasin',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _saveSelectionAsBookmark() async {
    if (_selectedAyahs.isEmpty) return;

    final label = await _promptBookmarkName();
    if (label == null) return;

    final ayahs = List<AyahRef>.from(_selectedAyahs)
      ..sort((a, b) => a.ayahNumber.compareTo(b.ayahNumber));
    await MushafBookmarkService.addBookmark(ayahs, label: label);

    final count = ayahs.length;
    _cancelSelectionMode();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Bookmarked $count line${count == 1 ? '' : 's'}'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _triggerTemporaryHighlight(int surah, int ayah, int page) {
    final highlightColor = Theme.of(context).brightness == Brightness.dark
        ? Colors.amber.withValues(alpha: 0.5)
        : Colors.amber.withValues(alpha: 0.4);

    final newHighlight = HighlightVerse(
      surah: surah,
      verseNumber: ayah,
      page: page,
      color: highlightColor,
    );
    _activeHighlightsNotifier.value = [
      ..._activeHighlightsNotifier.value,
      newHighlight,
    ];

    _highlightTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        _activeHighlightsNotifier.value = _activeHighlightsNotifier.value
            .where((h) => !(h.surah == surah && h.verseNumber == ayah))
            .toList();
      }
    });
  }

  void _goToSurah(int surahNumber) {
    final targetPage = getPageNumber(surahNumber, 1);
    if (QuranReadingStyle.indoPak.value) {
      _indoPakFocus.value = (surahNumber, 1);
      _pageController.jumpToPage(surahNumber - 1);
      _surahChanged(surahNumber);
      return;
    }
    _reading = (surahNumber, 1);
    _queueSave();
    _pageController.animateToPage(
      targetPage - 1,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOutCubic,
    );

    setState(() {
      _selectedSurah = surahNumber;
    });
    _hizbTextNotifier.value =
        '${getSurahName(surahNumber)}${getSurahNameArabic(surahNumber)}';
  }

  void _handlePageChanged(int pageNumber) {
    _position = null;
    _restoreOffset = null;
    _queueSave();
    _currentPage = pageNumber;
    if (_reading == null ||
        getPageNumber(_reading!.$1, _reading!.$2) != pageNumber)
      _reading = indoPakPageVerses(pageNumber).first;
    final pageData = getPageData(pageNumber);
    final currentSurah = pageData.isNotEmpty
        ? pageData[0]['surah'] as int
        : _selectedSurah;
    setState(() {
      _selectedSurah = currentSurah;
    });
    if (pageData.isNotEmpty) {
      _hizbTextNotifier.value =
          '${getSurahName(currentSurah)}${getSurahNameArabic(currentSurah)}';
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _flush();
    QuranReadingStyle.indoPak.removeListener(_changeQuranStyle);
    _indoPakFocus.dispose();
    _zoomController.dispose();
    _pageController.dispose();
    _activeHighlightsNotifier.dispose();
    _hizbTextNotifier.dispose();
    _highlightTimer?.cancel();
    super.dispose();
  }

  Future<void> _showAyahDetails(
    BuildContext context,
    int surahNumber,
    int verseNumber,
    int pageNumber,
  ) {
    final String surahAr = getSurahNameArabic(surahNumber);
    final int juz = getJuzNumber(surahNumber, verseNumber);
    final String revelation = getPlaceOfRevelation(surahNumber);
    final int qtr = getQuarterNumber(surahNumber, verseNumber);

    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 10,
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Surah   $surahAr',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'alKitab',
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildBottomSheetCard(
                    context,
                    'Ayat',
                    '$verseNumber',
                    Icons.menu_book,
                  ),
                  _buildBottomSheetCard(
                    context,
                    'Page No',
                    '$pageNumber',
                    Icons.auto_stories,
                  ),
                  _buildBottomSheetCard(
                    context,
                    'Juz',
                    '$juz',
                    Icons.pie_chart,
                  ),
                  _buildBottomSheetCard(
                    context,
                    'Revelation',
                    revelation,
                    Icons.location_on,
                  ),
                  _buildBottomSheetCard(
                    context,
                    'الربع',
                    '$qtr',
                    Icons.data_usage,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBottomSheetCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
  ) {
    return Container(
      width: 65,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFFD4AF37), size: 20),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(fontSize: 10, color: Colors.grey)),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: kToolbarHeight + 16,
        title: ValueListenableBuilder<String>(
          valueListenable: _hizbTextNotifier,
          builder: (context, hizbText, child) {
            return Padding(
              padding: const EdgeInsets.only(top: 14),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: _selectedSurah,
                  isExpanded: true,
                  dropdownColor: Theme.of(context).cardColor,
                  iconEnabledColor: Theme.of(context).colorScheme.primary,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'alKitab',
                    fontSize: 16,
                  ),
                  items: List.generate(114, (index) {
                    final surahNumber = index + 1;
                    return DropdownMenuItem<int>(
                      value: surahNumber,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '$surahNumber.${surahRoman(surahNumber)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.w500,
                                fontFamily: 'Poppins',
                                fontSize: 15,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            getSurahNameArabic(surahNumber),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontFamily: 'alKitab',
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  // Shrink the selected title to fit instead of letting long
                  // names wrap or hide the Arabic part.
                  selectedItemBuilder: (context) => List.generate(114, (index) {
                    final surahNumber = index + 1;
                    return Align(
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$surahNumber.${surahRoman(surahNumber)}',
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Poppins',
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              getSurahNameArabic(surahNumber),
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontFamily: 'alKitab',
                                fontSize: 18,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  onChanged: (value) {
                    if (value != null) {
                      _goToSurah(value);
                    }
                  },
                  hint: Text(hizbText),
                ),
              ),
            );
          },
        ),
        centerTitle: true,
        backgroundColor: _selectionMode
            ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.12)
            : null,
        actions: _selectionMode
            ? [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Center(
                    child: Text(
                      '${_selectedAyahs.length} selected',
                      style: const TextStyle(fontFamily: 'Poppins'),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.check),
                  tooltip: 'Save bookmark',
                  onPressed: _selectedAyahs.isEmpty
                      ? null
                      : _saveSelectionAsBookmark,
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: 'Cancel selection',
                  onPressed: _cancelSelectionMode,
                ),
              ]
            : [
                const QuranFontButton(mushaf: true),
                IconButton(
                  icon: Icon(
                    _showZoomControls
                        ? Icons.zoom_in_rounded
                        : Icons.zoom_in_outlined,
                    color: _mushafScale > 1.01 ? const Color(0xFFD4AF37) : null,
                  ),
                  tooltip: 'Zoom Mushaf',
                  onPressed: () =>
                      setState(() => _showZoomControls = !_showZoomControls),
                ),
                IconButton(
                  icon: const Icon(Icons.bookmark_add_outlined),
                  tooltip: 'Select lines to bookmark',
                  onPressed: _enterSelectionMode,
                ),
              ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            InteractiveViewer(
              transformationController: _zoomController,
              minScale: 1.0,
              maxScale: 2.5,
              panEnabled: _mushafScale > 1.01,
              onInteractionEnd: (_) {
                final current = _zoomController.value.getMaxScaleOnAxis();
                if ((current - _mushafScale).abs() > 0.01) {
                  setState(() => _mushafScale = current);
                }
              },
              child: SelectionContainer.disabled(
                child: ValueListenableBuilder<List<HighlightVerse>>(
                  valueListenable: _activeHighlightsNotifier,
                  builder: (context, highlights, child) {
                    Future<void> onVerse(
                      int surahNumber,
                      int verseNumber,
                    ) async {
                      final currentPage = getPageNumber(
                        surahNumber,
                        verseNumber,
                      );
                      if (_selectionMode) {
                        _toggleAyahSelection(
                          surahNumber,
                          verseNumber,
                          currentPage,
                        );
                        return;
                      }

                      _activeHighlightsNotifier.value = [
                        ..._activeHighlightsNotifier.value,
                        HighlightVerse(
                          surah: surahNumber,
                          verseNumber: verseNumber,
                          page: currentPage,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.amber.withValues(alpha: 0.5)
                              : Colors.amber.withValues(alpha: 0.4),
                        ),
                      ];

                      await _showAyahDetails(
                        context,
                        surahNumber,
                        verseNumber,
                        currentPage,
                      );

                      if (!mounted) return;
                      // Remove the highlight once the details sheet is closed
                      _activeHighlightsNotifier.value =
                          _activeHighlightsNotifier.value
                              .where(
                                (e) =>
                                    e.surah != surahNumber ||
                                    e.verseNumber != verseNumber,
                              )
                              .toList();
                    }

                    if (QuranReadingStyle.indoPak.value) {
                      return IndoPakMushaf(
                        controller: _pageController,
                        onPageChanged: _surahChanged,
                        onReading: _record,
                        resumeOffset: _restoreOffset,
                        highlights: highlights,
                        onVerse: onVerse,
                        focus: _indoPakFocus,
                      );
                    }
                    return QuranPageView(
                      isDarkMode: isDarkMode,
                      isTajweed: true,
                      pageController: _pageController,
                      highlights: highlights,
                      ayahStyle: TextStyle(
                        color: Theme.of(context).textTheme.bodyLarge!.color,
                      ),
                      onPageChanged: _handlePageChanged,
                      onLongPress: (surahNumber, verseNumber, details) =>
                          onVerse(surahNumber, verseNumber),
                    );
                  },
                ),
              ),
            ),
            if (_showZoomControls)
              Positioned(
                bottom: 16,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).cardColor.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: const Color(0xFFD4AF37).withValues(alpha: 0.6),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          color: const Color(0xFFD4AF37),
                          onPressed: _mushafScale > 1.01
                              ? () => _setMushafZoom(_mushafScale - 0.25)
                              : null,
                        ),
                        GestureDetector(
                          onTap: () => _setMushafZoom(1.0),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              '${(_mushafScale * 100).round()}%',
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          color: const Color(0xFFD4AF37),
                          onPressed: _mushafScale < 2.49
                              ? () => _setMushafZoom(_mushafScale + 0.25)
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
