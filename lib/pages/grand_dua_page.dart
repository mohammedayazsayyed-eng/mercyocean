import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import 'grand_dua_data.dart';

/// "The Grand Transmitted Dua" of Sultan-ul Awliya Mawlana Shaykh Abdullah
/// al Faiz ad-Daghestani, with a switch between four versions.
class GrandDuaPage extends StatefulWidget {
  const GrandDuaPage({super.key});

  @override
  State<GrandDuaPage> createState() => _GrandDuaPageState();
}

class _GrandDuaPageState extends State<GrandDuaPage> {
  static const List<String> _labels = [
    'Transliteration',
    'English',
    'Türkçe',
    'Русский',
  ];
  static const List<List<String>> _texts = [
    kGrandDuaTransliteration,
    kGrandDuaEnglish,
    kGrandDuaTurkish,
    kGrandDuaRussian,
  ];

  int _lang = 0;
  double _textSize = 17;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final subColor = isDark ? AppColors.darkSubText : AppColors.lightSubText;
    final paragraphs = _texts[_lang];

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
              _buildControls(isDark, textColor),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  itemCount: paragraphs.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) return _buildTitle(subColor);
                    final line = paragraphs[index - 1];
                    if (line.startsWith('##')) {
                      return _buildHeading(line.substring(2));
                    }
                    return _buildParagraph(line, isDark, textColor);
                  },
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
              'Grand Transmitted Dua',
              style: TextStyle(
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

  // Language chips and the text size buttons.
  Widget _buildControls(bool isDark, Color textColor) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (int i = 0; i < _labels.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          _labels[i],
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: _lang == i ? Colors.white : textColor,
                          ),
                        ),
                        selected: _lang == i,
                        selectedColor: AppColors.gold,
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _lang = i),
                      ),
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Smaller text',
            icon: Icon(Icons.text_decrease_rounded, color: textColor),
            onPressed: _textSize > 13
                ? () => setState(() => _textSize -= 1)
                : null,
          ),
          IconButton(
            tooltip: 'Larger text',
            icon: Icon(Icons.text_increase_rounded, color: textColor),
            onPressed: _textSize < 28
                ? () => setState(() => _textSize += 1)
                : null,
          ),
        ],
      ),
    );
  }

  Widget _buildTitle(Color subColor) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Column(
        children: [
          ShaderMask(
            shaderCallback: (bounds) =>
                AppGradients.goldShimmer.createShader(bounds),
            child: const Text(
              'The Grand Transmitted Dua',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'of Sultan-ul Awliya Mawlana Shaykh Abdullah al Faiz ad-Daghestani',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 13,
              color: subColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeading(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 6),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.gold,
        ),
      ),
    );
  }

  Widget _buildParagraph(String text, bool isDark, Color textColor) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: isDark
            ? AppShadows.cardShadowDark
            : AppShadows.cardShadowLight,
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Nunito',
          fontSize: _textSize,
          height: 1.8,
          color: textColor,
        ),
      ),
    );
  }
}
