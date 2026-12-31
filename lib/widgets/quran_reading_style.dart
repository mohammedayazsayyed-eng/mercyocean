import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qcf_quran_plus/qcf_quran_plus.dart' as qcf;
import 'package:shared_preferences/shared_preferences.dart';
import '../service/reading_zoom.dart';

typedef IndoPakRef = (int, int);

// Display complete Digital Khatt strings, keyed independently of visual layout.
class IndoPakEdition {
  static const jsonPath = 'assets/mercy-dk.json';
  static const fontPath = 'assets/fonts/DigitalKhattIndoPak.otf';
  static const family = 'MercyDigitalKhatt';
  final Map<IndoPakRef, String> _source;
  IndoPakEdition._(this._source);
  factory IndoPakEdition.parse(String data) {
    final rows = (jsonDecode(data) as Map).values.toList();
    if (rows.length != 6236)
      throw const FormatException('Unexpected ayah count');
    final byKey = <IndoPakRef, String>{};
    var i = 0;
    for (var s = 1; s <= 114; s++) {
      for (var a = 1; a <= qcf.getVerseCount(s); a++) {
        final row = rows[i++];
        final raw = row['text'];
        if (row['id'] != i ||
            row['verse_key'] != '$s:$a' ||
            raw is! String ||
            raw.trim().isEmpty ||
            RegExp(r'[\ue000-\uf8ff\ufffd]').hasMatch(raw)) {
          throw FormatException('Unexpected Digital Khatt verse at $s:$a');
        }
        byKey[(s, a)] = raw;
      }
    }
    return IndoPakEdition._(Map.unmodifiable(byKey));
  }
  String verse(int s, int a) => _source[(s, a)]!;
  String get openingHeading => verse(1, 1).split('۝').first.trimRight();
}

abstract final class QuranReadingStyle {
  static const _key = 'mercy_quran_dk_v1';
  static final indoPak = ValueNotifier<bool>(false);
  static IndoPakEdition? _edition;
  static Future<void>? _loading;
  static bool _restored = false;
  static final Future<void> _initial = _restore().whenComplete(() {
    _restored = true;
  });
  static Future<void> get ready => _restored ? Future<void>.value() : _initial;
  static IndoPakEdition get edition => _edition!;

  static Future<void> _ensureLoaded() async {
    if (_edition != null) return;
    try {
      await (_loading ??= _read());
    } finally {
      _loading = null;
    }
  }

  static Future<void> _read() async {
    final data = IndoPakEdition.parse(
      await rootBundle.loadString(IndoPakEdition.jsonPath),
    );
    final loader = FontLoader(IndoPakEdition.family)
      ..addFont(rootBundle.load(IndoPakEdition.fontPath));
    await loader.load();
    _edition = data;
  }

  static Future<void> _restore() async {
    try {
      if ((await SharedPreferences.getInstance()).getBool(_key) == true) {
        await _ensureLoaded();
        indoPak.value = true;
      }
    } catch (_) {
      // Uthmani remains fully usable if an asset or preference is unavailable.
    }
  }

  static Future<bool> choose(bool useIndoPak) async {
    await ready;
    if (useIndoPak) await _ensureLoaded();
    indoPak.value = useIndoPak;
    try {
      return await (await SharedPreferences.getInstance()).setBool(
        _key,
        useIndoPak,
      );
    } catch (_) {
      return false;
    }
  }
}

class QuranFontButton extends StatefulWidget {
  const QuranFontButton({
    super.key,
    this.color,
    this.mushaf = false,
    this.onChanged,
  });
  final Color? color;
  final bool mushaf;
  final VoidCallback? onChanged;

  @override
  State<QuranFontButton> createState() => _QuranFontButtonState();
}

class _QuranFontButtonState extends State<QuranFontButton> {
  @override
  void initState() {
    super.initState();
    _prepare();
  }

  Future<void> _prepare() async {
    await QuranReadingStyle.ready;
    if (mounted && !widget.mushaf) await ensureReadingZoomLoaded();
  }

