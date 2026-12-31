import 'dart:async';
import '../pages/dalail_recitation.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_theme.dart';

/// One of the 201 names of the Prophet ﷺ from Dala'il al-Khayrat.
class _ProphetName {
  final String ar;
  final String tr;
  const _ProphetName(this.ar, this.tr);
}

const List<_ProphetName> _names = [
  _ProphetName('مُحَمَّدٌ', 'Muḥammadun'),
  _ProphetName('أَحْمَدُ', 'Aḥmad'),
  _ProphetName('حَامِدٌ', 'Ḥāmid'),
  _ProphetName('مَحْمُودٌ', 'Maḥmūd'),
  _ProphetName('أَحِيدٌ', 'Aḥīd'),
  _ProphetName('وَحِيدٌ', 'Waḥīd'),
  _ProphetName('مَاحٍ', 'Māḥ'),
  _ProphetName('حَاشِرٌ', 'Ḥāshir'),
  _ProphetName('عَاقِبٌ', '‘Āqib'),
  _ProphetName('طَهَ', 'Ṭāha'),
  _ProphetName('يَس', 'Yāsīn'),
  _ProphetName('طَاهِرٌ', 'Ṭāhir'),
  _ProphetName('مُطَهَّرٌ', 'Muṭahhar'),
  _ProphetName('طَيِّبٌ', 'Ṭayyib'),
  _ProphetName('سَيِّدٌ', 'Sayyid'),
  _ProphetName('رَسُولٌ', 'Rasūl'),
  _ProphetName('نَبِيٌّ', 'Nabiyy'),
  _ProphetName('رَسُولُ الرَّحْمَةِ', 'Rasūlur Raḥmah'),
  _ProphetName('قَيِّمٌ', 'Qayyim'),
  _ProphetName('جَامِعٌ', 'Jāmi‘'),
  _ProphetName('مُقْتَفٍ', 'Muqtafī'),
  _ProphetName('مُقَفًّى', 'Muqaffā'),
  _ProphetName('رَسُولُ الْمَلَاحِمِ', 'Rasūlul Malāḥim'),
  _ProphetName('رَسُولُ الرَّاحَةِ', 'Rasūlur Rāḥah'),
  _ProphetName('كَامِلٌ', 'Kāmil'),
  _ProphetName('إِكْلِيلٌ', 'Iklīl'),
  _ProphetName('مُدَّثِّرٌ', 'Muddaththir'),
  _ProphetName('مُزَّمِّلٌ', 'Muzzammil'),
  _ProphetName('عَبْدُ اللَّهِ', '‘Abdullāh'),
  _ProphetName('حَبِيبُ اللَّهِ', 'Ḥabībullāh'),
  _ProphetName('صَفِيُّ اللَّهِ', 'Ṣafiyyullāh'),
  _ProphetName('نَجِيُّ اللَّهِ', 'Najiyyullāh'),
  _ProphetName('كَلِيمُ اللَّهِ', 'Kalīmullāh'),
  _ProphetName('خَاتَمُ الْأَنْبِيَاءِ', 'Khātamul Anbiyā’'),
  _ProphetName('خَاتَمُ الرُّسُلِ', 'Khātamur Rusul'),
  _ProphetName('مُحْيٍ', 'Muḥyī'),
  _ProphetName('مُنَجٍّ', 'Munajjī'),
  _ProphetName('مُذَكِّرٌ', 'Mudhakkir'),
  _ProphetName('نَاصِرٌ', 'Nāṣir'),
  _ProphetName('مَنْصُورٌ', 'Manṣūr'),
  _ProphetName('نَبِيُّ الرَّحْمَةِ', 'Nabiyyur Raḥmah'),
  _ProphetName('نَبِيُّ التَّوْبَةِ', 'Nabiyyut Tawbah'),
  _ProphetName('حَرِيصٌ عَلَيْكُمْ', 'Ḥarīṣun ‘Alaykum'),
  _ProphetName('مَعْلُومٌ', 'Ma‘lūm'),
  _ProphetName('شَهِيرٌ', 'Shahīr'),
  _ProphetName('شَاهِدٌ', 'Shāhid'),
  _ProphetName('شَهِيدٌ', 'Shahīd'),
  _ProphetName('مَشْهُودٌ', 'Mashhūd'),
  _ProphetName('بَشِيرٌ', 'Bashīr'),
  _ProphetName('مُبَشِّرٌ', 'Mubashshir'),
  _ProphetName('نَذِيرٌ', 'Nadhīr'),
  _ProphetName('مُنْذِرٌ', 'Mundhir'),
  _ProphetName('نُورٌ', 'Nūr'),
  _ProphetName('سِرَاجٌ', 'Sirāj'),
  _ProphetName('مِصْبَاحٌ', 'Miṣbāḥ'),
  _ProphetName('هُدًى', 'Hudā'),
  _ProphetName('مَهْدِيٌّ', 'Mahdiyy'),
  _ProphetName('مُنِيرٌ', 'Munīr'),
  _ProphetName('دَاعٍ', 'Dā‘ī'),
  _ProphetName('مَدْعُوٌّ', 'Mad‘uww'),
  _ProphetName('مُجِيبٌ', 'Mujīb'),
  _ProphetName('مُجَابٌ', 'Mujāb'),
  _ProphetName('حَفِيٌّ', 'Ḥafiyy'),
  _ProphetName('عَفُوٌّ', '‘Afuww'),
  _ProphetName('وَلِيٌّ', 'Waliyy'),
  _ProphetName('حَقٌّ', 'Ḥaqq'),
  _ProphetName('قَوِيٌّ', 'Qawiyy'),
  _ProphetName('أَمِينٌ', 'Amīn'),
  _ProphetName('مَأْمُونٌ', 'Ma’mūn'),
  _ProphetName('كَرِيمٌ', 'Karīm'),
  _ProphetName('مُكَرَّمٌ', 'Mukarram'),
  _ProphetName('مَكِينٌ', 'Makīn'),
  _ProphetName('مَتِينٌ', 'Matīn'),
  _ProphetName('مُبِينٌ', 'Mubīn'),
  _ProphetName('مُؤَمِّلٌ', 'Mu’ammil'),
  _ProphetName('وَصُولٌ', 'Waṣūl'),
  _ProphetName('ذُو قُوَّةٍ', 'Dhū Quwwah'),
  _ProphetName('ذُو حُرْمَةٍ', 'Dhū Ḥurmah'),
  _ProphetName('ذُو مَكَانَةٍ', 'Dhū Makānah'),
  _ProphetName('ذُو عِزٍّ', 'Dhū ‘Izz'),
  _ProphetName('ذُو فَضْلٍ', 'Dhū Faḍl'),
  _ProphetName('مُطَاعٌ', 'Muṭā‘'),
  _ProphetName('مُطِيعٌ', 'Muṭī‘'),
  _ProphetName('قَدَمُ صِدْقٍ', 'Qadamu Ṣidq'),
  _ProphetName('رَحْمَةٌ', 'Raḥmah'),
  _ProphetName('بُشْرَى', 'Bushrā'),
  _ProphetName('غَوْثٌ', 'Ghawth'),
  _ProphetName('غَيْثٌ', 'Ghayth'),
  _ProphetName('غِيَاثٌ', 'Ghiyāth'),
  _ProphetName('نِعْمَةُ اللَّهِ', 'Ni‘matullāh'),
  _ProphetName('هَدِيَّةُ اللَّهِ', 'Hadiyyatullāh'),
  _ProphetName('عُرْوَةٌ وُثْقَى', '‘Urwatun Wuthqā'),
  _ProphetName('صِرَاطُ اللَّهِ', 'Ṣirāṭullāh'),
  _ProphetName('صِرَاطٌ مُسْتَقِيمٌ', 'Ṣirāṭun Mustaqīm'),
  _ProphetName('ذِكْرُ اللَّهِ', 'Dhikrullāh'),
  _ProphetName('سَيْفُ اللَّهِ', 'Sayfullāh'),
  _ProphetName('حِزْبُ اللَّهِ', 'Ḥizbullāh'),
  _ProphetName('النَّجْمُ الثَّاقِبُ', 'An-Najmuth Thāqib'),
  _ProphetName('مُصْطَفًى', 'Muṣṭafā'),
  _ProphetName('مُجْتَبًى', 'Mujtabā'),
  _ProphetName('مُنْتَقًى', 'Muntaqā'),
  _ProphetName('أُمِّيٌّ', 'Ummiyy'),
  _ProphetName('مُخْتَارٌ', 'Mukhtār'),
  _ProphetName('أَجِيرٌ', 'Ajīr'),
  _ProphetName('جَبَّارٌ', 'Jabbār'),
  _ProphetName('أَبُو الْقَاسِمِ', 'Abul Qāsim'),
  _ProphetName('أَبُو الطَّاهِرِ', 'Abuṭ Ṭāhir'),
  _ProphetName('أَبُو الطَّيِّبِ', 'Abuṭ Ṭayyib'),
  _ProphetName('أَبُو إِبْرَاهِيمَ', 'Abū Ibrāhīm'),
  _ProphetName('مُشَفَّعٌ', 'Mushaffa‘'),
  _ProphetName('شَفِيعٌ', 'Shafī‘'),
  _ProphetName('صَالِحٌ', 'Ṣāliḥ'),
  _ProphetName('مُصْلِحٌ', 'Muṣliḥ'),
  _ProphetName('مُهَيْمِنٌ', 'Muhaymin'),
  _ProphetName('صَادِقٌ', 'Ṣādiq'),
  _ProphetName('مُصَدِّقٌ', 'Muṣaddiq'),
  _ProphetName('صِدْقٌ', 'Ṣidq'),
  _ProphetName('سَيِّدُ الْمُرْسَلِينَ', 'Sayyidul Mursalīn'),
  _ProphetName('إِمَامُ الْمُتَّقِينَ', 'Imāmul Muttaqīn'),
  _ProphetName(
    'قَائِدُ الْغُرِّ الْمُحَجَّلِينَ',
    'Qā’idul Ghurril Muḥajjalīn',
  ),
  _ProphetName('خَلِيلُ الرَّحْمَٰنِ', 'Khalīlur Raḥmān'),
  _ProphetName('بَرٌّ', 'Barr'),
  _ProphetName('مَبَرٌّ', 'Mabarr'),
  _ProphetName('وَجِيهٌ', 'Wajīh'),
  _ProphetName('نَصِيحٌ', 'Naṣīḥ'),
  _ProphetName('نَاصِحٌ', 'Nāṣiḥ'),
  _ProphetName('وَكِيلٌ', 'Wakīl'),
  _ProphetName('مُتَوَكِّلٌ', 'Mutawakkil'),
  _ProphetName('كَفِيلٌ', 'Kafīl'),
  _ProphetName('شَفِيقٌ', 'Shafīq'),
  _ProphetName('مُقِيمُ السُّنَّةِ', 'Muqīmus Sunnah'),
  _ProphetName('مُقَدَّسٌ', 'Muqaddas'),
  _ProphetName('رُوحُ الْقُدُسِ', 'Rūḥul Qudus'),
  _ProphetName('رُوحُ الْحَقِّ', 'Rūḥul Ḥaqq'),
  _ProphetName('رُوحُ الْقِسْطِ', 'Rūḥul Qisṭ'),
  _ProphetName('كَافٍ', 'Kāfī'),
  _ProphetName('مُكْتَفٍ', 'Muktafī'),
  _ProphetName('بَالِغٌ', 'Bāligh'),
  _ProphetName('مُبَلِّغٌ', 'Muballigh'),
  _ProphetName('شَافٍ', 'Shāfī'),
  _ProphetName('وَاصِلٌ', 'Wāṣil'),
  _ProphetName('مَوْصُولٌ', 'Mawṣūl'),
  _ProphetName('سَابِقٌ', 'Sābiq'),
  _ProphetName('سَائِقٌ', 'Sā’iq'),
  _ProphetName('هَادٍ', 'Hādī'),
  _ProphetName('مُهْدٍ', 'Muhdī'),
  _ProphetName('مُقَدَّمٌ', 'Muqaddam'),
  _ProphetName('عَزِيزٌ', '‘Azīz'),
  _ProphetName('فَاضِلٌ', 'Fāḍil'),
  _ProphetName('مُفَضَّلٌ', 'Mufaḍḍal'),
  _ProphetName('فَاتِحٌ', 'Fātiḥ'),
  _ProphetName('مِفْتَاحٌ', 'Miftāḥ'),
  _ProphetName('مِفْتَاحُ الرَّحْمَةِ', 'Miftāḥur Raḥmah'),
  _ProphetName('مِفْتَاحُ الْجَنَّةِ', 'Miftāḥul Jannah'),
  _ProphetName('عَلَمُ الْإِيمَانِ', '‘Alamul Īmān'),
  _ProphetName('عَلَمُ الْيَقِينِ', '‘Alamul Yaqīn'),
  _ProphetName('دَلِيلُ الْخَيْرَاتِ', 'Dalīlul Khayrāt'),
  _ProphetName('مُصَحِّحُ الْحَسَنَاتِ', 'Muṣaḥḥiḥul Ḥasanāt'),
  _ProphetName('مُقِيلُ الْعَثَرَاتِ', 'Muqīlul ‘Atharāt'),
  _ProphetName('صَفُوحٌ عَنِ الزَّلَّاتِ', 'Ṣafūḥun ‘Aniz Zallāt'),
  _ProphetName('صَاحِبُ الشَّفَاعَةِ', 'Ṣāḥibush Shafā‘ah'),
  _ProphetName('صَاحِبُ الْمَقَامِ', 'Ṣāḥibul Maqām'),
  _ProphetName('صَاحِبُ الْقَدَمِ', 'Ṣāḥibul Qadam'),
  _ProphetName('مَخْصُوصٌ بِالْعِزِّ', 'Makhṣūṣun bil-‘Izz'),
  _ProphetName('مَخْصُوصٌ بِالْمَجْدِ', 'Makhṣūṣun bil-Majd'),
  _ProphetName('مَخْصُوصٌ بِالشَّرَفِ', 'Makhṣūṣun bish-Sharaf'),
  _ProphetName('صَاحِبُ الْوَسِيلَةِ', 'Ṣāḥibul Wasīlah'),
  _ProphetName('صَاحِبُ السَّيْفِ', 'Ṣāḥibus Sayf'),
  _ProphetName('صَاحِبُ الْفَضِيلَةِ', 'Ṣāḥibul Faḍīlah'),
  _ProphetName('صَاحِبُ الْإِزَارِ', 'Ṣāḥibul Izār'),
  _ProphetName('صَاحِبُ الْحُجَّةِ', 'Ṣāḥibul Ḥujjah'),
  _ProphetName('صَاحِبُ السُّلْطَانِ', 'Ṣāḥibus Sulṭān'),
  _ProphetName('صَاحِبُ الرِّدَاءِ', 'Ṣāḥibur Ridā’'),
  _ProphetName('صَاحِبُ الدَّرَجَةِ الرَّفِيعَةِ', 'Ṣāḥibud Darajatir Rafī‘ah'),
  _ProphetName('صَاحِبُ التَّاجِ', 'Ṣāḥibut Tāj'),
  _ProphetName('صَاحِبُ الْمِغْفَرِ', 'Ṣāḥibul Mighfar'),
  _ProphetName('صَاحِبُ اللِّوَاءِ', 'Ṣāḥibul Liwā’'),
  _ProphetName('صَاحِبُ الْمِعْرَاجِ', 'Ṣāḥibul Mi‘rāj'),
  _ProphetName('صَاحِبُ الْقَضِيبِ', 'Ṣāḥibul Qaḍīb'),
  _ProphetName('صَاحِبُ الْبُرَاقِ', 'Ṣāḥibul Burāq'),
  _ProphetName('صَاحِبُ الْخَاتَمِ', 'Ṣāḥibul Khātam'),
  _ProphetName('صَاحِبُ الْعَلَامَةِ', 'Ṣāḥibul ‘Alāmah'),
  _ProphetName('صَاحِبُ الْبُرْهَانِ', 'Ṣāḥibul Burhān'),
  _ProphetName('صَاحِبُ الْبَيَانِ', 'Ṣāḥibul Bayān'),
  _ProphetName('فَصِيحُ اللِّسَانِ', 'Faṣīḥul Lisān'),
  _ProphetName('مُطَهَّرُ الْجَنَانِ', 'Muṭahharul Janān'),
  _ProphetName('رَءُوفٌ', 'Ra’ūf'),
  _ProphetName('رَحِيمٌ', 'Raḥīm'),
  _ProphetName('أُذُنُ خَيْرٍ', 'Udhunu Khayr'),
  _ProphetName('صَحِيحُ الْإِسْلَامِ', 'Ṣaḥīḥul Islām'),
  _ProphetName('سَيِّدُ الْكَوْنَيْنِ', 'Sayyidul Kawnayn'),
  _ProphetName('عَيْنُ النَّعِيمِ', '‘Aynun Na‘īm'),
  _ProphetName('عَيْنُ الْغُرِّ', '‘Aynul Ghurr'),
  _ProphetName('سَعْدُ اللَّهِ', 'Sa‘dullāh'),
  _ProphetName('سَعْدُ الْخَلْقِ', 'Sa‘dul Khalq'),
  _ProphetName('خَطِيبُ الْأُمَمِ', 'Khaṭībul Umam'),
  _ProphetName('عَلَمُ الْهُدَى', '‘Alamul Hudā'),
  _ProphetName('كَاشِفُ الْكُرَبِ', 'Kāshiful Kurab'),
  _ProphetName('رَافِعُ الرُّتَبِ', 'Rāfi‘ur Rutab'),
  _ProphetName('عِزُّ الْعَرَبِ', '‘Izzul ‘Arab'),
  _ProphetName('صَاحِبُ الْفَرَجِ', 'Ṣāḥibul Faraj'),
];

