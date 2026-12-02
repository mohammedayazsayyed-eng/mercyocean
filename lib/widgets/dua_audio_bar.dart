import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../config/app_theme.dart';

const List<double> _kPlaybackSpeeds = [1.0, 1.25, 1.5, 1.75, 2.0, 3.0];

String _formatSpeed(double speed) {
  return '${speed == speed.roundToDouble() ? speed.toStringAsFixed(0) : speed}x';
}

String _formatDuration(Duration d) {
  final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

/// Sticky audio bar styled identically to MawlanaShaykhNazimDuaPage (without language chips).
class DuaAudioBar extends StatefulWidget {
  final AudioPlayer player;
  final bool isLoading;
  final Future<void> Function() onTogglePlay;

  const DuaAudioBar({
    super.key,
    required this.player,
    required this.onTogglePlay,
    this.isLoading = false,
  });

  @override
  State<DuaAudioBar> createState() => _DuaAudioBarState();
}

class _DuaAudioBarState extends State<DuaAudioBar> {
  double? _dragMs;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.gold.withValues(alpha: 0.45),
          width: 1.2,
        ),
        boxShadow: isDark
            ? AppShadows.cardShadowDark
            : AppShadows.cardShadowLight,
      ),
      child: Row(
        children: [
          // Circular Play / Pause button
          StreamBuilder<PlayerState>(
            stream: widget.player.playerStateStream,
            builder: (context, snapshot) {
              final state = snapshot.data;
              final processing = state?.processingState;
              final isPlaying =
                  (state?.playing ?? false) &&
                  processing != ProcessingState.completed;
              // Only spin if the user tapped Play and we are actively waiting/buffering
              final showSpinner =
                  widget.isLoading ||
                  (isPlaying && processing == ProcessingState.buffering);

              return GestureDetector(
                onTap: showSpinner ? null : widget.onTogglePlay,
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: isPlaying ? AppGradients.goldShimmer : null,
                    color: isPlaying
                        ? null
                        : AppColors.gold.withValues(alpha: 0.14),
                    border: Border.all(
                      color: AppColors.gold.withValues(alpha: 0.6),
                      width: 1.3,
                    ),
                  ),
                  child: Center(
                    child: showSpinner
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: isPlaying ? Colors.white : AppColors.gold,
                            ),
                          )
                        : Icon(
                            isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: isPlaying ? Colors.white : AppColors.gold,
                            size: 26,
                          ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 10),

          // Progress Slider + Timestamps
          Expanded(
            child: StreamBuilder<Duration?>(
              stream: widget.player.durationStream,
              builder: (context, durSnap) {
                final total = durSnap.data ?? Duration.zero;
                final maxMs = total.inMilliseconds > 0
                    ? total.inMilliseconds.toDouble()
                    : 1.0;

                return StreamBuilder<Duration>(
                  stream: widget.player.positionStream,
                  builder: (context, posSnap) {
                    final pos = posSnap.data ?? Duration.zero;
                    final currentMs =
                        (_dragMs ?? pos.inMilliseconds.toDouble()).clamp(
                          0.0,
                          maxMs,
                        );

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 3,
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 6,
                            ),
                            overlayShape: const RoundSliderOverlayShape(
                              overlayRadius: 12,
                            ),
                            activeTrackColor: AppColors.gold,
                            inactiveTrackColor: AppColors.gold.withValues(
                              alpha: 0.2,
                            ),
                            thumbColor: AppColors.gold,
                          ),
                          child: Slider(
                            min: 0,
                            max: maxMs,
                            value: currentMs,
                            onChangeStart: (v) => setState(() => _dragMs = v),
                            onChanged: (v) => setState(() => _dragMs = v),
                            onChangeEnd: (v) async {
                              await widget.player.seek(
                                Duration(milliseconds: v.round()),
                              );
                              if (mounted) setState(() => _dragMs = null);
                            },
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _formatDuration(
                                  Duration(milliseconds: currentMs.round()),
                                ),
                                style: TextStyle(
                                  fontFamily: 'Nunito',
                                  fontSize: 11,
                                  color: isDark
                                      ? AppColors.darkSubText
                                      : AppColors.lightSubText,
                                ),
                              ),
                              Text(
                                _formatDuration(total),
                                style: TextStyle(
                                  fontFamily: 'Nunito',
                                  fontSize: 11,
                                  color: isDark
                                      ? AppColors.darkSubText
                                      : AppColors.lightSubText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(width: 8),

          // Playback Speed Selector (1x - 3x)
          StreamBuilder<double>(
            stream: widget.player.speedStream,
            initialData: widget.player.speed,
            builder: (context, snap) {
              final speed = snap.data ?? 1.0;
              final isCustom = speed != 1.0;

              return PopupMenuButton<double>(
                tooltip: 'Playback speed',
                initialValue: speed,
                onSelected: (value) => widget.player.setSpeed(value),
                itemBuilder: (context) => _kPlaybackSpeeds.map((s) {
                  final selected = (s - speed).abs() < 0.01;
                  return PopupMenuItem<double>(
                    value: s,
                    child: Row(
                      children: [
                        if (selected)
                          const Icon(
                            Icons.check,
                            color: AppColors.gold,
                            size: 18,
                          )
                        else
                          const SizedBox(width: 18),
                        const SizedBox(width: 8),
                        Text(_formatSpeed(s)),
                      ],
                    ),
                  );
                }).toList(),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isCustom
                        ? AppColors.gold
                        : AppColors.gold.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.gold.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    _formatSpeed(speed),
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: isCustom ? Colors.white : AppColors.gold,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}