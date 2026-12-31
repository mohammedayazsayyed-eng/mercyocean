import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _kZoomPrefKey = 'reading_zoom_scale';
const double kMinReadingZoom = 0.85;
const double kMaxReadingZoom = 2.0;
const double kReadingZoomStep = 0.15;

final ValueNotifier<double> readingZoomNotifier = ValueNotifier<double>(1.0);
bool _zoomLoaded = false;

Future<void> ensureReadingZoomLoaded() async {
  if (_zoomLoaded) return;
  _zoomLoaded = true;
  final prefs = await SharedPreferences.getInstance();
  final saved = prefs.getDouble(_kZoomPrefKey);
  if (saved != null) {
    readingZoomNotifier.value = saved.clamp(kMinReadingZoom, kMaxReadingZoom);
  }
}

Future<void> setReadingZoom(double scale) async {
  final clamped = double.parse(
    scale.clamp(kMinReadingZoom, kMaxReadingZoom).toStringAsFixed(2),
  );
  readingZoomNotifier.value = clamped;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setDouble(_kZoomPrefKey, clamped);
}

Future<void> _promptExactZoomPercent(
  BuildContext context,
  int currentPercent,
) async {
  const gold = Color(0xFFD4AF37);
  final minPct = (kMinReadingZoom * 100).round();
  final maxPct = (kMaxReadingZoom * 100).round();
  final controller = TextEditingController(text: '$currentPercent');

  final result = await showDialog<int>(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        title: const Text(
          'Enter Text Size (%)',
          style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            suffixText: '%',
            helperText: 'Range: $minPct% – $maxPct%',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onSubmitted: (val) {
            final parsed = int.tryParse(val.trim());
            Navigator.pop(ctx, parsed);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final parsed = int.tryParse(controller.text.trim());
              Navigator.pop(ctx, parsed);
            },
            child: const Text(
              'Apply',
              style: TextStyle(color: gold, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      );
    },
  );

  if (result != null) {
    await setReadingZoom(result / 100.0);
  }
}

void showReadingZoomSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      const gold = Color(0xFFD4AF37);
      final isDark = Theme.of(ctx).brightness == Brightness.dark;

      return Container(
        decoration: BoxDecoration(
          color: Theme.of(ctx).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 12,
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: ValueListenableBuilder<double>(
          valueListenable: readingZoomNotifier,
          builder: (context, scale, _) {
            final percent = (scale * 100).round();
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Text Size',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextButton(
                      onPressed: scale == 1.0
                          ? null
                          : () => setReadingZoom(1.0),
                      child: const Text(
                        'Reset',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          color: gold,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _ZoomStepButton(
                      label: 'A-',
                      enabled: scale > kMinReadingZoom + 0.01,
                      onTap: () => setReadingZoom(scale - kReadingZoomStep),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 3,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 6,
                          ),
                          overlayShape: const RoundSliderOverlayShape(
                            overlayRadius: 12,
                          ),
                          activeTrackColor: gold,
                          inactiveTrackColor: gold.withValues(alpha: 0.2),
                          thumbColor: gold,
                        ),
                        child: Slider(
                          value: scale,
                          min: kMinReadingZoom,
                          max: kMaxReadingZoom,
                          onChanged: (v) => setReadingZoom(v),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _ZoomStepButton(
                      label: 'A+',
                      enabled: scale < kMaxReadingZoom - 0.01,
                      onTap: () => setReadingZoom(scale + kReadingZoomStep),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: () => _promptExactZoomPercent(context, percent),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: gold.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: gold.withValues(alpha: 0.45)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$percent%',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.edit_rounded, size: 14, color: gold),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );
    },
  );
}

class _ZoomStepButton extends StatelessWidget {
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  const _ZoomStepButton({
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFD4AF37);
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enabled
              ? gold.withValues(alpha: 0.12)
              : Colors.grey.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: enabled
                ? gold.withValues(alpha: 0.5)
                : Colors.grey.withValues(alpha: 0.25),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: enabled ? gold : Colors.grey,
          ),
        ),
      ),
    );
  }
}

/// Compact AppBar magnifying glass button for Juz, Surah, Dalail, Hizbu-l-Azam, and Salah.
class ReadingZoomButton extends StatefulWidget {
  final Color color;
  final bool boxed;

  const ReadingZoomButton({
    super.key,
    required this.color,
    this.boxed = false,
  });

  @override
  State<ReadingZoomButton> createState() => _ReadingZoomButtonState();
}

class _ReadingZoomButtonState extends State<ReadingZoomButton> {
  @override
  void initState() {
    super.initState();
    ensureReadingZoomLoaded();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.boxed) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      return GestureDetector(
        onTap: () => showReadingZoomSheet(context),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: widget.color.withValues(alpha: 0.5),
              width: 1.1,
            ),
          ),
          child: Icon(Icons.zoom_in_rounded, size: 19, color: widget.color),
        ),
      );
    }

    return IconButton(
      tooltip: 'Text size',
      onPressed: () => showReadingZoomSheet(context),
      icon: Icon(Icons.zoom_in_rounded, color: widget.color),
    );
  }
}

/// Wraps any scrollable reading view to support two-finger pinch-to-zoom
/// without blocking normal one-finger scrolling or taps.
class ReadingPinchZoom extends StatefulWidget {
  final Widget child;

  const ReadingPinchZoom({super.key, required this.child});

  @override
  State<ReadingPinchZoom> createState() => _ReadingPinchZoomState();
}

class _ReadingPinchZoomState extends State<ReadingPinchZoom> {
  final Map<int, Offset> _pointers = {};
  double? _initialDistance;
  double _initialScale = 1.0;

  @override
  void initState() {
    super.initState();
    ensureReadingZoomLoaded();
  }

  double _currentDistance() {
    final pts = _pointers.values.toList();
    return (pts[0] - pts[1]).distance;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) {
        _pointers[e.pointer] = e.position;
        if (_pointers.length == 2) {
          _initialDistance = _currentDistance();
          _initialScale = readingZoomNotifier.value;
        }
      },
      onPointerMove: (e) {
        if (!_pointers.containsKey(e.pointer)) return;
        _pointers[e.pointer] = e.position;
        if (_pointers.length == 2 &&
            _initialDistance != null &&
            _initialDistance! > 10) {
          final ratio = _currentDistance() / _initialDistance!;
          final next = (_initialScale * ratio).clamp(
            kMinReadingZoom,
            kMaxReadingZoom,
          );
          readingZoomNotifier.value = double.parse(next.toStringAsFixed(2));
        }
      },
      onPointerUp: (e) {
        _pointers.remove(e.pointer);
        if (_pointers.length < 2 && _initialDistance != null) {
          _initialDistance = null;
          setReadingZoom(readingZoomNotifier.value);
        }
      },
      onPointerCancel: (e) {
        _pointers.remove(e.pointer);
        if (_pointers.length < 2 && _initialDistance != null) {
          _initialDistance = null;
          setReadingZoom(readingZoomNotifier.value);
        }
      },
      child: widget.child,
    );
  }
}