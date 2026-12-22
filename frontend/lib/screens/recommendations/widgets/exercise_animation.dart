import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/apple_style.dart';
import 'pelvic_floor_animation.dart';

/// Exercises with a moving demonstration, by exercise id. The ankle
/// self-massage has none.
const Map<String, ExerciseScene> exerciseScenes = {
  'walk': ExerciseScene.walk,
  'squat': ExerciseScene.sitToStand,
  'adductor': ExerciseScene.ballSqueeze,
  'kegel': ExerciseScene.pelvicFloor,
};

/// The pictures in assets/images/exercises are rendered in Blender by
/// tool/exercises/render.py.
enum ExerciseScene {
  /// Brisk walking in a park. One loop is four step cycles, so the path and
  /// the trees come round seamlessly.
  walk(
    seconds: _cycles * _cycleFrames / 30,
    still: 0,
    pictures: ['walk', 'path', 'trees'],
  ),

  /// Sitting down slowly and standing up with a straight back.
  sitToStand(seconds: 6.4, still: 2.195, pictures: ['sit']),

  /// Squeezing a ball between the knees while seated.
  ballSqueeze(seconds: 6.0, still: 2.0, pictures: ['ball']),

  /// Tensing the pelvic floor while seated, with the muscles in close-up.
  pelvicFloor(
    seconds: 2 * PelvicFloorAnimation.phase,
    still: 9.9,
    pictures: ['kegel', 'kegel_close_up'],
  );

  const ExerciseScene({
    required this.seconds,
    required this.still,
    required this.pictures,
  });

  /// Length of one loop.
  final double seconds;

  /// The moment shown, without movement, when the phone asks for reduced
  /// motion.
  final double still;

  final List<String> pictures;
}

/// A looping figure in the brand gradient that shows how an exercise is done.
/// Purely visual: the steps below say the same in words.
class ExerciseAnimation extends StatefulWidget {
  const ExerciseAnimation({
    super.key,
    required this.scene,
    required this.playing,
  });

  final ExerciseScene scene;

  /// False while the card is folded: the figure stops, and starts over from
  /// the beginning when the card opens again.
  final bool playing;

  @override
  State<ExerciseAnimation> createState() => _ExerciseAnimationState();
}

class _ExerciseAnimationState extends State<ExerciseAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (widget.scene.seconds * 1000).round()),
  );
  bool _still = false;

  /// The pictures of the scene; empty until decoded.
  List<ui.Image> _images = const [];
  bool _loading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    _sync();
  }

  @override
  void didUpdateWidget(ExerciseAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playing && !oldWidget.playing && !_still) _controller.value = 0;
    _sync();
  }

  void _sync() {
    if (widget.playing && !_loading) _load();
    if (_still) {
      _controller.value = widget.scene.still / widget.scene.seconds;
    } else if (!widget.playing) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  /// Runs when the card first opens: decoded, the pictures of a scene take
  /// tens of megabytes, too much for a card nobody looks at.
  Future<void> _load() async {
    _loading = true;
    final images = [
      for (final name in widget.scene.pictures)
        await _decode('assets/images/exercises/$name.webp'),
    ];
    if (mounted) {
      setState(() => _images = images);
    } else {
      for (final image in images) {
        image.dispose();
      }
    }
  }

  static Future<ui.Image> _decode(String asset) async {
    final codec = await ui.instantiateImageCodecFromBuffer(
      await rootBundle.loadBuffer(asset),
    );
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  @override
  void dispose() {
    _controller.dispose();
    for (final image in _images) {
      image.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool closeUp = widget.scene == ExerciseScene.pelvicFloor;
    return Container(
      height: closeUp ? null : 200,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppleStyle.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: closeUp
          ? PelvicFloorAnimation(progress: _controller, images: _images)
          : ExcludeSemantics(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _ScenePainter(widget.scene, _controller, _images),
                ),
              ),
            ),
    );
  }
}

/// Smoothstep of [x], clamped to 0..1.
double _ease(double x) {
  final double c = x.clamp(0.0, 1.0);
  return c * c * (3 - 2 * c);
}

/// Half [_ease], half even: where the movement is slow its frames lie closer
/// together, as `spread` in tool/exercises/movements.py makes them.
double _spread(double x) => (x.clamp(0.0, 1.0) + _ease(x)) / 2;

const int _cycles = 4;

/// The frames of one step cycle, which is two steps, at 30 a second.
const int _cycleFrames = 32;

