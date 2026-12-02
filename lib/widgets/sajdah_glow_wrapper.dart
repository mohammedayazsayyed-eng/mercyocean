import 'package:flutter/material.dart';

/// The 15 Sajdah (prostration) ayahs in the standard Medina Mushaf.
const Set<String> _kSajdahAyahs = {
  '7:206',
  '13:15',
  '16:50',
  '17:109',
  '19:58',
  '22:18',
  '22:77',
  '25:60',
  '27:26',
  '32:15',
  '38:24',
  '41:38',
  '53:62',
  '84:21',
  '96:19',
};

bool isSajdahAyah(int surah, int ayah) => _kSajdahAyahs.contains('$surah:$ayah');

/// Adds a subtle pulsing gold glow + gentle heartbeat scale to Sajdah ayahs.
class SajdahGlowWrapper extends StatefulWidget {
  final bool isSajdah;
  final Widget child;

  const SajdahGlowWrapper({
    super.key,
    required this.isSajdah,
    required this.child,
  });

  @override
  State<SajdahGlowWrapper> createState() => _SajdahGlowWrapperState();
}

class _SajdahGlowWrapperState extends State<SajdahGlowWrapper>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _pulse;

  @override
  void initState() {
    super.initState();
    if (widget.isSajdah) _startAnimation();
  }

  @override
  void didUpdateWidget(covariant SajdahGlowWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSajdah && _controller == null) {
      _startAnimation();
    } else if (!widget.isSajdah && _controller != null) {
      _controller?.dispose();
      _controller = null;
      _pulse = null;
    }
  }

  void _startAnimation() {
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _pulse = CurvedAnimation(parent: _controller!, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isSajdah || _pulse == null) return widget.child;

    const gold = Color(0xFFD4AF37);

    return AnimatedBuilder(
      animation: _pulse!,
      child: widget.child,
      builder: (context, child) {
        final t = _pulse!.value;
        return Transform.scale(
          scale: 1.0 + (t * 0.012), // gentle heartbeat out-and-in
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: gold.withValues(alpha: 0.18 + (t * 0.30)),
                  blurRadius: 10 + (t * 14),
                  spreadRadius: 1 + (t * 2),
                ),
              ],
            ),
            child: child,
          ),
        );
      },
    );
  }
}

/// Small gold badge shown next to the verse number on Sajdah ayahs.
class SajdahBadge extends StatelessWidget {
  const SajdahBadge({super.key});

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFD4AF37);
    return Container(
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: gold.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: gold.withValues(alpha: 0.7)),
      ),
      child: const Text(
        '۩ Sajdah',
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: gold,
        ),
      ),
    );
  }
}