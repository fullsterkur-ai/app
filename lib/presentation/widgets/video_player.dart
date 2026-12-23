import 'dart:io';

import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:video_player/video_player.dart';

class AppVideoPlayer extends StatefulWidget {
  const AppVideoPlayer({super.key, this.file});

  final File? file;

  @override
  State<AppVideoPlayer> createState() => _AppVideoPlayerState();
}

class _AppVideoPlayerState extends State<AppVideoPlayer> {
  VideoPlayerController? _controller;

  @override
  void initState() {
    super.initState();
    _setUp(widget.file);
  }

  @override
  void didUpdateWidget(covariant AppVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file?.path != widget.file?.path) {
      _tearDown();
      _setUp(widget.file);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _controller = null;
    super.dispose();
  }

  void _tearDown() {
    final controller = _controller;
    _controller = null;
    controller?.dispose();
  }

  Future<void> _setUp(File? file) async {
    if (kIsWeb) return;
    if (file == null) return;

    final controller = VideoPlayerController.file(file);
    _controller = controller;

    try {
      await controller.initialize();
    } catch (_) {
      if (_controller == controller) {
        _controller = null;
        controller.dispose();
        if (mounted) setState(() {});
      }
      return;
    }

    if (!mounted || _controller != controller) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    if (controller == null || !controller.value.isInitialized) {
      return const SizedBox.shrink();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: Center(
            child: AspectRatio(
              aspectRatio: controller.value.aspectRatio,
              child: kIsWeb
                  ? Text('Video is not supported on web')
                  : VideoPlayer(controller),
            ),
          ),
        ),
        _Controls(controller: controller),
      ],
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.controller});

  final VideoPlayerController controller;

  static final _textStyle = TextStyle(
    color: AppColor.fonts.secondary,
    fontWeight: FontWeight.w500,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static String _format(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: ValueListenableBuilder<VideoPlayerValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          final position = value.position > value.duration
              ? value.duration
              : value.position;

          return Row(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () =>
                    value.isPlaying ? controller.pause() : controller.play(),
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Center(
                    child: Icon(
                      value.isPlaying ? LucideIcons.pause : LucideIcons.play,
                      size: 24,
                      color: AppColor.fonts.secondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(_format(position), style: _textStyle),
              const SizedBox(width: 12),
              Expanded(
                child: _SeekTrack(controller: controller, value: value),
              ),
              const SizedBox(width: 12),
              Text(_format(value.duration), style: _textStyle),
            ],
          );
        },
      ),
    );
  }
}

class _SeekTrack extends StatelessWidget {
  const _SeekTrack({required this.controller, required this.value});

  final VideoPlayerController controller;
  final VideoPlayerValue value;

  static const _trackHeight = 4.0;
  static const _thumbSize = 12.0;
  static const _hitHeight = 32.0;

  void _seek(double dx, double width) {
    final totalMs = value.duration.inMilliseconds;
    final usable = width - _thumbSize;
    if (totalMs == 0 || usable <= 0) return;
    final fraction = ((dx - _thumbSize / 2) / usable).clamp(0.0, 1.0);
    controller.seekTo(Duration(milliseconds: (fraction * totalMs).round()));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final usable = (width - _thumbSize).clamp(0.0, double.infinity);
        final totalMs = value.duration.inMilliseconds;
        final fraction = totalMs == 0
            ? 0.0
            : (value.position.inMilliseconds / totalMs).clamp(0.0, 1.0);
        final thumbLeft = usable * fraction;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _seek(d.localPosition.dx, width),
          onHorizontalDragUpdate: (d) => _seek(d.localPosition.dx, width),
          child: SizedBox(
            height: _hitHeight,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: _trackHeight,
                  decoration: BoxDecoration(
                    color: AppColor.secondary,
                    borderRadius: BorderRadius.circular(_trackHeight / 2),
                  ),
                ),
                Container(
                  height: _trackHeight,
                  width: thumbLeft + _thumbSize / 2,
                  decoration: BoxDecoration(
                    color: AppColor.primary,
                    borderRadius: BorderRadius.circular(_trackHeight / 2),
                  ),
                ),
                Positioned(
                  left: thumbLeft,
                  child: Container(
                    width: _thumbSize,
                    height: _thumbSize,
                    decoration: const BoxDecoration(
                      color: AppColor.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
