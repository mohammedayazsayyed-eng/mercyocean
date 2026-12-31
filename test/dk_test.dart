import 'package:flutter/rendering.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qcf_quran_plus/qcf_quran_plus.dart' as qcf;
import 'package:mercyocean/widgets/quran_reading_style.dart';
import 'package:mercyocean/pages/juz_data.dart';
import 'package:mercyocean/pages/mushaf_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final raw = File(IndoPakEdition.jsonPath).readAsStringSync();
  final source = (jsonDecode(raw) as Map).values.toList();
  final edition = IndoPakEdition.parse(raw);
  test(
    '114 Surahs, all page boundaries and every Juz match the received text',
    () {
      final canonical = <IndoPakRef>[];
      for (var s = 1; s <= 114; s++) {
        final size = qcf.getVerseCount(s);
        for (var a = 1; a <= size; a++) {
          final entry = source[canonical.length];
          if (entry['verse_key'] != '$s:$a' ||
              entry['text'] != edition.verse(s, a)) {
            fail('Source mismatch at $s:$a');
          }
          final digits = RegExp(r'[٠-٩]+')
              .allMatches(edition.verse(s, a))
              .map(
                (m) => int.parse(
                  String.fromCharCodes(
                    m[0]!.codeUnits.map((n) => n - 0x660 + 48),
                  ),
                ),
              )
              .toList();
          expect(
            digits,
            s != 1
                ? [a]
                : a == 1
                ? <int>[]
                : a == 7
                ? [6, 7]
                : [a - 1],
            reason: 'Marker $s:$a',
          );
          canonical.add((s, a));
        }
      }
      expect(canonical.length, 6236);
      final pages = <IndoPakRef>[];
      for (var p = 1; p <= 604; p++) {
        final refs = indoPakPageVerses(p);
        expect(refs, isNotEmpty);
        for (final (s, a) in refs) {
          if (qcf.getPageNumber(s, a) != p) fail('Page mismatch at $s:$a');
        }
        pages.addAll(refs);
      }
      expect(pages, orderedEquals(canonical));
      final inJuz = <IndoPakRef>[];
      for (var j = 1; j <= 30; j++) {
        final parts = juzSegments(j);
        expect(parts, isNotEmpty);
        for (final part in parts) {
          for (var a = part.startAyah; a <= part.endAyah; a++) {
            inJuz.add((part.surah, a));
          }
        }
      }
      expect(inJuz, orderedEquals(canonical));
      expect(edition.openingHeading, isNotEmpty);
      expect(edition.openingHeading, isNot(contains('۝')));
      print(
        'Verified all 6236 source strings and 604 pages, 30 Juz and 114 Surahs.',
      );
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
  test('Wrong edition and missing data are rejected', () {
    expect(() => IndoPakEdition.parse('{}'), throwsFormatException);
    final reversed = jsonEncode({
      for (final row in source.reversed) row['verse_key']: row,
    });
    expect(() => IndoPakEdition.parse(reversed), throwsFormatException);
  });
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    final inputs = <String, ByteData>{
      for (final name in [IndoPakEdition.fontPath, IndoPakEdition.jsonPath])
        name: ByteData.sublistView(File(name).readAsBytesSync()),
    };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (msg) async {
          if (msg == null) return null;
          return inputs[utf8.decode(
            msg.buffer.asUint8List(msg.offsetInBytes, msg.lengthInBytes),
          )];
        });
    await QuranReadingStyle.ready;
    expect(QuranReadingStyle.indoPak.value, false);
    expect(await QuranReadingStyle.choose(true), true);
  });
  test(
    'Resume preferences persist and invalid positions are ignored',
    () async {
      SharedPreferences.setMockInitialValues({});
      await MushafPosition((2, 255), null).save();
      expect((await MushafPosition.read())?.page, 42);
      await (await SharedPreferences.getInstance()).setString(
        MushafPosition.key,
        '[2,287]',
      );
      expect(await MushafPosition.read(), isNull);
    },
  );
  testWidgets('Page 604 bookmark, long press and switching back', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(375, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final theme = ThemeData(splashFactory: NoSplash.splashFactory);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const MushafScreen(
          initialPage: 604,
          highlightSurah: 114,
          highlightAyah: 6,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Page 604 / 604'), findsNothing);
    Finder flow(int s, int a) => find.byWidgetPredicate(
      (w) =>
          w is RichText && w.text.toPlainText().contains(edition.verse(s, a)),
    );
    final last = flow(114, 6);
    Offset point(Finder f, int s, int a) {
      final p = tester.renderObject<RenderParagraph>(f);
      final offset = p.text.toPlainText().indexOf(edition.verse(s, a));
      final b = p
          .getBoxesForSelection(
            TextSelection(baseOffset: offset, extentOffset: offset + 4),
          )
          .first;
      return p.localToGlobal(b.toRect().center);
    }

    expect(last, findsOneWidget);
    expect(
      tester.getRect(last).overlaps(const Rect.fromLTWH(0, 0, 375, 740)),
      isTrue,
    );
    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.byTooltip('Select lines to bookmark'));
    await tester.pumpAndSettle();
    await tester.longPressAt(point(last, 114, 6));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);
    final active = tester.widget<RichText>(last).text as TextSpan;
    expect(
      active.children!
          .where((s) => s.style?.backgroundColor != null)
          .single
          .toPlainText(),
      edition.verse(114, 6),
    );
    await tester.tap(find.byTooltip('Cancel selection'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        key: const ValueKey('hud'),
        home: const MushafScreen(initialPage: 235),
      ),
    );
    await tester.pumpAndSettle();
    final hud = flow(11, 118);
    expect(
      tester.widget<RichText>(hud).text.toPlainText(),
      [for (var a = 1; a <= 123; a++) edition.verse(11, a)].join(' '),
    );
    expect(point(hud, 11, 118).dy, inInclusiveRange(0, 740));
    await tester.drag(find.byType(IndoPakMushaf), const Offset(330, 0));
    await tester.pumpAndSettle();
    final yusuf = flow(12, 1);
    expect(
      tester.widget<RichText>(yusuf).text.toPlainText(),
      [for (var a = 1; a <= 111; a++) edition.verse(12, a)].join(' '),
    );
    expect(find.text(edition.openingHeading), findsOneWidget);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        key: const ValueKey('baqarah'),
        home: const MushafScreen(initialPage: 2),
      ),
    );
    await tester.pumpAndSettle();
    final body = flow(2, 5);
    expect(tester.widget<RichText>(body).textAlign, TextAlign.center);
    expect(
      tester.widget<RichText>(body).text.toPlainText(),
      [for (var a = 1; a <= 286; a++) edition.verse(2, a)].join(' '),
    );
    expect((point(body, 2, 6).dy - point(body, 2, 5).dy).abs(), lessThan(150));
    expect(find.text('Page 2 / 604'), findsNothing);
    await tester.dragFrom(const Offset(180, 510), const Offset(0, -1260));
    await tester.pumpAndSettle();
    final oldY = tester.getTopLeft(body).dy;
    expect(oldY, lessThan(-300));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      MaterialApp(theme: theme, home: const MushafScreen()),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(flow(2, 5)).dy, closeTo(oldY, 1));
    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('explicit'),
        theme: theme,
        home: const MushafScreen(
          initialPage: 1,
          highlightSurah: 1,
          highlightAyah: 2,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(flow(1, 2), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.byTooltip('Zoom Mushaf'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_circle_outline));
    await tester.pumpAndSettle();
    expect(find.text('125%'), findsOneWidget);
    await tester.tap(find.text('125%'));
    await tester.pumpAndSettle();
    expect(find.text('100%'), findsOneWidget);
    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('test'),
        theme: theme,
        home: Scaffold(
          appBar: AppBar(actions: const [QuranFontButton()]),
          body: ValueListenableBuilder<bool>(
            valueListenable: QuranReadingStyle.indoPak,
            builder: (_, ip, child) => ip
                ? const IndoPakVerse(surah: 1, ayah: 1)
                : const Text('Default'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(edition.verse(1, 1)), findsOneWidget);
    await tester.tap(find.text('Aa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Font info'));
    await tester.pumpAndSettle();
    expect(find.byType(SelectableText), findsOneWidget);
    final notice = tester
        .widget<SelectableText>(find.byType(SelectableText))
        .data!;
    expect(notice, startsWith('Digital Khatt IndoPak font'));
    expect(notice, endsWith('26 February 2007'));
    expect(notice, isNot(contains('Ayman')));
    expect(
      find
          .byType(TextButton)
          .evaluate()
          .where((e) => e.findAncestorWidgetOfExactType<AlertDialog>() != null)
          .length,
      1,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sources and licences'));
    await tester.pumpAndSettle();
    final full = tester
        .widget<SelectableText>(find.byType(SelectableText))
        .data!;
    expect(full, contains('Ayman Siddiqui'));
    expect(full, contains('DISCLAIMER'));
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Uthmani'));
    await tester.pumpAndSettle();
    expect(find.text('Default'), findsOneWidget);
    await tester.tap(find.text('Aa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Indo-Pak'));
    await tester.pumpAndSettle();
    expect(find.text(edition.verse(1, 1)), findsOneWidget);
    for (final (s, a) in const [
      (1, 1),
      (36, 52),
      (67, 19),
      (110, 3),
      (2, 255),
      (2, 282),
      (9, 1),
      (27, 30),
      (114, 1),
      (114, 6),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey((s, a)),
          theme: theme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Builder(
                builder: (context) => Column(
                  children: [
                    if (a == 1) indoPakOpening(context, s),
                    IndoPakVerse(surah: s, ayah: a, fontSize: 33),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final rendered = tester.widget<Text>(find.text(edition.verse(s, a)));
      expect(rendered.style?.fontFamily, IndoPakEdition.family);
      expect(rendered.textDirection, TextDirection.rtl);
      expect(
        find.byWidgetPredicate((w) => w is IndoPakVerse && w.center),
        s == 114 && a == 1 ? findsOneWidget : findsNothing,
      );
    }
    for (final s in [1, 2, 9]) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(s),
          theme: theme,
          home: Scaffold(
            body: qcf.QuranSurahListView(
              surahNumber: s,
              highlights: [
                qcf.HighlightVerse(
                  surah: s,
                  verseNumber: 1,
                  page: 0,
                  color: Colors.amber,
                ),
              ],
              surahHeaderBuilder: (_, number) => Text('Surah $number'),
              basmallahBuilder: indoPakOpening,
              ayahBuilder:
                  (ctx, surah, ayah, page, original, highlighted, color) =>
                      ColoredBox(
                        key: ValueKey('verse-$surah-$ayah'),
                        color: highlighted ? color : Colors.transparent,
                        child: IndoPakVerse(surah: surah, ayah: ayah),
                      ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(edition.verse(s, 1)), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) => w is IndoPakVerse && w.center),
        s == 2 ? findsOneWidget : findsNothing,
      );
      expect(
        tester.widget<ColoredBox>(find.byKey(ValueKey('verse-$s-1'))).color,
        Colors.amber,
      );
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