/// Guided recitation of the 201 names of the Prophet ﷺ: the Roman Names
/// turn around a ring one at a time while the Arabic Name + ﷺ pulses inside.
class AsmaAnNabiGuide extends StatefulWidget {
  final DalailSession? audio;
  final String? closingLine;

  const AsmaAnNabiGuide({super.key, this.audio, this.closingLine});

  @override
  State<AsmaAnNabiGuide> createState() => _AsmaAnNabiGuideState();
}

class _AsmaAnNabiGuideState extends State<AsmaAnNabiGuide>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const String _prefIndex = 'asma_nabi_last_index_v2';

  // Preserve bookmarks from the original 199-card edition.
  static int _oldIndex(int i) {
    if (i == 20) return 21;
    if (i == 21) return 20;
    if (i >= 186) return i + 2;
    if (i >= 178) return i + 1;
    return i;
  }

  static const Duration _interval = Duration(milliseconds: 1410);

  static final double _step = 2 * math.pi / _names.length;

  late final AnimationController _breath;
  Timer? _timer;

  bool _loaded = false;
  bool _playing = false;
  bool _dragging = false;
  int _index = 0;
  double _spin = 0;
  double _lastDragAngle = 0;

  NameTrack get _track => nabiTrack;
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

  void _move(int step) => _go(step, haptic: true);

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
      final saved =
          prefs.getInt(_prefIndex) ??
          _oldIndex(prefs.getInt('asma_nabi_last_index') ?? 0);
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

    if (dist < innerR) {
      if (_playing) {
        _pause();
      } else {
        _play();
      }
      return;
    }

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
          ? const SizedBox(
              height: 220,
              child: Center(
                child: CircularProgressIndicator(color: AppColors.gold),
              ),
            )
          : _content(text, sub),
    );
  }

  Widget _content(Color text, Color sub) {
    final current = _names[_index];
    final closing = widget.closingLine?.trim().isNotEmpty == true
        ? widget.closingLine!.trim()
        : "Salla Llahu a'layhi wa 'alā 'ālihi wa ṣaḥbihi wa sallam";

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ShaderMask(
          shaderCallback: (bounds) =>
              AppGradients.goldShimmer.createShader(bounds),
          child: const Text(
            'The Names of The Prophet',
            textAlign: TextAlign.center,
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
            return _ring(side, current, text, sub);
          },
        ),
        const SizedBox(height: 10),
        Text(
          _gap ? '…' : current.tr,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.gold,
          ),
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
        const SizedBox(height: 10),
        Divider(color: AppColors.gold.withValues(alpha: 0.25), height: 1),
        const SizedBox(height: 10),
        Text(
          closing,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Nunito',
            fontSize: 14,
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w600,
            color: AppColors.gold,
          ),
        ),
      ],
    );
  }

  Widget _ring(double size, _ProphetName current, Color text, Color sub) {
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
            // Turning ring of all 201 Roman names radiating outward.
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
            // Gently pulsing circle with the Arabic Name + ﷺ.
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
                          _gap ? '…' : current.ar,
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
                      '\uFDFA',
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
    const h = 6.0;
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
              fontSize: current ? 7.5 : 6.0,
              fontWeight: current ? FontWeight.w800 : FontWeight.w500,
              letterSpacing: 0.2,
              color: current ? AppColors.gold : sub.withValues(alpha: 0.8),
            ),
          ),
        ),
      ),
    );
  }
}
