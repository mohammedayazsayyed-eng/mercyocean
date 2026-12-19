import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_html/flutter_html.dart';
import 'package:mercyocean/config/app_theme.dart';
import 'package:mercyocean/config/app_state.dart';
import 'package:mercyocean/models/wordpress_post_model.dart';
import 'package:mercyocean/service/api_service.dart';
import 'package:url_launcher/url_launcher.dart';

// Official contact details shown on the Contact page.
const String _kWhatsappNumber = '919082612604'; // country code + number, digits only
const String _kWhatsappDisplay = '+91 90826 12604';
const String _kWhatsappMessage =
    "Assalamu alaikum, I'm writing from the Mercy Oceans app.";
const String _kContactEmail = 'indianaqshbandi@gmail.com';
const String _kEmailSubject = 'Mercy Oceans app query';

class ContactUs extends StatefulWidget {
  const ContactUs({super.key});

  @override
  State<ContactUs> createState() => _ContactUsState();
}

class _ContactUsState extends State<ContactUs> {
  List<WordpressPost> _posts = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _getData();
  }

  Future<void> _getData() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final result = await ApiService().getPages('app-contact-page');
      if (mounted) {
        setState(() {
          _posts = result ?? [];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Opens a chat with the official number, with a ready-made first message.
  Future<void> _openWhatsApp() async {
    final uri = Uri.parse(
      'https://wa.me/$_kWhatsappNumber?text=${Uri.encodeComponent(_kWhatsappMessage)}',
    );
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) _snack('Could not open WhatsApp');
    } catch (_) {
      _snack('Could not open WhatsApp');
    }
  }

  // Opens a new email to us. On iPhone it goes straight to Gmail when Gmail is
  // installed, otherwise to the phone's default mail app. If neither works,
  // the address is copied instead.
  Future<void> _openEmail() async {
    final subject = Uri.encodeComponent(_kEmailSubject);

    if (Platform.isIOS) {
      final gmail = Uri.parse(
        'googlegmail://co?to=$_kContactEmail&subject=$subject',
      );
      try {
        if (await canLaunchUrl(gmail)) {
          if (await launchUrl(gmail, mode: LaunchMode.externalApplication)) {
            return;
          }
        }
      } catch (_) {}
    }

    final mailto = Uri.parse('mailto:$_kContactEmail?subject=$subject');
    try {
      if (await launchUrl(mailto, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}

    await Clipboard.setData(const ClipboardData(text: _kContactEmail));
    _snack('Email address copied');
  }

  // Links inside the page content (phone, email, web) open outside the app.
  Future<void> _openLink(String? url) async {
    if (url == null || url.trim().isEmpty) return;
    final uri = Uri.tryParse(url.trim());
    if (uri == null) return;
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) _snack('Could not open link');
    } catch (_) {
      _snack('Could not open link');
    }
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
              Expanded(
                child: Container(
                  alignment: Alignment.centerLeft,
                  child: _buildBody(context, isDark),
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
            onTap: () => navIndexNotifier.value = 2,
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
              'Contact Us',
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

  Widget _buildBody(BuildContext context, bool isDark) {
    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
      ).copyWith(top: 16, bottom: 24),
      children: [
        // Always shown, even when the page text cannot load.
        _buildReachUsCard(isDark),
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            ),
          )
        else if (_error != null)
          _buildError()
        else if (_posts.isEmpty)
          _buildEmpty(isDark)
        else
          for (final post in _posts) _buildContent(post, isDark),
      ],
    );
  }

  Widget _buildReachUsCard(bool isDark) {
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final subColor = isDark ? AppColors.darkSubText : AppColors.lightSubText;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: isDark
            ? AppShadows.cardShadowDark
            : AppShadows.cardShadowLight,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(
                'Reach us directly',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.gold,
                ),
              ),
            ),
            _contactTile(
              icon: Icons.chat_rounded,
              title: 'WhatsApp',
              subtitle: _kWhatsappDisplay,
              onTap: _openWhatsApp,
              textColor: textColor,
              subColor: subColor,
            ),
            Divider(
              height: 1,
              indent: 72,
              endIndent: 16,
              color: subColor.withValues(alpha: 0.2),
            ),
            _contactTile(
              icon: Icons.mail_outline_rounded,
              title: 'Email',
              subtitle: _kContactEmail,
              onTap: _openEmail,
              textColor: textColor,
              subColor: subColor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _contactTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required Color textColor,
    required Color subColor,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.gold, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 14,
                      color: subColor,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: 14, color: subColor),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(WordpressPost post, bool isDark) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: isDark
            ? AppShadows.cardShadowDark
            : AppShadows.cardShadowLight,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SizedBox(
            width: constraints.maxWidth,
            child: Html(
              data: post.content,
              onLinkTap: (url, attributes, element) => _openLink(url),
              style: {
                'body': Style(
                  fontFamily: 'Nunito',
                  fontSize: FontSize(15),
                  color: isDark ? AppColors.darkText : AppColors.lightText,
                  lineHeight: LineHeight(1.7),
                  margin: Margins.zero,
                  padding: HtmlPaddings.zero,
                ),
                'p': Style(
                  margin: Margins.only(bottom: 12),
                  textAlign: TextAlign.justify,
                ),
                'a': Style(
                  color: AppColors.gold,
                  textDecoration: TextDecoration.underline,
                ),
                'img': Style(
                  width: Width(100, Unit.percent),
                  display: Display.block,
                ),
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_rounded, color: AppColors.gold, size: 48),
            const SizedBox(height: 16),
            const Text(
              'Could not load content',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _error = null;
                });
                _getData();
              },
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty(bool isDark) {
    return Center(
      child: Text(
        'No content found.',
        style: TextStyle(
          fontFamily: 'Nunito',
          color: isDark ? AppColors.darkSubText : AppColors.lightSubText,
        ),
      ),
    );
  }
}