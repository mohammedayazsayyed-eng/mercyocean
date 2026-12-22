import 'dart:io';

import '../config/app_theme.dart';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

const _arabic = 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ لَا إِلَٰهَ إِلَّا اللَّهُ مُحَمَّدٌ رَسُولُ اللَّهِ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ وَعَلَى آلِهِ وَصَحْبِهِ وَسَلَّمَ يَا رَحْمَٰنُ يَا رَحِيمُ يَا مُسْتَعَانُ بِاللَّهِ يَا مُحَمَّدُ صَلَّى اللَّهُ تَعَالَى عَلَيْهِ وَسَلَّمَ يَا أَبَا بَكْرٍ يَا عُمَرُ يَا عُثْمَانُ يَا عَلِيُّ يَا حَسَنُ يَا حُسَيْنُ يَا يَحْيَى يَا حَلِيمُ يَا اللَّهُ وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ الْعَلِيِّ الْعَظِيمِ شَامَةُ الْفَرْدَانِي يُوسُفُ الصِّدِّيقُ عَبْدُ الرَّؤُوفِ الْيَمَنِي إِمَامُ الْعَارِفِينَ أَمَانُ الْحَقِّ لِسَانُ الْمُتَكَلِّمِينَ عَوْنُ اللَّهِ السَّخَاوِي عَارِفُ الطَّيَّارِ الْمَعْرُوفُ بِمُلْحَان بُرْهَانُ الْكُرَمَاءِ غَوْثُ الْأَنَامِ يَا صَاحِبَ الزَّمَانِ مُحَمَّدُ الْمَهْدِي وَصَاحِبَ الْعُنْصُرِ يَا خِضْرُ';

const _roman = 'Bismi Llāhi r-Raḥmāni r-Raḥīm Lā ilāha illā Llāh Muḥammadun Rasūlu Llāh ṣallá Llāhu ‘alayhi wa-sallam wa ʿalā ālihi wa ṣaḥbihi wa-sallam Yā Raḥmān Yā Raḥīm Yā Mustaʿān bil-Llāh Yā Muḥammad ṣallá Llāhu taʿālā ʿalayhi wa-sallam Yā Abā Bakr Yā ʿUmar Yā ʿUthmān Yā ʿAlī Yā Ḥasan Yā Ḥusayn Yā Yaḥyā Yā Ḥalīm Yā Allāh wa lā ḥawla wa lā quwwata illā bi-Llāhi l-ʿAliyyi l-ʿAẓīm Shāmatu l-Fardānī Yūsuf aṣ-Ṣiddīq ʿAbdu r-Raʾūf al-Yamanī Imāmu l-ʿĀrifīn Amānu l-Ḥaqq Lisānu l-Mutakallimīn ʿAwnu Llāh as-Sakhāwī ʿĀrif aṭ-Ṭayyār al-Maʿrūf bi-Mulḥān Burhānu l-Kuramāʾ Ghawthu l-Anām Yā Ṣāḥiba z-Zamān Muḥammad al-Mahdī wa Ṣāḥiba l-ʿUnṣur Yā Khiḍr';

class TaweezPage extends StatelessWidget {
  const TaweezPage({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? AppColors.darkText : AppColors.lightText;
    final shadows = dark ? AppShadows.cardShadowDark : AppShadows.cardShadowLight;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: dark ? AppGradients.darkBackground : AppGradients.lightBackground,
          ),
          child: SafeArea(
            child: Column(children: [
              Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                decoration: BoxDecoration(
                  color: dark ? AppColors.darkNavBar : AppColors.lightNavBar,
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
                  boxShadow: dark ? AppShadows.navBarShadowDark : AppShadows.navBarShadowLight,
                ),
                child: Row(children: [
                  Container(
                    decoration: BoxDecoration(
                      color: dark ? AppColors.darkSurface : AppColors.lightSurface,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: shadows,
                    ),
                    child: IconButton(
                      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: ink),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Taweez',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: dark ? AppColors.goldLight : AppColors.lightCardIconColors[0],
                        fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ]),
              ),
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 692),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: dark ? AppColors.darkSurface : AppColors.lightSurface,
                    borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                    boxShadow: shadows,
                  ),
                  child: TabBar(
                    dividerColor: Colors.transparent,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: BoxDecoration(
                      gradient: AppGradients.cardGradient(index: 0, isDark: dark),
                      borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
                    ),
                    labelColor: dark ? AppColors.goldLight : AppColors.lightCardIconColors[0],
                    unselectedLabelColor: dark ? AppColors.darkSubText : AppColors.lightSubText,
                    labelStyle: const TextStyle(fontFamily: 'Nunito', fontSize: 15, fontWeight: FontWeight.w700),
                    labelPadding: const EdgeInsets.symmetric(horizontal: 5),
                    splashBorderRadius: BorderRadius.circular(AppTheme.buttonRadius),
                    tabs: const [
                      _TabLabel('Naqshbandi Taweez'),
                      _TabLabel('Ashab-e-Kahaf'),
                    ],
                  ),
                ),
              ),
              const Expanded(
                child: TabBarView(children: [
                  _Original(taweez: true),
                  _Original(taweez: false),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _TabLabel extends StatelessWidget {
  const _TabLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Text(text, textAlign: TextAlign.center, softWrap: true, maxLines: 4),
    );
  }
}

class _Original extends StatefulWidget {
  const _Original({required this.taweez});
  final bool taweez;

  @override
  State<_Original> createState() => _OriginalState();
}

class _OriginalState extends State<_Original> {
  static const _folder = 'assets/taweez/';
  bool _busy = false;
  String get _title => widget.taweez ? 'Naqshbandi Taweez' : 'Ashab-e-Kahaf';
  String get _file => widget.taweez ? 'taweez_print.pdf' : 'ashab_e_kahaf.png';
  String get _image => _folder + (widget.taweez ? 'taweez_preview.png' : _file);

  Future<void> _export(bool share, BuildContext anchor) async {
    if (_busy) return;
    final box = anchor.findRenderObject() as RenderBox;
    final origin = box.localToGlobal(Offset.zero) & box.size;
    setState(() => _busy = true);
    try {
      // Never overwrite a file that Files or Quick Look may still be reading.
      final data = await rootBundle.load(_folder + _file);
      final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      if (widget.taweez &&
          (bytes.length < 5 || String.fromCharCodes(bytes.take(5)) != '%PDF-')) {
        if (mounted) _notice('The bundled Taweez file is not a PDF.');
        return;
      }
      final dir = await getTemporaryDirectory();
      final name = widget.taweez
          ? 'Taweez_Print_${DateTime.now().millisecondsSinceEpoch}.pdf'
          : _file;
      final file = File('${dir.path}/$name');
      await file.writeAsBytes(bytes, flush: true);
      if (widget.taweez && !listEquals<int>(bytes, await file.readAsBytes())) {
        if (mounted) _notice('PDF copy failed verification. Please try again.');
        return;
      }
      if (!mounted) return;
      if (share) {
        final result = await SharePlus.instance.share(ShareParams(
          files: [XFile(file.path, mimeType: widget.taweez ? 'application/pdf' : 'image/png')],
          sharePositionOrigin: origin,
          subject: _title,
        ));
        if (mounted && result.status == ShareResultStatus.unavailable) {
          _notice('Sharing is unavailable. Please try again.');
        }
      } else {
        final path = await FlutterFileDialog.saveFile(
          params: SaveFileDialogParams(sourceFilePath: file.path),
        );
        if (mounted && path != null) _notice('File saved');
      }
    } catch (_) {
      if (mounted) _notice(share ? 'Unable to share. Please try again.' : 'Unable to save. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _notice(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _open() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text(_title),
        ),
        body: SafeArea(
          child: InteractiveViewer(
            minScale: 1,
            maxScale: 8,
            child: SizedBox.expand(
              child: Image.asset(_image, fit: BoxFit.contain, semanticLabel: _title),
            ),
          ),
        ),
      ),
    ));
  }

