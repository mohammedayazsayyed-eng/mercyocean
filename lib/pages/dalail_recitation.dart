import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _first = 'app-first-part-monday';
const _last = 'app-monday-last-part-dalail-al-khayrat';
const _days = <String, String>{
  _first: 'monday-first',
  _last: 'monday-last',
  'app-tuesday-dalail-al-khayrat': 'tuesday',
  'app-wednesday-dalail-al-khayrat': 'wednesday',
  'app-thursday-dalail-al-khayrat': 'thursday',
  'app-friday-dalail-al-khayrat': 'friday',
  'app-saturday-dalail-al-khayrat': 'saturday',
  'app-sunday-dalail-al-khayrat': 'sunday',
};

class DalailSession extends ChangeNotifier {
  final String name;
  final AudioPlayer player = AudioPlayer();

  static const speeds = [0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
  static const pref = 'mercy.dalail.speed.1';
  bool ready = false, loading = false, failed = false, closed = false;
  double speed = 1;
  int _revision = 0;
  Timer? _timer;
  late final StreamSubscription<PlayerState> _state;
  late final StreamSubscription<PlayerException> _errors;
  static DalailSession? forPage(String slug) {
    final name = _days[slug];
    if (name == null) {
      return null;
    }
    return DalailSession._(name);
  }

  DalailSession._(this.name) {
    _state = player.playerStateStream.listen((_) => _refresh());
    _errors = player.errorStream.listen((_) {
      _fail();
    });
    _timer = Timer.periodic(
      Duration(
        milliseconds: (name == 'monday-first' || name == 'friday') ? 100 : 200,
      ),
      (_) {
        if (player.playing && !done) {
          _refresh();
        }
      },
    );
    unawaited(_restoreSpeed());
  }
  bool get done => player.processingState == ProcessingState.completed;
  int get length => player.duration?.inMilliseconds ?? 0;
  int get elapsed => done ? length : player.position.inMilliseconds;
  void _refresh() {
    if (!closed) {
      notifyListeners();
    }
  }

  Future<void> _restoreSpeed() async {
    try {
      final v = (await SharedPreferences.getInstance()).getDouble(pref);
      if (!closed && _revision == 0 && v != null && speeds.contains(v)) {
        speed = v;
        await player.setSpeed(v);
        _refresh();
      }
    } catch (_) {
      /* Keep the default if preferences are unavailable. */
    }
  }

  Future<void> changeSpeed(double value) async {
    _revision++;
    try {
      await player.setSpeed(value);
      if (closed) {
        return;
      }
      speed = value;
      _refresh();
      try {
        await (await SharedPreferences.getInstance()).setDouble(pref, value);
      } catch (_) {
        /* Session only. */
      }
    } catch (_) {
      _refresh();
    }
  }

  void _fail() {
    if (closed) {
      return;
    }
    loading = false;
    ready = false;
    failed = true;
    _refresh();
  }

  NameTrack? solo;
  int _resumeMonday = 0;
  int get _shift => name == 'friday' ? 54480 : 0;
  int get absoluteMs => (solo?.start ?? _shift) + elapsed;
  NameTrack? get activeNames {
    if ((name != 'monday-first' && name != 'friday') || !ready || done) {
      return null;
    }
    final position = absoluteMs;
    for (final track in [husnaTrack, if (name == 'monday-first') nabiTrack]) {
      if (track == husnaTrack && solo == null) {
        if (position >= 132490 && position < 556650) {
          return track;
        }
      } else if (position >= track.start && position < track.end) {
        return track;
      }
    }
    return null;
  }

  Future<void> _loadMode(NameTrack? target, int at, bool autoplay) async {
    if (loading || closed) {
      return;
    }
    if (solo == null && ready && target != null) {
      _resumeMonday = elapsed;
    }
    loading = true;
    failed = false;
    ready = false;
    _refresh();
    try {
      await player.pause();
      if (closed) {
        return;
      }
      solo = target;
      final recording = target == _completion ? 'sunday' : name;
      final asset = AudioSource.asset('assets/audio/dalail-$recording.m4a');
      final AudioSource source = target == null
          ? asset
          : ClippingAudioSource(
              child: asset,
              start: Duration(milliseconds: target.start - _shift),
              end: Duration(milliseconds: target.end - _shift),
            );
      await player.setAudioSource(
        source,
        initialPosition: Duration(milliseconds: at),
      );
      if (closed) {
        return;
      }
      await player.setSpeed(speed);
      if (closed) {
        return;
      }
      ready = true;
      loading = false;
      _refresh();
      if (autoplay) {
        await player.play();
      }
    } catch (_) {
      _fail();
    }
  }

  Future<void> listen(NameTrack track, {int? index}) async {
    if (loading || closed) {
      return;
    }
    final at = index == null ? track.start : track.timeOf(index);
    if (at == null) {
      return;
    }
    if (solo == track && ready) {
      await seek(at - track.start);
      if (!closed && !player.playing) {
        await player.play();
      }
    } else {
      await _loadMode(track, at - track.start, true);
    }
  }

  Future<void> backToMonday() => _loadMode(null, _resumeMonday, false);
  Future<void> jumpName(NameTrack track, int index) async {
    final time = track.timeOf(index);
    if (time != null && ready && (activeNames == track || solo == track)) {
      await seek(time - (solo?.start ?? _shift));
    }
  }

  Future<void> toggle() async {
    if (loading || closed) {
      return;
    }
    try {
      if (!ready) {
        await _loadMode(solo, 0, true);
        return;
      }
      if (done) {
        await player.seek(Duration.zero);
      } else if (player.playing) {
        await player.pause();
        return;
      }
      if (!closed) {
        await player.play();
      }
    } catch (_) {
      _fail();
    }
  }

  Future<void> seek(int ms) async {
    if (!ready || closed) {
      return;
    }
    try {
      await player.seek(Duration(milliseconds: ms.clamp(0, length).toInt()));
      _refresh();
    } catch (_) {
      _fail();
    }
  }

  Future<void> playFrom(int ms, String slug) async {
    if (loading || closed) {
      return;
    }

    final mode = name == 'monday-last' && slug == 'app-dua-of-completion'
        ? _completion
        : null;
    ms -= mode?.start ?? 0;
    if (!ready || solo != mode) {
      await _loadMode(mode, ms, true);
      return;
    }
    try {
      await player.seek(Duration(milliseconds: ms));
      if (closed) {
        return;
      }
      _refresh();
      if (!player.playing) {
        await player.play();
      }
    } catch (_) {
      _fail();
    }
  }

  String get hint {
    if (name == 'monday-last' && elapsed >= 722000) {
      return 'End of recorded passage';
    }
    return 'Tap a line to listen from there';
  }

  @override
  void dispose() {
    closed = true;
    _timer?.cancel();
    unawaited(_state.cancel());
    unawaited(_errors.cancel());
    unawaited(player.dispose());
    super.dispose();
  }
}

class DalailControls extends StatefulWidget {
  final DalailSession session;
  const DalailControls({super.key, required this.session});
  @override
  State<DalailControls> createState() => _DalailControlsState();
}

class _DalailControlsState extends State<DalailControls> {
  double? drag;
  String clock(int ms) {
    final s = ms ~/ 1000;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, "0")}';
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.session;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? const Color(0xffebcd82) : const Color(0xff785313);
    return ListenableBuilder(
      listenable: a,
      builder: (context, child) {
        final max = a.length > 0 ? a.length.toDouble() : 1.0;
        final pos = (drag ?? a.elapsed.toDouble()).clamp(0.0, max).toDouble();
        final playing = a.player.playing && !a.done;
        return Material(
          color: dark ? const Color(0xff27231c) : const Color(0xfffffaf0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Divider(height: 1, color: ink.withValues(alpha: 0.26)),
              if (a.solo != null)
                Row(
                  children: [
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        a.solo!.label,
                        style: TextStyle(
                          color: ink,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: a.loading ? null : a.backToMonday,
                      child: Text(
                        a.name == 'friday'
                            ? 'Back to Friday'
                            : 'Back to Monday',
                      ),
                    ),
                  ],
                ),
              if (a.ready && a.solo == null && a.activeNames == null)
                Text(
                  a.hint,
                  style: TextStyle(fontSize: 12, color: ink),
                  textAlign: TextAlign.center,
                ),
              if (a.ready)
                Row(
                  children: [
                    const SizedBox(width: 12),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 3,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 6,
                          ),
                          overlayShape: const RoundSliderOverlayShape(
                            overlayRadius: 15,
                          ),
                        ),
                        child: Slider(
                          activeColor: ink,
                          value: pos,
                          max: max,
                          semanticFormatterCallback: (v) => clock(v.round()),
                          onChanged: (v) => setState(() => drag = v),
                          onChangeEnd: (v) async {
                            await a.seek(v.round());
                            if (mounted) {
                              setState(() => drag = null);
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                ),
              Row(
                children: [
                  IconButton(
                    color: ink,
                    tooltip: a.failed
                        ? 'Retry'
                        : a.done
                        ? 'Replay'
                        : playing
                        ? 'Pause'
                        : 'Play recitation',
                    onPressed: a.loading ? null : a.toggle,
                    icon: a.loading
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            a.failed
                                ? Icons.refresh
                                : a.done
                                ? Icons.replay
                                : playing
                                ? Icons.pause_circle
                                : Icons.play_circle,
                            size: 33,
                          ),
                  ),
                  if (!a.ready)
                    Expanded(
                      child: TextButton(
                        onPressed: a.loading ? null : a.toggle,
                        child: Text(
                          a.failed
                              ? 'Audio unavailable · Retry'
                              : a.loading
                              ? 'Loading…'
                              : 'Play or tap a line',
                          style: TextStyle(color: ink),
                        ),
                      ),
                    )
                  else ...[
                    IconButton(
                      tooltip: 'Back 10 seconds',
                      icon: const Icon(Icons.replay_10),
                      onPressed: () => a.seek(a.elapsed - 10000),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          clock(pos.toInt()) + ' / ' + clock(a.length),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Forward 10 seconds',
                      icon: const Icon(Icons.forward_10),
                      onPressed: () => a.seek(a.elapsed + 10000),
                    ),
                  ],
                  PopupMenuButton<double>(
                    tooltip: 'Playback speed',
                    initialValue: a.speed,
                    onSelected: a.changeSpeed,
                    itemBuilder: (_) => [
                      for (final v in DalailSession.speeds)
                        PopupMenuItem(value: v, child: Text('$v×')),
                    ],
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: 48,
                        minWidth: 54,
                      ),
                      child: Center(
                        child: Text(
                          '${a.speed}×',
                          style: TextStyle(
                            color: ink,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// The guide tracks rendered words between chapter cues. It never changes the HTML.
class DalailGuide extends StatefulWidget {
  final DalailSession session;
  final String slug;
  final Widget child;
  final bool arabic;
  final double scale;
  const DalailGuide({
    super.key,
    required this.session,
    required this.slug,
    required this.child,
    required this.arabic,
    required this.scale,
  });
  @override
  State<DalailGuide> createState() => _DalailGuideState();
}

class _DalailGuideState extends State<DalailGuide> {
  final _body = GlobalKey();
  final _band = ValueNotifier<Rect?>(null);
  final _words = <(RenderParagraph, int, int, int)>[];
  final _letters = RegExp(r'[A-Za-zÀ-žḀ-ỿ\u0621-\u064A\u0671]');
  int _total = 0;
  bool _queued = false;

  List<(int, int, int)> get _points => _marks[widget.slug]!;
  int _units((int, int, int) m) => widget.arabic ? m.$2 : m.$3;
  @override
  void initState() {
    super.initState();
    widget.session.addListener(_tick);
    _tick();
  }

  @override
  void didUpdateWidget(DalailGuide old) {
    super.didUpdateWidget(old);
    if (old.session != widget.session) {
      old.session.removeListener(_tick);
      widget.session.addListener(_tick);
    }
    _words.clear();
    if (widget.arabic != old.arabic ||
        widget.scale != old.scale ||
        widget.slug != old.slug) {
      _lastParagraph = null;
    }
    _tick();
  }

  @override
  void dispose() {
    widget.session.removeListener(_tick);
    _band.dispose();
    super.dispose();
  }

  void _tick() {
    if (!mounted || _queued) {
      return;
    }
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      if (mounted) {
        _sync();
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  RenderBox? get _box {
    final b = _body.currentContext?.findRenderObject();
    return b is RenderBox && b.attached && b.hasSize ? b : null;
  }

  int? _lastParagraph;
  final _starts = <int>[];
  void _indexText(RenderBox b) {
    if (_words.isNotEmpty &&
        _words.first.$1.attached &&
        _words.last.$1.attached) {
      return;
    }
    _words.clear();
    _starts.clear();
    _total = 0;
    final breaks = RegExp(r'(?:\r?\n[ \t\u200b\u00a0]*\r?\n|\u2029|\u2063)');
    final token = RegExp(r'[^\s\u200b\u2063]+');
    void collect(RenderObject o) {
      if (o is RenderParagraph && o.hasSize && !o.size.isEmpty) {
        final s = o.text.toPlainText();
        if (!_letters.hasMatch(s)) {
          o.visitChildren(collect);
          return;
        }
        if (s.trim().toLowerCase().startsWith('the opening dua of dalail')) {
          return;
        }
        int last = -1;
        for (final m in token.allMatches(s)) {
          final count = _letters.allMatches(m.group(0)!).length;
          if (count == 0) {
            continue;
          }
          if (last < 0 || breaks.hasMatch(s.substring(last, m.start))) {
            _starts.add(_words.length);
          }
          _words.add((o, m.start, _total, m.end));
          _total += count + 2;
          last = m.end;
        }
      } else {
        o.visitChildren(collect);
      }
    }

    collect(b);
  }

  double? _progress() {
    final a = widget.session;
    if (!a.ready ||
        (a.solo != null && a.solo != _completion) ||
        a.done ||
        a.loading ||
        a.activeNames != null) {
      return null;
    }
    if (a.name == 'monday-last' &&
        ((a.solo == _completion) != (widget.slug == 'app-dua-of-completion'))) {
      return null;
    }
    final now = a.name == 'friday' ? a.elapsed : a.absoluteMs;
    final pts = _points;
    if (now < pts.first.$1 || now >= pts.last.$1) {
      return null;
    }
    for (int i = 1; i < pts.length; i++) {
      final l = pts[i - 1], r = pts[i];
      if (now < r.$1) {
        return (_units(l) +
                (_units(r) - _units(l)) * (now - l.$1) / (r.$1 - l.$1)) /
            1000000;
      }
    }
    return null;
  }

  int? _time(double units) {
    final pts = _points;
    for (int i = 1; i < pts.length; i++) {
      final l = pts[i - 1], r = pts[i];
      if (r.$1 <= l.$1 || units < _units(l) || units >= _units(r)) {
        continue;
      }
      return (l.$1 +
              (r.$1 - l.$1) * (units - _units(l)) / (_units(r) - _units(l)))
          .ceil();
    }
    return null;
  }

  int _floorIndex(bool Function(int) valid) {
    int lo = 0, hi = _words.length;
    while (lo + 1 < hi) {
      final mid = (lo + hi) ~/ 2;
      if (valid(mid)) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  Rect? _rect(int i, RenderBox box) {
    final (p, start, _, end) = _words[i];
    if (!p.attached || !p.hasSize) {
      return null;
    }
    final bounds = p.getBoxesForSelection(
      TextSelection(baseOffset: start, extentOffset: end),
    );
    if (bounds.isEmpty) {
      return null;
    }
    final r = bounds.first;
    final origin = p.localToGlobal(Offset(0, r.top), ancestor: box);
    if (!origin.dy.isFinite) {
      return null;
    }
    return Rect.fromLTWH(
      0,
      origin.dy - 2,
      box.size.width,
      r.bottom - r.top + 4,
    );
  }

  void _tap(TapUpDetails d) {
    final b = _box;
    if (b == null || widget.session.loading) {
      return;
    }
    _indexText(b);
    if (_words.isEmpty) {
      return;
    }
    RenderParagraph? prev;
    for (final item in _words) {
      final p = item.$1;
      if (p == prev || !p.attached || !p.hasSize) {
        continue;
      }
      prev = p;
      final offset = p.globalToLocal(d.globalPosition);
      if (!(Offset.zero & p.size).contains(offset)) {
        continue;
      }
      final char = p.getPositionForOffset(offset).offset;
      final first = _words.indexWhere((v) => v.$1 == p);
      final last = _words.lastIndexWhere((v) => v.$1 == p);
      int i = _floorIndex(
        (k) => k < first || (k <= last && _words[k].$2 <= char),
      );
      if (i < first) {
        i = first;
      }
      final y = b.globalToLocal(d.globalPosition).dy;
      var line = _rect(i, b);
      if (line == null) {
        return;
      }
      if (y > line.bottom && i < last) {
        final next = _rect(i + 1, b);
        if (next != null &&
            (next.center.dy - y).abs() < (line.center.dy - y).abs()) {
          i++;
          line = next;
        }
      }
      while (i > first) {
        final prior = _rect(i - 1, b);
        if (prior == null ||
            (prior.center.dy - line.center.dy).abs() > line.height * .5) {
          break;
        }
        i--;
      }
      final at = _time(1000000 * _words[i].$3 / _total);
      if (at == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This passage is outside the recording.'),
          ),
        );
        return;
      }
      _lastParagraph = null;
      unawaited(widget.session.playFrom(at, widget.slug));
      return;
    }
  }

  void _sync() {
    final f = _progress();
    final box = _box;
    if (f == null || box == null) {
      _band.value = null;
      _lastParagraph = null;
      return;
    }
    _indexText(box);
    if (_words.isEmpty) {
      return;
    }
    final i = _floorIndex((j) => _words[j].$3 <= f * _total);
    final k = _starts.lastIndexWhere((j) => j <= i);
    if (k < 0) {
      return;
    }
    final first = _starts[k];
    if (_lastParagraph == first && _band.value != null) {
      return;
    }
    final last = (k + 1 < _starts.length ? _starts[k + 1] : _words.length) - 1;
    final top = _rect(first, box);
    final bottom = _rect(last, box);
    if (top == null || bottom == null) {
      _words.clear();
      _band.value = null;
      return;
    }
    final block = top.expandToInclude(bottom);
    _band.value = block;
    final scroll = Scrollable.maybeOf(context);
    if (scroll == null || !scroll.position.hasContentDimensions) {
      return;
    }
    final viewport = scroll.context.findRenderObject();
    if (viewport is! RenderBox || !viewport.hasSize) {
      return;
    }
    final y = box.localToGlobal(Offset(0, block.top), ancestor: viewport).dy;
    final position = scroll.position;
    if (!y.isFinite || position.isScrollingNotifier.value) {
      return;
    }
    _lastParagraph = first;
    final room = viewport.size.height - block.height;
    final inset = (room * .25)
        .clamp(0.0, viewport.size.height * .25)
        .toDouble();
    final dest = (position.pixels + y - inset)
        .clamp(position.minScrollExtent, position.maxScrollExtent)
        .toDouble();
    if ((position.pixels - dest).abs() > 1) {
      unawaited(
        position.animateTo(
          dest,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapUp: _tap,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          SizedBox(key: _body, width: double.infinity, child: widget.child),
          Positioned.fill(
            child: IgnorePointer(
              child: ValueListenableBuilder<Rect?>(
                valueListenable: _band,
                builder: (context, rect, child) {
                  if (rect == null) {
                    return const SizedBox.shrink();
                  }
                  return Stack(
                    children: [
                      Positioned.fromRect(
                        rect: rect,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: const Color(0x45d9ad44),
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const _completion = NameTrack('Completion Dua', 1584000, 1944000, []);
const _marks = <String, List<(int, int, int)>>{
  'app-openning-dua-for-dalail-al-khayrat': [
    (12000, 0, 0),
    (55000, 377358, 372572),
    (99000, 822327, 829243),
    (120000, 1000000, 1000000),
  ],
  'app-first-part-monday': [
    (1738200, 0, 0),
    (1756400, 15254, 15855),
    (1769400, 25501, 26470),
    (1782400, 34816, 35609),
    (1811400, 80228, 81867),
    (1823400, 91639, 93391),
    (1838400, 103517, 105036),
    (1849400, 111784, 113043),
    (1869400, 125058, 126498),
    (1897400, 142292, 143967),
    (1908400, 151258, 153005),
    (1919400, 157313, 159109),
    (1954400, 181998, 184481),
    (1958400, 184909, 187473),
    (1978400, 200629, 203733),
    (2034400, 242431, 244672),
    (2098400, 285515, 285575),
    (2159400, 327899, 325765),
    (2220400, 373894, 369820),
    (2285400, 421518, 417383),
    (2348400, 469725, 467614),
    (2408400, 511295, 512576),
    (2471400, 560899, 562332),
    (2533400, 606195, 606238),
    (2585400, 645668, 645058),
    (2601400, 657080, 656332),
    (2659400, 697834, 700398),
    (2718400, 740801, 743738),
    (2783400, 793666, 797228),
    (2849400, 838030, 839959),
    (2910400, 880764, 885164),
    (2969400, 924429, 928895),
    (3033400, 974965, 975962),
    (3046400, 983698, 984548),
    (3072400, 1000000, 1000000),
  ],
  'app-monday-last-part-dalail-al-khayrat': [
    (4600, 0, 0),
    (64000, 86661, 90066),
    (122000, 167179, 165783),
    (242000, 324704, 336736),
    (268000, 361562, 374437),
    (313000, 384818, 397749),
    (411000, 520184, 529597),
    (535000, 704914, 704424),
    (621000, 834138, 829629),
    (662000, 885915, 882958),
    (700000, 933962, 932103),
    (722000, 959193, 958842),
  ],
  'app-dua-of-completion': [
    (1584000, 0, 0),
    (1591000, 24412, 24073),
    (1640000, 155348, 150571),
    (1665000, 220595, 217612),
    (1700000, 309365, 310781),
    (1790000, 568131, 570945),
    (1840000, 716378, 717506),
    (1915000, 920994, 919227),
    (1944000, 1000000, 1000000),
  ],
  'app-tuesday-dalail-al-khayrat': [
    (61300, 0, 0),
    (100000, 44057, 44072),
    (150000, 97063, 101619),
    (207000, 157067, 164234),
    (250000, 203534, 212213),
    (300000, 257687, 269896),
    (351000, 305874, 317005),
    (402000, 353373, 363865),
    (452000, 403511, 416556),
    (502000, 459041, 474256),
    (551000, 508949, 526095),
    (600000, 567462, 581321),
    (651000, 621845, 632529),
    (701000, 675998, 684323),
    (750000, 732790, 737437),
    (806000, 796581, 796509),
    (853000, 853144, 850030),
    (904000, 908215, 904818),
    (952000, 935521, 931447),
    (969000, 943552, 939611),
    (992000, 975562, 973706),
    (1009000, 994263, 993667),
    (1017000, 1000000, 1000000),
  ],
  'app-wednesday-dalail-al-khayrat': [
    (59600, 0, 0),
    (101000, 62842, 64497),
    (161000, 117072, 119332),
    (224000, 178517, 180675),
    (293000, 270802, 274126),
    (354000, 358664, 364698),
    (418000, 444432, 449759),
    (483000, 536134, 543358),
    (543000, 632492, 643612),
    (603000, 720819, 729888),
    (666000, 821366, 823928),
    (729000, 905737, 903605),
    (791000, 972652, 971783),
    (814000, 1000000, 1000000),
  ],
  'app-thursday-dalail-al-khayrat': [
    (58500, 0, 0),
    (111000, 70136, 72191),
    (162000, 133740, 135326),
    (216000, 212228, 211215),
    (241500, 233216, 230525),
    (254000, 250455, 248641),
    (254000, 233216, 230525),
    (266000, 250455, 248641),
    (275000, 263197, 260605),
    (290000, 278617, 276372),
    (293500, 281936, 279589),
    (293500, 250455, 248641),
    (302000, 261163, 258907),
    (319000, 281936, 279589),
    (319000, 250455, 248641),
    (329000, 266517, 263772),
    (340000, 281936, 279589),
    (351000, 296391, 294233),
    (377000, 331406, 330345),
    (416000, 390192, 393901),
    (483000, 477674, 480639),
    (542000, 538709, 543256),
    (597000, 595674, 602102),
    (669000, 676090, 683808),
    (734000, 761859, 769324),
    (792000, 840133, 846306),
    (840000, 903095, 907653),
    (898000, 978477, 979960),
    (918000, 1000000, 1000000),
  ],
  'app-friday-dalail-al-khayrat': [
    (529900, 0, 0),
    (548400, 19345, 16832),
    (611400, 85908, 74457),
    (673400, 149170, 133150),
    (739400, 215916, 203448),
    (801400, 282846, 271700),
    (861400, 357844, 346876),
    (925400, 444302, 434601),
    (990400, 513432, 506714),
    (1049400, 567617, 561976),
    (1110400, 631246, 623611),
    (1175400, 698359, 691515),
    (1235400, 762721, 759990),
    (1269400, 813881, 812294),
    (1303400, 854497, 852923),
    (1353400, 910516, 910516),
    (1409400, 971395, 971972),
    (1434400, 1000000, 1000000),
  ],
  'app-saturday-dalail-al-khayrat': [
    (60100, 0, 0),
    (106000, 41253, 41633),
    (161000, 82798, 80893),
    (222000, 136992, 132769),
    (292000, 192839, 190091),
    (357000, 250243, 252030),
    (416000, 301810, 308224),
    (483000, 362425, 372226),
    (542000, 407667, 420623),
    (606000, 463320, 476786),
    (665000, 519556, 534000),
    (742000, 555556, 570430),
    (791000, 588636, 603186),
    (853000, 634365, 646058),
    (916000, 688266, 697865),
    (983000, 749562, 753342),
    (1042000, 808620, 807514),
    (1101000, 849290, 847518),
    (1167000, 891516, 889665),
    (1231000, 938509, 938618),
    (1278000, 991924, 991970),
    (1301000, 1000000, 1000000),
  ],
  'app-sunday-dalail-al-khayrat': [
    (115950, 0, 0),
    (157000, 30909, 31529),
    (172000, 42742, 42763),
    (203000, 66510, 66029),
    (226000, 77935, 77046),
    (247000, 97419, 97050),
    (293000, 127716, 127915),
    (352000, 167500, 166706),
    (413000, 207794, 206833),
    (478000, 251964, 251066),
    (542000, 296032, 295775),
    (597000, 333673, 332942),
    (667000, 380598, 381268),
    (734000, 429868, 430717),
    (791000, 466388, 466732),
    (849000, 508212, 506561),
    (916000, 553198, 555288),
    (978000, 597980, 601145),
    (1042000, 640110, 640504),
    (1100000, 677242, 678650),
    (1166000, 720188, 723092),
    (1231000, 769152, 771809),
    (1291000, 808630, 810573),
    (1363000, 859023, 860464),
    (1416000, 896256, 896907),
    (1482000, 935428, 936706),
    (1542000, 982454, 982730),
    (1569000, 1000000, 1000000),
  ],
};

class NameTrack {
  final String label;
  final int start, end;
  final List<(int, int)> cues;
  const NameTrack(this.label, this.start, this.end, this.cues);
  int? timeOf(int index) {
    for (final cue in cues) {
      if (cue.$2 == index) {
        return cue.$1;
      }
    }
    return null;
  }

  int indexAt(int ms) {
    int a = 0, b = cues.length;
    while (a < b) {
      final m = (a + b) ~/ 2;
      if (cues[m].$1 <= ms) {
        a = m + 1;
      } else {
        b = m;
      }
    }
    return a == 0 ? -1 : cues[a - 1].$2;
  }
}

const husnaTrack = NameTrack("Asma ul-Husna", 121500, 578400, [
  (132490, 0),
  (136880, 1),
  (140980, 2),
  (145240, 3),
  (149460, 4),
  (153720, 5),
  (157890, 6),
  (162080, 7),
  (166310, 8),
  (170500, 9),
  (174720, 10),
  (179030, 11),
  (183280, 12),
  (187560, 13),
  (191830, 14),
  (196160, 15),
  (200580, 16),
  (204940, 17),
  (209330, 18),
  (213620, 19),
  (217960, 20),
  (222310, 21),
  (226560, 22),
  (230860, 23),
  (234990, 24),
  (239100, 25),
  (243220, 26),
  (247490, 27),
  (251640, 28),
  (255660, 29),
  (259780, 30),
  (264070, 31),
  (268290, 32),
  (272530, 33),
  (276810, 34),
  (281260, 35),
  (285600, 36),
  (289870, 37),
  (294180, 38),
  (298430, 39),
  (302710, 40),
  (306990, 41),
  (311300, 42),
  (315660, 43),
  (320030, 44),
  (324300, 45),
  (328720, 46),
  (332820, 47),
  (337120, 48),
  (341370, 49),
  (345590, 50),
  (349920, 51),
  (354200, 52),
  (358530, 53),
  (362870, 54),
  (367180, 55),
  (371410, 56),
  (375550, 57),
  (379750, 58),
  (383900, 59),
  (387930, 60),
  (392170, 61),
  (396290, 62),
  (400500, 63),
  (404700, 64),
  (408890, 65),
  (413130, 66),
  (417450, 67),
  (421710, 68),
  (425990, 69),
  (430150, 70),
  (434270, 71),
  (438310, 72),
  (442370, 73),
  (446480, 74),
  (450660, 75),
  (454850, 76),
  (459060, 77),
  (463230, 78),
  (467400, 79),
  (471510, 80),
  (475560, 81),
  (479640, 82),
  (484030, 83),
  (488430, 84),
  (495030, 85),
  (499960, 86),
  (504130, 87),
  (508360, 88),
  (512550, 89),
  (516590, 90),
  (520650, 91),
  (524760, 92),
  (529070, 93),
  (533230, 94),
  (537400, 95),
  (541590, 96),
  (545850, 97),
  (550120, 98),
]);
const nabiTrack = NameTrack("Asma an-Nabi", 580550, 1672420, [
  (580700, 0),
  (592415, 1),
  (597965, 2),
  (603245, 3),
  (608525, 4),
  (613955, 5),
  (619245, 6),
  (624545, 7),
  (629925, 8),
  (635195, 9),
  (640535, 10),
  (645865, 11),
  (651235, 12),
  (656535, 13),
  (661895, 14),
  (667235, 15),
  (672545, 16),
  (677915, 17),
  (683195, 18),
  (688585, 19),
  (693925, 20),
  (699235, 21),
  (704565, 22),
  (709805, 23),
  (715235, 24),
  (720565, 25),
  (725825, 26),
  (731185, 27),
  (736555, 28),
  (741865, 29),
  (747195, 30),
  (752545, 31),
  (757865, 32),
  (763235, 33),
  (768535, 34),
  (773865, 35),
  (779205, 36),
  (784535, 37),
  (789825, 38),
  (795185, 39),
  (800565, 40),
  (805875, 41),
  (811175, 42),
  (816555, 43),
  (821875, 44),
  (827255, 45),
  (832575, 46),
  (837895, 47),
  (843225, 48),
  (848545, 49),
  (853895, 50),
  (859235, 51),
  (864495, 52),
  (869865, 53),
  (875205, 54),
  (880535, 55),
  (885895, 56),
  (891235, 57),
  (896575, 58),
  (901925, 59),
  (907225, 60),
  (912585, 61),
  (917875, 62),
  (923225, 63),
  (928545, 64),
  (933835, 65),
  (939195, 66),
  (944515, 67),
  (949915, 68),
  (955195, 69),
  (960555, 70),
  (965875, 71),
  (971195, 72),
  (976565, 73),
  (981895, 74),
  (987175, 75),
  (992535, 76),
  (997855, 77),
  (1003185, 78),
  (1008545, 79),
  (1013905, 80),
  (1019185, 81),
  (1024545, 82),
  (1029875, 83),
  (1035235, 84),
  (1040535, 85),
  (1045865, 86),
  (1051195, 87),
  (1056535, 88),
  (1061895, 89),
  (1067205, 90),
  (1072495, 91),
  (1077875, 92),
  (1083175, 93),
  (1088555, 94),
  (1093915, 95),
  (1099205, 96),
  (1104465, 97),
  (1109835, 98),
  (1115175, 99),
  (1120535, 100),
  (1125835, 101),
  (1131195, 102),
  (1136535, 103),
  (1141865, 104),
  (1147165, 105),
  (1152495, 106),
  (1157865, 107),
  (1163215, 108),
  (1168515, 109),
  (1173845, 110),
  (1179165, 111),
  (1184505, 112),
  (1189855, 113),
  (1195165, 114),
  (1200545, 115),
  (1205845, 116),
  (1211195, 117),
  (1216565, 118),
  (1221855, 119),
  (1227285, 119),
  (1232375, 120),
  (1237875, 121),
  (1243195, 122),
  (1248515, 123),
  (1253885, 124),
  (1259195, 125),
  (1264535, 126),
  (1269835, 127),
  (1275165, 128),
  (1280505, 129),
  (1285845, 130),
  (1291205, 131),
  (1296555, 132),
  (1301905, 133),
  (1307205, 134),
  (1312555, 135),
  (1317845, 136),
  (1323205, 137),
  (1328515, 138),
  (1333865, 139),
  (1339185, 140),
  (1344545, 141),
  (1349905, 142),
  (1355215, 143),
  (1360535, 144),
  (1365835, 145),
  (1371185, 146),
  (1376535, 147),
  (1381875, 148),
  (1387225, 149),
  (1392485, 150),
  (1397845, 151),
  (1403165, 152),
  (1408505, 153),
  (1413855, 154),
  (1419205, 155),
  (1424525, 156),
  (1429865, 157),
  (1435175, 158),
  (1440515, 159),
  (1445885, 160),
  (1451215, 161),
  (1456495, 162),
  (1461845, 163),
  (1467195, 164),
  (1472595, 165),
  (1477855, 166),
  (1483195, 167),
  (1488555, 168),
  (1493875, 169),
  (1499215, 170),
  (1504535, 171),
  (1509845, 172),
  (1515275, 173),
  (1521005, 173),
  (1525725, 174),
  (1531175, 175),
  (1536505, 176),
  (1541865, 177),
  (1547165, 178),
  (1552505, 179),
  (1557845, 180),
  (1563185, 181),
  (1568585, 182),
  (1573865, 183),
  (1579175, 184),
  (1584515, 185),
  (1589815, 186),
  (1595205, 187),
  (1600525, 188),
  (1605895, 189),
  (1611215, 190),
  (1616545, 191),
  (1621885, 192),
  (1627185, 193),
  (1632565, 194),
  (1637875, 195),
  (1643215, 196),
  (1648475, 197),
  (1653855, 198),
  (1659225, 199),
  (1664645, 200),
]);