/// How far the path slides back during one step cycle: the stride in
/// tool/exercises/movements.py, at the size of the figure.
const double _cycleDistance = 128.6;

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.scene, this.progress, this.images)
    : super(repaint: progress);

  final ExerciseScene scene;
  final Animation<double> progress;
  final List<ui.Image> images;

  @override
  void paint(Canvas canvas, Size size) {
    if (images.isEmpty) return;
    final double t = progress.value * scene.seconds;
    canvas.translate(size.width / 2, 0); // x counts from the middle
    switch (scene) {
      case ExerciseScene.walk:
        _paintWalk(canvas, size.width);
      case ExerciseScene.sitToStand:
        // Down slowly, a moment upright on the chair, and up again.
        _paintFrame(
          canvas,
          at: _spread((t - 0.8) / 2.6) - _spread((t - 4.2) / 1.6),
          columns: 8,
          rows: 7,
          place: const Rect.fromLTWH(-76, 7, 152, 188),
        );
      case ExerciseScene.ballSqueeze:
        // Squeeze with control, hold for 2–3 seconds, release slowly.
        _paintFrame(
          canvas,
          at: _ease((t - 0.7) / 0.8) - _ease((t - 4) / 1.5),
          columns: 4,
          rows: 2,
          place: const Rect.fromLTWH(-69, 9, 138, 181.8),
        );
        _paintTimer(
          canvas,
          Offset(size.width / 2 - 22, 22),
          progress: ((t - 1.5) / 2.5).clamp(0.0, 1.0),
          opacity: _ease((t - 1.3) / 0.2) * (1 - _ease((t - 4.0) / 0.3)),
        );
      case ExerciseScene.pelvicFloor:
        break; // Drawn by PelvicFloorAnimation.
    }
  }

  /// The figure walks on the spot; path and trees slide back.
  void _paintWalk(Canvas canvas, double width) {
    final [_, ui.Image path, ui.Image trees] = images;
    // All of it moves from frame to frame, or the feet would slip. A little
    // past the beat, or the phone's own beat would now and then skip a frame.
    final int frame = (progress.value * _cycles * _cycleFrames + 0.125).floor();
    final double cycle = frame / _cycleFrames;
    // Far away and so slower: one row of trees passes in a loop.
    const double treesWidth = 0.4 * _cycles * _cycleDistance;
    _paintRow(
      canvas,
      trees,
      width,
      top: 72,
      pictureWidth: treesWidth,
      middle: -cycle / _cycles * treesWidth,
    );
    // Slabs half a cycle long; each foot lands in the middle of one.
    _paintRow(
      canvas,
      path,
      width,
      top: 157,
      pictureWidth: _cycleDistance / 2,
      middle: 35 - cycle * _cycleDistance,
    );
    _paintFrame(
      canvas,
      at: frame % _cycleFrames / (_cycleFrames - 1),
      columns: 8,
      rows: 4,
      place: const Rect.fromLTWH(-62.7, 12, 125.4, 174.8),
    );
  }

  /// A picture that repeats over the whole [width] of the panel; one of its
  /// copies has its middle at [middle].
  static void _paintRow(
    Canvas canvas,
    ui.Image picture,
    double width, {
    required double top,
    required double pictureWidth,
    required double middle,
  }) {
    final double scale = pictureWidth / picture.width;
    canvas.drawRect(
      Rect.fromLTWH(-width / 2, top, width, picture.height * scale),
      Paint()
        ..shader = ui.ImageShader(
          picture,
          TileMode.repeated,
          TileMode.clamp,
          (Matrix4.diagonal3Values(
            scale,
            scale,
            1,
          )..setTranslationRaw(middle - pictureWidth / 2, top, 0)).storage,
          filterQuality: FilterQuality.medium,
        ),
    );
  }

  /// One of the frames that lie in the first picture row by row, from 0 (the
  /// first) to 1 (the last). Between two frames it shows a mix of both, so a
  /// slow movement stays even.
  void _paintFrame(
    Canvas canvas, {
    required double at,
    required int columns,
    required int rows,
    required Rect place,
  }) {
    final ui.Image frames = images.first;
    final Size size = Size(frames.width / columns, frames.height / rows);
    final double exact = at * (columns * rows - 1);
    final int frame = exact.floor();
    final double next = exact - frame;
    void paint(int frame, double opacity) {
      canvas.drawImageRect(
        frames,
        Offset(frame % columns * size.width, frame ~/ columns * size.height) &
            size,
        place,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Colors.black.withValues(alpha: opacity)
          ..blendMode = BlendMode.plus,
      );
    }

    canvas.saveLayer(place, Paint());
    paint(frame, 1 - next);
    if (next > 0) paint(frame + 1, next);
    canvas.restore();
  }

  /// A small ring that fills over a held position.
  static void _paintTimer(
    Canvas canvas,
    Offset center, {
    required double progress,
    required double opacity,
  }) {
    if (opacity <= 0) return;
    final Rect ring = Rect.fromCircle(center: center, radius: 8);
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(
      ring,
      paint..color = AppleStyle.track.withValues(alpha: opacity),
    );
    canvas.drawArc(
      ring,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      paint..color = AppleStyle.accent.withValues(alpha: opacity),
    );
  }

  @override
  bool shouldRepaint(_ScenePainter oldDelegate) =>
      oldDelegate.scene != scene ||
      oldDelegate.progress != progress ||
      oldDelegate.images != images;
}