  Widget _action(int index, IconData icon, String label, void Function(BuildContext)? run) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = (dark ? AppColors.darkCardIconColors : AppColors.lightCardIconColors)[index];
    final radius = BorderRadius.circular(AppTheme.buttonRadius);
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            gradient: AppGradients.cardGradient(index: index, isDark: dark),
            borderRadius: radius,
          ),
          child: Builder(builder: (anchor) => InkWell(
            borderRadius: radius,
            onTap: run == null ? null : () => run(anchor),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 3),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(icon, size: 23, color: color),
                const SizedBox(height: 5),
                Text(label, textAlign: TextAlign.center, style: TextStyle(
                  fontFamily: 'Nunito', fontSize: 14, fontWeight: FontWeight.w700, color: color,
                )),
              ]),
            ),
          )),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? AppColors.darkText : AppColors.lightText;
    final accent = dark ? AppColors.goldLight : AppColors.lightCardIconColors[0];
    final shadows = dark ? AppShadows.cardShadowDark : AppShadows.cardShadowLight;
    final radius = BorderRadius.circular(AppTheme.cardRadius);
    return SingleChildScrollView(
      key: PageStorageKey<String>(_file),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Semantics(
              button: true,
              label: 'Open $_title full screen to zoom',
              child: GestureDetector(
                onTap: _open,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    gradient: AppGradients.cardGradient(index: 0, isDark: dark),
                    borderRadius: radius,
                    boxShadow: shadows,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppTheme.cardRadius - 5),
                    ),
                    child: AspectRatio(
                      aspectRatio: widget.taweez ? 1 : 785 / 1024,
                      child: Image.asset(_image, fit: BoxFit.contain),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _action(3, Icons.fullscreen, 'Zoom', (_) => _open()),
                const SizedBox(width: 10),
                _action(0, Icons.download_outlined, widget.taweez ? 'Save PDF' : 'Save image',
                    _busy ? null : (ctx) => _export(false, ctx)),
                const SizedBox(width: 10),
                _action(1, Icons.share_outlined, 'Share',
                    _busy ? null : (ctx) => _export(true, ctx)),
              ]),
            ),
            if (_busy) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(color: accent),
            ],
            if (widget.taweez) ...[
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
                decoration: BoxDecoration(
                  color: dark ? AppColors.darkSurface : AppColors.lightSurface,
                  borderRadius: radius,
                  boxShadow: shadows,
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('العربية', textDirection: TextDirection.rtl,
                    style: TextStyle(color: accent, fontSize: 19, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  SelectableText(
                    _arabic,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: TextStyle(fontFamily: 'alKitab', color: ink, fontSize: 25, height: 1.95),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Row(children: [
                      Expanded(child: Divider(color: dark ? AppColors.darkDivider : AppColors.lightDivider)),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Icon(Icons.auto_awesome_outlined, size: 18, color: AppColors.gold),
                      ),
                      Expanded(child: Divider(color: dark ? AppColors.darkDivider : AppColors.lightDivider)),
                    ]),
                  ),
                  Text('Roman Arabic', style: TextStyle(
                    fontFamily: 'Poppins', color: accent, fontSize: 16, fontWeight: FontWeight.w600,
                  )),
                  const SizedBox(height: 10),
                  SelectableText(
                    _roman,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(fontFamily: 'Nunito', color: ink, fontSize: 18, height: 1.65),
                  ),
                ]),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}
