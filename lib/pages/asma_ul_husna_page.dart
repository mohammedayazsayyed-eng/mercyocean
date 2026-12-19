import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Guided Asma ul Husna: the 99 Names turn around a ring, one at a time,
/// while a circle breathes in and out. Original design, no extra packages.
class _Name {
  final String ar;
  final String tr;
  final String en;
  const _Name(this.ar, this.tr, this.en);
}

// Common list of the 99 Names. Have a scholar check spelling and meanings
// before release; lists differ slightly between traditions.
const List<_Name> _names = [
  _Name('ٱلرَّحْمَٰنُ', 'Ar-Rahman', 'The Most Gracious'),
  _Name('ٱلرَّحِيمُ', 'Ar-Rahim', 'The Most Merciful'),
  _Name('ٱلْمَلِكُ', 'Al-Malik', 'The King'),
  _Name('ٱلْقُدُّوسُ', 'Al-Quddus', 'The Most Holy'),
  _Name('ٱلسَّلَامُ', 'As-Salam', 'The Source of Peace'),
  _Name('ٱلْمُؤْمِنُ', "Al-Mu'min", 'The Granter of Security'),
  _Name('ٱلْمُهَيْمِنُ', 'Al-Muhaymin', 'The Guardian'),
  _Name('ٱلْعَزِيزُ', 'Al-Aziz', 'The Almighty'),
  _Name('ٱلْجَبَّارُ', 'Al-Jabbar', 'The Compeller'),
  _Name('ٱلْمُتَكَبِّرُ', 'Al-Mutakabbir', 'The Supreme in Greatness'),
  _Name('ٱلْخَالِقُ', 'Al-Khaliq', 'The Creator'),
  _Name('ٱلْبَارِئُ', "Al-Bari'", 'The Originator'),
  _Name('ٱلْمُصَوِّرُ', 'Al-Musawwir', 'The Fashioner'),
  _Name('ٱلْغَفَّارُ', 'Al-Ghaffar', 'The Ever-Forgiving'),
  _Name('ٱلْقَهَّارُ', 'Al-Qahhar', 'The Subduer'),
  _Name('ٱلْوَهَّابُ', 'Al-Wahhab', 'The Bestower'),
  _Name('ٱلرَّزَّاقُ', 'Ar-Razzaq', 'The Provider'),
  _Name('ٱلْفَتَّاحُ', 'Al-Fattah', 'The Opener'),
  _Name('ٱلْعَلِيمُ', 'Al-Alim', 'The All-Knowing'),
  _Name('ٱلْقَابِضُ', 'Al-Qabid', 'The Withholder'),
  _Name('ٱلْبَاسِطُ', 'Al-Basit', 'The Extender'),
  _Name('ٱلْخَافِضُ', 'Al-Khafid', 'The Abaser'),
  _Name('ٱلرَّافِعُ', "Ar-Rafi'", 'The Exalter'),
  _Name('ٱلْمُعِزُّ', "Al-Mu'izz", 'The Giver of Honour'),
  _Name('ٱلْمُذِلُّ', 'Al-Mudhill', 'The Humbler'),
  _Name('ٱلسَّمِيعُ', "As-Sami'", 'The All-Hearing'),
  _Name('ٱلْبَصِيرُ', 'Al-Basir', 'The All-Seeing'),
  _Name('ٱلْحَكَمُ', 'Al-Hakam', 'The Judge'),
  _Name('ٱلْعَدْلُ', "Al-'Adl", 'The Utterly Just'),
  _Name('ٱللَّطِيفُ', 'Al-Latif', 'The Subtle, the Gentle'),
  _Name('ٱلْخَبِيرُ', 'Al-Khabir', 'The All-Aware'),
  _Name('ٱلْحَلِيمُ', 'Al-Halim', 'The Forbearing'),
  _Name('ٱلْعَظِيمُ', "Al-'Azim", 'The Magnificent'),
  _Name('ٱلْغَفُورُ', 'Al-Ghafur', 'The Great Forgiver'),
  _Name('ٱلشَّكُورُ', 'Ash-Shakur', 'The Most Appreciative'),
  _Name('ٱلْعَلِيُّ', "Al-'Ali", 'The Most High'),
  _Name('ٱلْكَبِيرُ', 'Al-Kabir', 'The Most Great'),
  _Name('ٱلْحَفِيظُ', 'Al-Hafiz', 'The Preserver'),
  _Name('ٱلْمُقِيتُ', 'Al-Muqit', 'The Sustainer'),
  _Name('ٱلْحَسِيبُ', 'Al-Hasib', 'The Reckoner'),
  _Name('ٱلْجَلِيلُ', 'Al-Jalil', 'The Majestic'),
  _Name('ٱلْكَرِيمُ', 'Al-Karim', 'The Most Generous'),
  _Name('ٱلرَّقِيبُ', 'Ar-Raqib', 'The Watchful'),
  _Name('ٱلْمُجِيبُ', 'Al-Mujib', 'The Responsive'),
  _Name('ٱلْوَاسِعُ', "Al-Wasi'", 'The All-Encompassing'),
  _Name('ٱلْحَكِيمُ', 'Al-Hakim', 'The All-Wise'),
  _Name('ٱلْوَدُودُ', 'Al-Wadud', 'The Most Loving'),
  _Name('ٱلْمَجِيدُ', 'Al-Majid', 'The Glorious'),
  _Name('ٱلْبَاعِثُ', "Al-Ba'ith", 'The Resurrector'),
  _Name('ٱلشَّهِيدُ', 'Ash-Shahid', 'The Witness'),
  _Name('ٱلْحَقُّ', 'Al-Haqq', 'The Absolute Truth'),
  _Name('ٱلْوَكِيلُ', 'Al-Wakil', 'The Trustee'),
  _Name('ٱلْقَوِيُّ', 'Al-Qawiyy', 'The All-Strong'),
  _Name('ٱلْمَتِينُ', 'Al-Matin', 'The Firm'),
  _Name('ٱلْوَلِيُّ', 'Al-Waliyy', 'The Protecting Friend'),
  _Name('ٱلْحَمِيدُ', 'Al-Hamid', 'The Praiseworthy'),
  _Name('ٱلْمُحْصِي', 'Al-Muhsi', 'The Accounter'),
  _Name('ٱلْمُبْدِئُ', "Al-Mubdi'", 'The Originator'),
  _Name('ٱلْمُعِيدُ', "Al-Mu'id", 'The Restorer'),
  _Name('ٱلْمُحْيِي', 'Al-Muhyi', 'The Giver of Life'),
  _Name('ٱلْمُمِيتُ', 'Al-Mumit', 'The Taker of Life'),
  _Name('ٱلْحَيُّ', 'Al-Hayy', 'The Ever-Living'),
  _Name('ٱلْقَيُّومُ', 'Al-Qayyum', 'The Self-Sustaining'),
  _Name('ٱلْوَاجِدُ', 'Al-Wajid', 'The Finder'),
  _Name('ٱلْمَاجِدُ', 'Al-Majid', 'The Noble'),
  _Name('ٱلْوَاحِدُ', 'Al-Wahid', 'The One'),
  _Name('ٱلْأَحَدُ', 'Al-Ahad', 'The Unique'),
  _Name('ٱلصَّمَدُ', 'As-Samad', 'The Eternal Refuge'),
  _Name('ٱلْقَادِرُ', 'Al-Qadir', 'The All-Able'),
  _Name('ٱلْمُقْتَدِرُ', 'Al-Muqtadir', 'The All-Powerful'),
  _Name('ٱلْمُقَدِّمُ', 'Al-Muqaddim', 'The Expediter'),
  _Name('ٱلْمُؤَخِّرُ', "Al-Mu'akhkhir", 'The Delayer'),
  _Name('ٱلْأَوَّلُ', 'Al-Awwal', 'The First'),
  _Name('ٱلْآخِرُ', 'Al-Akhir', 'The Last'),
  _Name('ٱلظَّاهِرُ', 'Az-Zahir', 'The Manifest'),
  _Name('ٱلْبَاطِنُ', 'Al-Batin', 'The Hidden'),
  _Name('ٱلْوَالِي', 'Al-Wali', 'The Governor'),
  _Name('ٱلْمُتَعَالِي', "Al-Muta'ali", 'The Supremely Exalted'),
  _Name('ٱلْبَرُّ', 'Al-Barr', 'The Source of Goodness'),
  _Name('ٱلتَّوَّابُ', 'At-Tawwab', 'The Ever-Accepting of Repentance'),
  _Name('ٱلْمُنْتَقِمُ', 'Al-Muntaqim', 'The Avenger'),
  _Name('ٱلْعَفُوُّ', "Al-'Afuww", 'The Pardoner'),
  _Name('ٱلرَّؤُوفُ', "Ar-Ra'uf", 'The Most Kind'),
  _Name('مَالِكُ ٱلْمُلْكِ', 'Malik-ul-Mulk', 'Master of the Kingdom'),
  _Name('ذُو ٱلْجَلَالِ وَٱلْإِكْرَامِ', 'Dhul-Jalali wal-Ikram',
      'Lord of Majesty and Generosity'),
  _Name('ٱلْمُقْسِطُ', 'Al-Muqsit', 'The Equitable'),
  _Name('ٱلْجَامِعُ', "Al-Jami'", 'The Gatherer'),
  _Name('ٱلْغَنِيُّ', 'Al-Ghani', 'The Self-Sufficient'),
  _Name('ٱلْمُغْنِي', 'Al-Mughni', 'The Enricher'),
  _Name('ٱلْمَانِعُ', "Al-Mani'", 'The Preventer'),
  _Name('ٱلضَّارُّ', 'Ad-Darr', 'The Distresser'),
  _Name('ٱلنَّافِعُ', "An-Nafi'", 'The Benefactor'),
  _Name('ٱلنُّورُ', 'An-Nur', 'The Light'),
  _Name('ٱلْهَادِي', 'Al-Hadi', 'The Guide'),
  _Name('ٱلْبَدِيعُ', "Al-Badi'", 'The Incomparable Originator'),
  _Name('ٱلْبَاقِي', 'Al-Baqi', 'The Ever-Enduring'),
  _Name('ٱلْوَارِثُ', 'Al-Warith', 'The Inheritor'),
  _Name('ٱلرَّشِيدُ', 'Ar-Rashid', 'The Guide to the Right Path'),
  _Name('ٱلصَّبُورُ', 'As-Sabur', 'The Patient'),
];

