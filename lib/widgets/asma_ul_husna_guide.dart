import 'dart:async';
import '../pages/dalail_recitation.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_theme.dart';

/// One of the 99 Names.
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
  _Name('ٱلْمَجِيدُ', 'Al-Majīd', 'The Glorious'),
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
  _Name('ٱلْمَاجِدُ', 'Al-Mājid', 'The Noble'),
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
  _Name(
    'ذُو ٱلْجَلَالِ وَٱلْإِكْرَامِ',
    'Dhul-Jalali wal-Ikram',
    'Lord of Majesty and Generosity',
  ),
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

/// Guided recitation of the 99 Names: the Names turn around a ring one at a
/// time while a circle gently pulses. Tap or drag the ring to jump quickly to
/// any Name.
class AsmaUlHusnaGuide extends StatefulWidget {
  final DalailSession? audio;
  const AsmaUlHusnaGuide({super.key, this.audio});

  @override
  State<AsmaUlHusnaGuide> createState() => _AsmaUlHusnaGuideState();
}

class _AsmaUlHusnaGuideState extends State<AsmaUlHusnaGuide>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const String _prefIndex = 'asma_last_index';
  static const Duration _interval = Duration(milliseconds: 1410);

  static final double _step = 2 * math.pi / _names.length;

  late final AnimationController _breath;
  Timer? _timer;

  bool _loaded = false;
  bool _playing = false;
  bool _dragging = false;
  int _index = 0;
  double _spin = 0; // ring rotation in radians; keeps growing, never snaps back
  double _lastDragAngle = 0;

  NameTrack get _track => husnaTrack;
  DalailSession? get _audio => widget.audio;
  bool _inside = false;
  bool _gap = false;
  bool _picked = false;
  bool _wasSolo = false;
  bool _firstSync = true;
  int? _waiting;
  final _wheel = GlobalKey();
  void _sync() {
    final a = _audio;
    if (!mounted || !_loaded || a == null || _dragging || _waiting != null) {
      return;
    }
    if (_picked &&
        _inside &&
        a.activeNames == _track &&
        !a.player.playing &&
        _track.timeOf(_index) == null) {
      return;
    }
    final here = a.activeNames == _track;
    final playing = here && a.player.playing;
    final cursor = here ? _track.indexAt(a.absoluteMs) : -1;
    final gap = here && cursor < 0;
    final solo = a.solo == _track;
    if (here && (!_inside || _firstSync)) {
      _picked = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _wheel.currentContext;
        if (mounted && target != null && a.activeNames == _track) {
          Scrollable.ensureVisible(
            target,
            alignment: 0.45,
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOut,
          );
        }
      });
    }
    _firstSync = false;
    if (_inside == here &&
        _playing == playing &&
        _gap == gap &&
        _wasSolo == solo &&
        (cursor < 0 || cursor == _index)) {
      return;
    }
    if (playing && !_playing) {
      _breath.repeat(reverse: true, period: const Duration(seconds: 3));
    }
    if (!playing && _playing) {
      _breath.stop();
    }
    setState(() {
      _inside = here;
      _playing = playing;
      _gap = gap;
      _wasSolo = solo;
      if (cursor >= 0) {
        int delta = cursor - _index;
        if (delta > _names.length ~/ 2) {
          delta -= _names.length;
        }
        if (delta < -(_names.length ~/ 2)) {
          delta += _names.length;
        }
        _spin -= delta * _step;
        _index = cursor;
      }
    });
  }

  void _missing() {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(
        content: Text(
          'This name is in the written list but missing from this recording.',
        ),
        duration: Duration(seconds: 3),
      ),
    );
  }

  void _move(int step) {
    _go(step, haptic: true);
  }

  void _audioTap() {
    final a = _audio!;
    if (a.loading) {
      return;
    }
    if (_picked) {
      if (_track.timeOf(_index) == null) {
        _missing();
        return;
      }
      _picked = false;
      unawaited(a.listen(_track, index: _index));
    } else if (a.activeNames == _track) {
      unawaited(a.toggle());
    } else {
      unawaited(a.listen(_track));
    }
  }

  Future<void> _selected() async {
    final a = _audio;
    if (a == null) {
      return;
    }
    _picked = true;
    if (a.activeNames != _track) {
      return;
    }
    if (_track.timeOf(_index) == null) {
      _waiting = _index;
      await a.player.pause();
      if (!mounted) {
        return;
      }
      _missing();
      setState(() {
        _playing = false;
        _gap = false;
        _waiting = null;
      });
      _breath.stop();
      return;
    }
    final target = _index;
    _waiting = target;
    await a.jumpName(_track, target);
    if (!mounted || _waiting != target) {
      return;
    }
    _picked = false;
    _waiting = null;
    _sync();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _breath = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );
    _audio?.addListener(_sync);
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt(_prefIndex) ?? 0;
      _index = saved.clamp(0, _names.length - 1);
    } catch (_) {}
    _spin = -_index * _step;
    if (!mounted) return;
    setState(() => _loaded = true);
    _sync();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefIndex, _index);
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _playing) _pause();
  }

  @override
  void dispose() {
    _audio?.removeListener(_sync);
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _breath.dispose();
    super.dispose();
  }

  void _go(int delta, {bool haptic = false}) {
    if (!mounted) return;
    setState(() {
      _index = (_index + delta) % _names.length;
      if (_index < 0) _index += _names.length;
      _spin -= delta * _step;
    });
    if (haptic) HapticFeedback.selectionClick();
    _save();
    unawaited(_selected());
  }

  void _play() {
    if (_audio != null) {
      _audioTap();
      return;
    }
    _timer?.cancel();
    _timer = Timer.periodic(_interval, (_) => _go(1));
    _breath.repeat(reverse: true, period: const Duration(seconds: 3));
    setState(() => _playing = true);
  }

  void _pause() {
    if (_audio != null) {
      unawaited(_audio!.player.pause());
      return;
    }
    _timer?.cancel();
    _breath.stop();
    if (mounted) setState(() => _playing = false);
  }

  void _handleRingTap(TapUpDetails details, double size, double innerR) {
    final dx = details.localPosition.dx - size / 2;
    final dy = details.localPosition.dy - size / 2;
    final dist = math.sqrt(dx * dx + dy * dy);

    // Tapping the center circle toggles play/pause.
    if (dist < innerR) {
      if (_playing) {
        _pause();
      } else {
        _play();
      }
      return;
    }

    // Tapping the outer ring spins the tapped Name to the top marker.
    final tapAngle = math.atan2(dy, dx);
    final ringAngle = tapAngle - _spin;
    final rawIdx = ((ringAngle + math.pi / 2) / _step).round();
    final targetIdx = (rawIdx % _names.length + _names.length) % _names.length;

    int delta = targetIdx - _index;
    final half = _names.length ~/ 2;
    if (delta > half) delta -= _names.length;
    if (delta < -half) delta += _names.length;

    if (delta != 0) {
      _go(delta, haptic: true);
    }
  }

  void _handleDragStart(DragStartDetails details, double size) {
    if (_playing) _pause();
    final dx = details.localPosition.dx - size / 2;
    final dy = details.localPosition.dy - size / 2;
    _lastDragAngle = math.atan2(dy, dx);
    setState(() => _dragging = true);
  }

  void _handleDragUpdate(DragUpdateDetails details, double size) {
    final dx = details.localPosition.dx - size / 2;
    final dy = details.localPosition.dy - size / 2;
    final angle = math.atan2(dy, dx);
    var diff = angle - _lastDragAngle;
    if (diff > math.pi) diff -= 2 * math.pi;
    if (diff < -math.pi) diff += 2 * math.pi;
    _lastDragAngle = angle;

    final nextSpin = _spin + diff;
    final rawIdx = (-nextSpin / _step).round();
    final nextIdx = (rawIdx % _names.length + _names.length) % _names.length;
    final changed = nextIdx != _index;

    setState(() {
      _spin = nextSpin;
      _index = nextIdx;
    });
    if (changed) HapticFeedback.selectionClick();
  }

  void _handleDragEnd() {
    if (!_dragging) return;
    setState(() {
      _spin = (_spin / _step).round() * _step;
      _dragging = false;
    });
    _save();
    unawaited(_selected());
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? AppColors.darkText : AppColors.lightText;
    final sub = isDark ? AppColors.darkSubText : AppColors.lightSubText;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
        boxShadow: isDark
            ? AppShadows.cardShadowDark
            : AppShadows.cardShadowLight,
      ),
      child: !_loaded
          ? SizedBox(
              height: 220,
              child: Center(
                child: CircularProgressIndicator(color: AppColors.gold),
              ),
            )
          : _content(text, sub),
    );
  }

  Widget _content(Color text, Color sub) {
    final name = _names[_index];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ShaderMask(
          shaderCallback: (bounds) =>
              AppGradients.goldShimmer.createShader(bounds),
          child: const Text(
            'The Names of Allah',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _audio == null
              ? 'Tap or spin the ring to jump to any Name'
              : _gap
              ? 'Recitation in progress'
              : 'Tap the centre to listen • Spin to choose a name',
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: 'Nunito', fontSize: 13, color: sub),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (_index + 1) / _names.length,
            minHeight: 4,
            color: AppColors.gold,
            backgroundColor: AppColors.gold.withValues(alpha: 0.15),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${_index + 1} / ${_names.length}',
          style: TextStyle(fontFamily: 'Nunito', fontSize: 12, color: sub),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          key: _wheel,
          builder: (context, box) {
            final side = math.min(box.maxWidth, 340.0);
            return _ring(side, text, sub);
          },
        ),
        const SizedBox(height: 10),
        Text(
          _gap ? '…' : name.tr,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.gold,
          ),
        ),
        Text(
          _gap ? '' : name.en,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: 15,
            fontStyle: FontStyle.italic,
            color: text,
          ),
        ),
        if (_audio != null)
          Text(
            'Names 47–48 were reconstructed from this recitation.',
            textAlign: TextAlign.center,
            style: TextStyle(color: sub, fontSize: 12),
          ),
        if (_audio != null && _inside && !_wasSolo)
          TextButton(
            onPressed: () {
              unawaited(_audio!.listen(_track));
            },
            child: const Text('Listen to these names only'),
          ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              iconSize: 32,
              color: text,
              icon: const Icon(Icons.skip_previous_rounded),
              onPressed: () => _move(-1),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: _playing ? _pause : _play,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppGradients.goldShimmer,
                ),
                child: Icon(
                  _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: 34,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 10),
            IconButton(
              iconSize: 32,
              color: text,
              icon: const Icon(Icons.skip_next_rounded),
              onPressed: () => _move(1),
            ),
          ],
        ),
      ],
    );
  }

  Widget _ring(double size, Color text, Color sub) {
    final outerR = size / 2 - 4;
    final innerR = size * 0.29;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (details) => _handleRingTap(details, size, innerR),
      onPanStart: (details) => _handleDragStart(details, size),
      onPanUpdate: (details) => _handleDragUpdate(details, size),
      onPanEnd: (_) => _handleDragEnd(),
      onPanCancel: _handleDragEnd,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // The turning ring of Names, written outward from the centre.
            TweenAnimationBuilder<double>(
              tween: Tween<double>(end: _spin),
              duration: _dragging
                  ? Duration.zero
                  : const Duration(milliseconds: 350),
              curve: Curves.easeInOut,
              builder: (context, angle, child) =>
                  Transform.rotate(angle: angle, child: child),
              child: SizedBox(
                width: size,
                height: size,
                child: Stack(
                  children: [
                    for (int i = 0; i < _names.length; i++)
                      _ringLabel(i, size, innerR, outerR, sub),
                  ],
                ),
              ),
            ),
            // Fixed marker at the top: the Name in focus.
            Positioned(
              top: 0,
              child: Container(
                width: 2.5,
                height: 7,
                decoration: BoxDecoration(
                  color: AppColors.gold,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            // Gently pulsing circle with the Arabic Name.
            AnimatedBuilder(
              animation: _breath,
              builder: (context, child) {
                final t = Curves.easeInOut.transform(_breath.value);
                return Transform.scale(scale: 0.94 + 0.06 * t, child: child);
              },
              child: Container(
                width: innerR * 2 - 8,
                height: innerR * 2 - 8,
                alignment: Alignment.center,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.gold.withValues(alpha: 0.10),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.7),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _gap ? '…' : _names[_index].ar,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontFamily: 'alKitab',
                            fontSize: 44,
                            height: 1.5,
                            color: text,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      '\uFDFB',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: 'alKitab',
                        fontSize: 20,
                        color: sub,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ringLabel(
    int i,
    double size,
    double innerR,
    double outerR,
    Color sub,
  ) {
    final a = i * _step - math.pi / 2;
    final midR = (innerR + outerR) / 2;
    final cx = size / 2 + midR * math.cos(a);
    final cy = size / 2 + midR * math.sin(a);
    final w = outerR - innerR - 4;
    const h = 10.0;
    final current = i == _index;
    return Positioned(
      left: cx - w / 2,
      top: cy - h / 2,
      width: w,
      height: h,
      child: Transform.rotate(
        angle: a,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            _names[i].tr.toUpperCase(),
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: current ? 9 : 7.5,
              fontWeight: current ? FontWeight.w800 : FontWeight.w500,
              letterSpacing: 0.3,
              color: current ? AppColors.gold : sub.withValues(alpha: 0.8),
            ),
          ),
        ),
      ),
    );
  }
}
