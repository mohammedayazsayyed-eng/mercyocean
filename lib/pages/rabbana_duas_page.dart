import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../models/dua_model.dart';

/// All the Rabbana duas on one scrolling page, each under its own
/// "Dua 1", "Dua 2" ... heading, with number chips at the top to jump.
class RabbanaDuasPage extends StatefulWidget {
  final List<Dua> duas;

  const RabbanaDuasPage({super.key, required this.duas});

  @override
  State<RabbanaDuasPage> createState() => _RabbanaDuasPageState();
}

class _RabbanaDuasPageState extends State<RabbanaDuasPage> {
  late final List<GlobalKey> _keys = List.generate(
    widget.duas.length,
    (_) => GlobalKey(),
  );

  String _clean(String? s) => (s ?? '').replaceAll('<br/>', '\n').trim();

  void _jumpTo(int i) {
    final ctx = _keys[i].currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
      alignment: 0.02,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final subColor = isDark ? AppColors.darkSubText : AppColors.lightSubText;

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
              _buildJumpBar(isDark, textColor),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  child: Column(
                    children: [
                      for (int i = 0; i < widget.duas.length; i++)
                        _buildDua(i, widget.duas[i], isDark, textColor, subColor),
                    ],
                  ),
                ),
              ),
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
            child: const Text(
              'Rabbana Duas',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 20,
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

  // Row of small number chips: tap one to jump to that dua.
  Widget _buildJumpBar(bool isDark, Color textColor) {
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: widget.duas.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          return GestureDetector(
            onTap: () => _jumpTo(i),
            child: Container(
              width: 36,
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.18),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.gold.withValues(alpha: 0.6)),
              ),
              child: Center(
                child: Text(
                  '${i + 1}',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDua(
    int i,
    Dua dua,
    bool isDark,
    Color textColor,
    Color subColor,
  ) {
    final arabic = _clean(dua.duaText);
    final translit = _clean(dua.transliteration);
    final translation = _clean(dua.duaTranslation);
    final about = _clean(dua.description);

    return Container(
      key: _keys[i],
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: isDark
            ? AppShadows.cardShadowDark
            : AppShadows.cardShadowLight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dua ${i + 1}',
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.gold,
            ),
          ),
          if (about.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              about,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 12.5,
                height: 1.5,
                color: subColor,
              ),
            ),
          ],
          if (arabic.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: Text(
                arabic,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'Neirizi',
                  fontWeight: FontWeight.w600,
                  fontSize: 22,
                  height: 2.4,
                  wordSpacing: 4.0,
                  color: textColor,
                ),
              ),
            ),
          ],
          if (translit.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              translit,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 14,
                height: 1.8,
                fontStyle: FontStyle.italic,
                color: textColor,
              ),
            ),
          ],
          if (translation.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              translation,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 14,
                height: 1.6,
                color: textColor,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