enum _Pace { slow, medium, fast }

extension on _Pace {
  int get seconds => switch (this) {
        _Pace.slow => 12,
        _Pace.medium => 8,
        _Pace.fast => 4,
      };
  String get label => switch (this) {
        _Pace.slow => 'Slow',
        _Pace.medium => 'Medium',
        _Pace.fast => 'Fast',
      };
}

class AsmaUlHusnaPage extends StatefulWidget {
  const AsmaUlHusnaPage({super.key});

  @override
  State<AsmaUlHusnaPage> createState() => _AsmaUlHusnaPageState();
}

class _AsmaUlHusnaPageState extends State<AsmaUlHusnaPage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const String _prefIndex = 'asma_last_index';
  static const String _prefPace = 'asma_pace';
  static const Color _gold = Color(0xFFE8C766);
  static const Color _bgTop = Color(0xFF0B3A3A);
  static const Color _bgBottom = Color(0xFF041B1F);

  static final double _step = 2 * math.pi / _names.length;

  late final AnimationController _breath;
  Timer? _timer;

  bool _loaded = false;
  bool _playing = false;
  int _index = 0;
  double _spin = 0; // ring rotation in radians; keeps growing, never snaps back
  _Pace _pace = _Pace.medium;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _breath = AnimationController(
      vsync: this,
      duration: Duration(seconds: _pace.seconds ~/ 2),
    );
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt(_prefIndex) ?? 0;
      final paceIdx = prefs.getInt(_prefPace) ?? _Pace.medium.index;
      _index = saved.clamp(0, _names.length - 1);
      _pace = _Pace.values[paceIdx.clamp(0, _Pace.values.length - 1)];
    } catch (_) {}
    _spin = -_index * _step;
    if (!mounted) return;
    setState(() => _loaded = true);
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefIndex, _index);
      await prefs.setInt(_prefPace, _pace.index);
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _playing) _pause();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _breath.dispose();
    super.dispose();
  }

  void _go(int delta) {
    setState(() {
      _index = (_index + delta) % _names.length;
      if (_index < 0) _index += _names.length;
      _spin -= delta * _step;
    });
    HapticFeedback.selectionClick();
    _save();
  }

  void _play() {
    _timer?.cancel();
    _timer = Timer.periodic(Duration(seconds: _pace.seconds), (_) => _go(1));
    _breath.repeat(
      reverse: true,
      period: Duration(seconds: _pace.seconds ~/ 2),
    );
    setState(() => _playing = true);
  }

  void _pause() {
    _timer?.cancel();
    _breath.stop();
    if (mounted) setState(() => _playing = false);
  }

  void _setPace(_Pace p) {
    setState(() => _pace = p);
    _save();
    if (_playing) _play();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: _bgBottom,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text(
          '99 NAMES OF ALLAH',
          style: TextStyle(letterSpacing: 2, fontSize: 16),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_bgTop, _bgBottom],
          ),
        ),
        child: SafeArea(
          child: !_loaded
              ? const Center(child: CircularProgressIndicator(color: _gold))
              : _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    final name = _names[_index];
    return Column(
      children: [
        const SizedBox(height: 56),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (_index + 1) / _names.length,
                  minHeight: 4,
                  color: _gold,
                  backgroundColor: Colors.white12,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${_index + 1} / ${_names.length}',
                style: const TextStyle(color: Colors.white60, fontSize: 13),
              ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final side = math.min(box.maxWidth - 24, box.maxHeight);
              return Center(child: _ring(side.clamp(240.0, 400.0).toDouble()));
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              Text(
                name.tr,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _gold,
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                name.en,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 8),
              AnimatedBuilder(
                animation: _breath,
                builder: (context, _) {
                  final text = !_playing
                      ? 'Say it in your heart'
                      : (_breath.status == AnimationStatus.reverse
                          ? 'Breathe out'
                          : 'Breathe in');
                  return Text(
                    text.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white38,
                      fontSize: 12,
                      letterSpacing: 2,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              iconSize: 36,
              color: Colors.white70,
              icon: const Icon(Icons.skip_previous_rounded),
              onPressed: () => _go(-1),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: _playing ? _pause : _play,
              child: Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: _gold,
                ),
                child: Icon(
                  _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: 38,
                  color: _bgBottom,
                ),
              ),
            ),
            const SizedBox(width: 12),
            IconButton(
              iconSize: 36,
              color: Colors.white70,
              icon: const Icon(Icons.skip_next_rounded),
              onPressed: () => _go(1),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final p in _Pace.values)
              ChoiceChip(
                label: Text('${p.label} · ${p.seconds}s'),
                selected: _pace == p,
                selectedColor: _gold,
                backgroundColor: Colors.white10,
                labelStyle: TextStyle(
                  color: _pace == p ? _bgBottom : Colors.white70,
                  fontSize: 12,
                ),
                side: BorderSide.none,
                onSelected: (_) => _setPace(p),
              ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _ring(double size) {
    final radius = size / 2 - 14;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // The rotating ring of names.
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: _spin),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeInOut,
            builder: (context, angle, child) =>
                Transform.rotate(angle: angle, child: child),
            child: SizedBox(
              width: size,
              height: size,
              child: Stack(
                children: [
                  for (int i = 0; i < _names.length; i++)
                    _ringLabel(i, size, radius),
                ],
              ),
            ),
          ),
          // Fixed marker at the top: the Name in focus.
          Positioned(
            top: 0,
            child: Container(width: 2, height: 8, color: _gold),
          ),
          // Breathing circle with the Arabic Name.
          AnimatedBuilder(
            animation: _breath,
            builder: (context, child) {
              final t = Curves.easeInOut.transform(_breath.value);
              return Transform.scale(scale: 0.9 + 0.1 * t, child: child);
            },
            child: Container(
              width: size * 0.56,
              height: size * 0.56,
              alignment: Alignment.center,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black26,
                border: Border.all(color: _gold.withOpacity(0.7), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: _gold.withOpacity(0.18),
                    blurRadius: 24,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _names[_index].ar,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                    color: _gold,
                    fontSize: 56,
                    height: 1.4,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ringLabel(int i, double size, double radius) {
    final a = i * _step - math.pi / 2;
    final cx = size / 2 + radius * math.cos(a);
    final cy = size / 2 + radius * math.sin(a);
    const w = 70.0;
    const h = 14.0;
    final current = i == _index;
    return Positioned(
      left: cx - w / 2,
      top: cy - h / 2,
      width: w,
      height: h,
      child: Transform.rotate(
        angle: a + math.pi / 2,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            _names[i].tr.toUpperCase(),
            style: TextStyle(
              fontSize: current ? 10 : 8,
              fontWeight: current ? FontWeight.bold : FontWeight.normal,
              color: current ? _gold : Colors.white38,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }
}