  Future<void> _open() async {
    await QuranReadingStyle.ready;
    if (!mounted) return;
    final current = QuranReadingStyle.indoPak.value;
    final choice = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) {
        final theme = Theme.of(sheet);
        final accent = theme.colorScheme.primary;
        void showNotice(String text, {String? title}) {
          showDialog<void>(
            context: sheet,
            builder: (dialog) => AlertDialog(
              title: title == null ? null : Text(title),
              content: SingleChildScrollView(child: SelectableText(text)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialog),
                  child: const Text('Close'),
                ),
              ],
            ),
          );
        }

        Widget option(int id, String title, String subtitle) {
          final selected = (id == 1) == current;
          return ListTile(
            selected: selected,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            selectedTileColor: accent.withValues(alpha: 0.09),
            title: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(subtitle),
            trailing: Icon(
              selected ? Icons.check_circle : Icons.circle_outlined,
              color: selected ? accent : theme.dividerColor,
            ),
            onTap: () => Navigator.pop(sheet, id),
          );
        }

        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Text('Quran font', style: theme.textTheme.titleLarge),
                ),
                option(
                  0,
                  'Uthmani',
                  'Original Mushaf lettering with Tajweed colors.',
                ),
                const SizedBox(height: 4),
                option(1, 'Indo-Pak', 'South Asian vowel and pause marks.'),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Text(
                    'Applies to Mushaf, Juz and Surah. In the Indo-Pak Mushaf, scroll to read and swipe sideways to change Surah.',
                  ),
                ),
                Wrap(
                  children: [
                    TextButton.icon(
                      icon: const Icon(Icons.info_outline, size: 17),
                      label: const Text('Font info'),
                      onPressed: () => showNotice(_shortNotice),
                    ),
                    TextButton(
                      onPressed: () => showNotice(
                        '$_textCredits\n\n$_credits',
                        title: 'Sources and licences',
                      ),
                      child: const Text('Sources and licences'),
                    ),
                  ],
                ),
                if (!widget.mushaf) ...[
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.zoom_in_rounded),
                    title: const Text('Text size'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pop(sheet, 2),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || choice == null) return;
    if (choice == 2) {
      showReadingZoomSheet(context);
      return;
    }
    if (current == (choice == 1)) return;
    bool saved;
    try {
      saved = await QuranReadingStyle.choose(choice == 1);
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text(
              'Indo-Pak could not load. Uthmani is still available.',
            ),
          ),
        );
      return;
    }
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onChanged?.call();
    });
    if (!saved) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text(
            'Font changed for this session. Could not save your preference.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: widget.mushaf ? 'Quran font' : 'Quran font and text size',
    onPressed: _open,
    icon: Text(
      'Aa',
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w600,
        color: widget.color ?? Theme.of(context).colorScheme.primary,
      ),
    ),
  );
}

class IndoPakVerse extends StatelessWidget {
  const IndoPakVerse({
    super.key,
    required this.surah,
    required this.ayah,
    this.fontSize = 26,
    this.center = false,
  });
  final int surah, ayah;
  final double fontSize;
  final bool center;
  @override
  Widget build(BuildContext context) => Text(
    center
        ? QuranReadingStyle.edition.openingHeading
        : QuranReadingStyle.edition.verse(surah, ayah),
    textAlign: center ? TextAlign.center : TextAlign.right,
    textDirection: TextDirection.rtl,
    softWrap: true,
    style: TextStyle(
      inherit: false,
      fontFamily: IndoPakEdition.family,
      fontWeight: FontWeight.w400,
      fontSize: fontSize,
      height: 2.12,
      color: Theme.of(context).colorScheme.onSurface,
    ),
  );
}

Widget indoPakOpening(BuildContext context, int surah) {
  if (surah == 1 || surah == 9) return const SizedBox.shrink();
  return const Padding(
    padding: EdgeInsets.symmetric(horizontal: 12),
    child: IndoPakVerse(surah: 1, ayah: 1, center: true, fontSize: 23),
  );
}

