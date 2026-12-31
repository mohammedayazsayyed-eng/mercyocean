import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

import '../service/reading_zoom.dart';

class MercyTextBar extends StatelessWidget {
  const MercyTextBar({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? const Color(0xffffd987) : const Color(0xff73521b);
    return Material(
      color: Colors.transparent,
      child: ValueListenableBuilder<double>(
        valueListenable: readingZoomNotifier,
        builder: (context, scale, _) {
          Widget step(String label, String hint, bool enabled, double delta) {
            return TextButton(
              style: TextButton.styleFrom(
                foregroundColor: ink,
                minimumSize: const Size(56, 48),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: enabled ? () => setReadingZoom(scale + delta) : null,
              child: Text(
                label,
                semanticsLabel: hint,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
            );
          }

          return Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                step(
                  'A−',
                  'Decrease text size',
                  scale > kMinReadingZoom,
                  -kReadingZoomStep,
                ),
                Flexible(
                  child: TextButton(
                    onPressed: () => showReadingZoomSheet(context),
                    style: TextButton.styleFrom(
                      foregroundColor: ink,
                      minimumSize: const Size(48, 48),
                    ),
                    child: Text(
                      'Text size · ${(scale * 100).round()}%',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                step(
                  'A+',
                  'Increase text size',
                  scale < kMaxReadingZoom,
                  kReadingZoomStep,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class MercyScroll extends StatefulWidget {
  final String section;
  final bool arabic;
  final double scale;
  final Widget child;
  final EdgeInsets padding;
  const MercyScroll({
    super.key,
    required this.section,
    required this.arabic,
    required this.scale,
    required this.child,
    required this.padding,
  });
  String get bookmark => 'mercy.read.1.$section.${arabic ? "ar" : "en"}';
  @override
  State<MercyScroll> createState() => _MercyScrollState();
}

class _MercyScrollState extends State<MercyScroll> with WidgetsBindingObserver {
  final _controller = ScrollController(keepScrollOffset: false);
  final _viewport = GlobalKey();
  static final _recent = <String, List<double>>{};
  Timer? _timer;
  int _revision = 0;
  bool _restoring = false;
  bool _dirty = false;
  List<double>? _pending;
  static Future<void> _writes = Future<void>.value();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  bool get _ready =>
      _controller.hasClients && _controller.position.hasContentDimensions;
  RenderBox? get _box {
    final obj = _viewport.currentContext?.findRenderObject();
    return obj is RenderBox && obj.attached && obj.hasSize ? obj : null;
  }

  // A paragraph index, UTF-16 offset and line position are stored, never the words.
  List<RenderParagraph> _paragraphs(RenderBox box) {
    final result = <RenderParagraph>[];
    void walk(RenderObject node) {
      if (node is RenderParagraph && node.hasSize && !node.size.isEmpty) {
        result.add(node);
      } else {
        node.visitChildren(walk);
      }
    }

    box.visitChildren(walk);
    return result;
  }

  double? _line(RenderParagraph p, RenderBox box, int offset) {
    final rects = p.getBoxesForSelection(
      TextSelection(baseOffset: offset, extentOffset: offset + 1),
    );
    return rects.isEmpty
        ? null
        : p.localToGlobal(Offset(0, rects.first.top), ancestor: box).dy;
  }

  List<double> _capture() {
    if (!_ready) {
      return [0];
    }
    final max = _controller.position.maxScrollExtent;
    final y = _controller.offset;
    if (max <= 0 || y <= 1) {
      return [0];
    }
    if (y >= max - 1) {
      return [1];
    }
    final fraction = y / max;
    final box = _box;
    if (box != null) {
      final parts = _paragraphs(box);
      final target = box.size.height * 0.12;
      for (int i = 0; i < parts.length; i++) {
        final p = parts[i];
        final origin = p.localToGlobal(Offset.zero, ancestor: box);
        if (origin.dy + p.size.height < target || origin.dy > box.size.height) {
          continue;
        }
        final pos = p.getPositionForOffset(
          Offset(p.size.width / 2, math.max(0.0, target - origin.dy)),
        );
        final length = p.text.toPlainText().length;
        for (int j = pos.offset; j < length && j < pos.offset + 12; j++) {
          final line = _line(p, box, j);
          if (line != null && line.isFinite) {
            return [
              fraction,
              i.toDouble(),
              j.toDouble(),
              line,
              length.toDouble(),
            ];
          }
        }
      }
    }
    return [fraction];
  }

  void _jump(List<double> mark) {
    if (!_ready || mark.isEmpty) {
      return;
    }
    final max = _controller.position.maxScrollExtent;
    double y = max * mark.first;
    final box = _box;
    if (box != null && mark.length == 5) {
      final parts = _paragraphs(box);
      final i = mark[1].toInt();
      final j = mark[2].toInt();
      if (i >= 0 &&
          i < parts.length &&
          j >= 0 &&
          j < mark[4] &&
          parts[i].text.toPlainText().length == mark[4]) {
        final line = _line(parts[i], box, j);
        if (line != null && line.isFinite) {
          y = _controller.offset + line - mark[3];
        }
      }
    }
    _controller.jumpTo(y.clamp(0.0, max).toDouble());
  }

  void _restore(List<double> mark) {
    final revision = ++_revision;
    _pending = mark;
    _restoring = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || revision != _revision) {
        return;
      }
      try {
        _jump(mark);
      } finally {
        _restoring = false;
        _pending = null;
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _load({double fallback = 0}) async {
    final key = widget.bookmark;
    final cached = _recent[key];
    if (cached != null) {
      _restore(cached);
      return;
    }
    _restore([fallback]);
    final revision = _revision;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null ||
          !mounted ||
          revision != _revision ||
          widget.bookmark != key) {
        return;
      }
      final mark = raw.split(',').map(double.parse).toList();
      if ((mark.length == 1 || mark.length == 5) &&
          mark.every((v) => v.isFinite)) {
        _restore(mark);
      }
    } catch (_) {}
  }

  void _save(String key) {
    _timer?.cancel();
    if (!_dirty || !_ready) {
      return;
    }
    final mark = _pending ?? _capture();
    _dirty = false;
    _recent[key] = mark;
    _writes = _writes.then((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        if (mark.first == 0) {
          await prefs.remove(key);
        } else {
          await prefs.setString(key, mark.join(','));
        }
      } catch (_) {}
    });
  }

  @override
  void didUpdateWidget(MercyScroll oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bookmark != widget.bookmark) {
      final fraction = (_pending ?? _capture()).first;
      _save(oldWidget.bookmark);
      _load(fallback: oldWidget.section == widget.section ? fraction : 0);
    } else if (widget.scale != oldWidget.scale) {
      _restore(_pending ?? _capture());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _save(widget.bookmark);
    }
  }

  @override
  void deactivate() {
    _save(widget.bookmark);
    super.deactivate();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.depth == 0 && !_restoring && n is ScrollUpdateNotification) {
          _revision++;
          _dirty = true;
          _timer?.cancel();
          _timer = Timer(const Duration(milliseconds: 350), () {
            if (mounted) {
              _save(widget.bookmark);
            }
          });
        }
        return false;
      },
      child: SizedBox.expand(
        key: _viewport,
        child: Scrollbar(
          controller: _controller,
          thumbVisibility: true,
          interactive: true,
          thickness: 5,
          radius: const Radius.circular(5),
          child: SingleChildScrollView(
            controller: _controller,
            padding: widget.padding,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

// Add visual breaks only. Keep every original character and tag in order.
String mercyPassages(String source) {
  final ar = RegExp(r'[\u0621-\u064A\u0671]');
  bool arabicRun = false;
  final token = RegExp(
    r'''<!--[\s\S]*?-->|<(?:[^>"']|"[^"]*"|'[^']*')*>|[❁❃❀✿]|&#(?:1004[8-9]|10051|10047|x27(?:3f|40|41|43));''',
    caseSensitive: false,
  );
  final boundary = RegExp(
    r'^</?(?:p|div|br|li|h[1-6]|hr|section|td|tr|ul|ol)\b',
    caseSensitive: false,
  );
  final protected = RegExp(
    r'^<(?:script|style|pre|code|svg|textarea)\b',
    caseSensitive: false,
  );
  final close = RegExp(
    r'^</(?:script|style|pre|code|svg|textarea)\b',
    caseSensitive: false,
  );
  final justify = RegExp(r'text-align\s*:\s*justify\b', caseSensitive: false);
  final out = StringBuffer();
  int offset = 0, count = 0;
  bool skip = false, pending = false;
  void writeText(String text) {
    if (!skip && text.trim().isNotEmpty) {
      if (pending) {
        out.write(
          arabicRun
              ? '<br/><span style="font-size: 10px;">&#8203;</span><br/>'
              : '<br/><br/>',
        );
        arabicRun = false;
        pending = false;
        count = 0;
      }
      arabicRun = arabicRun || ar.hasMatch(text);
      count += text
          .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
          .trim()
          .length;
    }
    out.write(text);
  }

  for (final m in token.allMatches(source)) {
    writeText(source.substring(offset, m.start));
    offset = m.end;
    final part = m[0]!;
    if (part.startsWith('<')) {
      if (close.hasMatch(part)) {
        skip = false;
      }
      if (protected.hasMatch(part)) {
        skip = true;
      }
      if (boundary.hasMatch(part) || skip) {
        count = 0;
        arabicRun = false;
        pending = false;
      }
      out.write(
        !skip &&
                RegExp(
                  r'^<(?:p|div|span)\b',
                  caseSensitive: false,
                ).hasMatch(part)
            ? part.replaceAll(justify, 'text-align: start')
            : part,
      );
    } else {
      out.write(skip ? part : '<span class="mercy-flower">$part</span>');
      if (!skip && count >= 95) {
        pending = true;
      }
    }
  }
  writeText(source.substring(offset));
  return out.toString();
}