// Use the same 604-page index as the original reader and saved bookmarks.
List<IndoPakRef> indoPakPageVerses(int page) => [
  for (final group in qcf.getPageData(page))
    for (var a = group['start'] as int; a <= (group['end'] as int); a++)
      (group['surah'] as int, a),
];

typedef MushafOffset = ({double pixels, double width, double height});

class IndoPakMushaf extends StatelessWidget {
  const IndoPakMushaf({
    super.key,
    required this.controller,
    required this.onPageChanged,
    required this.onReading,
    this.resumeOffset,
    required this.highlights,
    required this.onVerse,
    required this.focus,
  });
  final PageController controller;
  final ValueChanged<int> onPageChanged;
  final void Function(IndoPakRef, MushafOffset) onReading;
  final MushafOffset? resumeOffset;
  final List<qcf.HighlightVerse> highlights;
  final void Function(int, int) onVerse;
  final ValueNotifier<IndoPakRef?> focus;

  @override
  Widget build(BuildContext context) => PageView.builder(
    controller: controller,
    reverse: Directionality.of(context) == TextDirection.ltr,
    itemCount: 114,
    onPageChanged: (index) => onPageChanged(index + 1),
    itemBuilder: (context, index) {
      final s = index + 1;
      final count = qcf.getVerseCount(s);
      final colors = <IndoPakRef, Color?>{
        for (final h in highlights) (h.surah, h.verseNumber): h.color,
      };
      return _FlowSection(
        key: ValueKey(s),
        refs: [for (var a = 1; a <= count; a++) (s, a)],
        focus: focus,
        colors: colors,
        onVerse: onVerse,
        onReading: onReading,
        resumeOffset: resumeOffset,
      );
    },
  );
}

class _FlowSection extends StatefulWidget {
  const _FlowSection({
    super.key,
    required this.refs,
    required this.onReading,
    this.resumeOffset,
    required this.focus,
    required this.colors,
    required this.onVerse,
  });
  final List<IndoPakRef> refs;
  final void Function(IndoPakRef, MushafOffset) onReading;
  final MushafOffset? resumeOffset;
  final ValueNotifier<IndoPakRef?> focus;
  final Map<IndoPakRef, Color?> colors;
  final void Function(int, int) onVerse;
  @override
  State<_FlowSection> createState() => _FlowState();
}

class _FlowState extends State<_FlowSection> {
  final _body = GlobalKey();
  final _ranges = <IndoPakRef, TextSelection>{};
  final _press = <IndoPakRef, LongPressGestureRecognizer>{};
  @override
  void initState() {
    super.initState();
    widget.focus.addListener(_reveal);
    _reveal();
  }

  @override
  void didUpdateWidget(_FlowSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focus != widget.focus) {
      oldWidget.focus.removeListener(_reveal);
      widget.focus.addListener(_reveal);
      _reveal();
    }
  }

  @override
  void dispose() {
    widget.focus.removeListener(_reveal);
    _scroll.dispose();
    for (final p in _press.values) {
      p.dispose();
    }
    super.dispose();
  }

  final _scroll = ScrollController(keepScrollOffset: false);
  void _report() {
    if (!mounted || !_scroll.hasClients) return;
    final paragraph =
        _body.currentContext?.findRenderObject() as RenderParagraph?;
    if (paragraph == null || !paragraph.attached || !paragraph.hasSize) return;
    final location = (
      pixels: _scroll.offset
          .clamp(0.0, _scroll.position.maxScrollExtent)
          .toDouble(),
      width: paragraph.size.width,
      height: paragraph.size.height,
    );
    final start = RenderAbstractViewport.of(
      paragraph,
    ).getOffsetToReveal(paragraph, 0).offset;
    final y = _scroll.offset - start + 16;
    if (y <= 0) {
      widget.onReading(widget.refs.first, location);
      return;
    }
    final pos = paragraph
        .getPositionForOffset(Offset(paragraph.size.width - 1, y))
        .offset;
    widget.onReading(
      widget.refs.firstWhere(
        (ref) => _ranges[ref]!.end > pos,
        orElse: () => widget.refs.last,
      ),
      location,
    );
  }

  void _reveal() {
    final target = widget.focus.value;
    if (target == null || !widget.refs.contains(target)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.focus.value != target) return;
      final paragraph =
          _body.currentContext?.findRenderObject() as RenderParagraph?;
      if (paragraph == null || !paragraph.attached) return;
      final boxes = paragraph.getBoxesForSelection(_ranges[target]!);
      if (boxes.isEmpty) return;
      final scroll = _scroll.position;
      final top = RenderAbstractViewport.of(
        paragraph,
      ).getOffsetToReveal(paragraph, 0, rect: boxes.first.toRect()).offset;
      final saved = widget.resumeOffset;
      final sameLayout =
          saved != null &&
          saved.width == paragraph.size.width &&
          saved.height == paragraph.size.height;
      final wanted = sameLayout
          ? saved.pixels
          : target.$2 == 1
          ? 0.0
          : top - scroll.viewportDimension * .15;
      scroll.jumpTo(
        wanted.clamp(scroll.minScrollExtent, scroll.maxScrollExtent).toDouble(),
      );
      widget.focus.value = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final first = widget.refs.first;
    final color = Theme.of(context).colorScheme.onSurface;
    final spans = <InlineSpan>[];
    var offset = 0;
    for (final ref in widget.refs) {
      final raw = QuranReadingStyle.edition.verse(ref.$1, ref.$2);
      if (offset != 0) {
        spans.add(const TextSpan(text: ' '));
        offset++;
      }
      _ranges[ref] = TextSelection(
        baseOffset: offset,
        extentOffset: offset + raw.length,
      );
      offset += raw.length;
      final press = _press.putIfAbsent(
        ref,
        () =>
            LongPressGestureRecognizer()
              ..onLongPress = () => widget.onVerse(ref.$1, ref.$2),
      );
      spans.add(
        TextSpan(
          text: raw,
          recognizer: press,
          style: TextStyle(backgroundColor: widget.colors[ref]),
        ),
      );
    }
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.depth == 0 &&
            (n is ScrollEndNotification || n is ScrollUpdateNotification))
          _report();
        return false;
      },
      child: SingleChildScrollView(
        controller: _scroll,
        primary: false,
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 88),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (first.$2 == 1) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 5),
                child: LayoutBuilder(
                  builder: (context, c) => Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.asset(
                        'assets/surah_banner.png',
                        package: 'qcf_quran_plus',
                        scale: 1,
                        width: c.maxWidth,
                        fit: BoxFit.contain,
                        errorBuilder: (_, error, stack) =>
                            SizedBox(height: c.maxWidth * .12),
                      ),
                      SizedBox(
                        width: c.maxWidth * .41,
                        height: c.maxWidth * .103,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'سورة ${qcf.getSurahNameArabic(first.$1)}',
                            textDirection: TextDirection.rtl,
                            textScaler: TextScaler.noScaling,
                            style: TextStyle(
                              fontFamily: IndoPakEdition.family,
                              color: color,
                              fontSize: c.maxWidth * .064,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (first.$1 != 1 && first.$1 != 9)
                indoPakOpening(context, first.$1),
            ],
            RichText(
              key: _body,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              textScaler: MediaQuery.textScalerOf(context),
              text: TextSpan(
                style: TextStyle(
                  fontFamily: IndoPakEdition.family,
                  fontSize: 24,
                  height: 1.96,
                  color: color,
                  fontWeight: FontWeight.w400,
                ),
                children: spans,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _shortNotice = '''Digital Khatt IndoPak font
Copyright (c) 2024 Amine Anane, Copyright © 2024 Tarteel Inc.
Copyright © 2024-present DigitalKhatt contributors

This Font Software is licensed under the SIL Open Font License, Version 1.1.
https://openfontlicense.org/

SIL OPEN FONT LICENSE Version 1.1 - 26 February 2007''';

const _textCredits = r'''Indo-Pak Quran text
Ayman Siddiqui and R. Siddiqua. Converted to standard Unicode for Digital Khatt by Dr. Amine Anane. With thanks to Al-Qalam, Ghandhara Software and King Fahd Glorious Quran Printing Complex.
Source: Quranic Universal Library (Tarteel)
https://qul.tarteel.ai/resources/quran-script/digital-khatt-indopak-script-ayah-by-ayah
Sadaqa-e-Jaria. Free non-commercial use with clear credit, no ads or paywall.''';

const _credits = r'''Digital Khatt IndoPak font
Copyright (c) 2024 Amine Anane, Copyright © 2024 Tarteel Inc.
Copyright © 2024-present DigitalKhatt contributors

This Font Software is licensed under the SIL Open Font License, Version 1.1.
This license is copied below, and is also available with a FAQ at:
https://openfontlicense.org/


-----------------------------------------------------------
SIL OPEN FONT LICENSE Version 1.1 - 26 February 2007
-----------------------------------------------------------

PREAMBLE
The goals of the Open Font License (OFL) are to stimulate worldwide
development of collaborative font projects, to support the font creation
efforts of academic and linguistic communities, and to provide a free and
open framework in which fonts may be shared and improved in partnership
with others.

The OFL allows the licensed fonts to be used, studied, modified and
redistributed freely as long as they are not sold by themselves. The
fonts, including any derivative works, can be bundled, embedded,
redistributed and/or sold with any software provided that any reserved
names are not used by derivative works. The fonts and derivatives,
however, cannot be released under any other type of license. The
requirement for fonts to remain under this license does not apply
to any document created using the fonts or their derivatives.

DEFINITIONS
"Font Software" refers to the set of files released by the Copyright
Holder(s) under this license and clearly marked as such. This may
include source files, build scripts and documentation.

"Reserved Font Name" refers to any names specified as such after the
copyright statement(s).

"Original Version" refers to the collection of Font Software components as
distributed by the Copyright Holder(s).

"Modified Version" refers to any derivative made by adding to, deleting,
or substituting -- in part or in whole -- any of the components of the
Original Version, by changing formats or by porting the Font Software to a
new environment.

"Author" refers to any designer, engineer, programmer, technical
writer or other person who contributed to the Font Software.

PERMISSION & CONDITIONS
Permission is hereby granted, free of charge, to any person obtaining
a copy of the Font Software, to use, study, copy, merge, embed, modify,
redistribute, and sell modified and unmodified copies of the Font
Software, subject to the following conditions:

1) Neither the Font Software nor any of its individual components,
in Original or Modified Versions, may be sold by itself.

2) Original or Modified Versions of the Font Software may be bundled,
redistributed and/or sold with any software, provided that each copy
contains the above copyright notice and this license. These can be
included either as stand-alone text files, human-readable headers or
in the appropriate machine-readable metadata fields within text or
binary files as long as those fields can be easily viewed by the user.

3) No Modified Version of the Font Software may use the Reserved Font
Name(s) unless explicit written permission is granted by the corresponding
Copyright Holder. This restriction only applies to the primary font name as
presented to the users.

4) The name(s) of the Copyright Holder(s) or the Author(s) of the Font
Software shall not be used to promote, endorse or advertise any
Modified Version, except to acknowledge the contribution(s) of the
Copyright Holder(s) and the Author(s) or with their explicit written
permission.

5) The Font Software, modified or unmodified, in part or in whole,
must be distributed entirely under this license, and must not be
distributed under any other license. The requirement for fonts to
remain under this license does not apply to any document created
using the Font Software.

TERMINATION
This license becomes null and void if any of the above conditions are
not met.

DISCLAIMER
THE FONT SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO ANY WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT
OF COPYRIGHT, PATENT, TRADEMARK, OR OTHER RIGHT. IN NO EVENT SHALL THE
COPYRIGHT HOLDER BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
INCLUDING ANY GENERAL, SPECIAL, INDIRECT, INCIDENTAL, OR CONSEQUENTIAL
DAMAGES, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
FROM, OUT OF THE USE OR INABILITY TO USE THE FONT SOFTWARE OR FROM
OTHER DEALINGS IN THE FONT SOFTWARE.
''';
