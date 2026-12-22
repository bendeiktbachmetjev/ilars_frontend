import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../../theme/apple_style.dart';
import 'motion.dart';

/// The Kegel exercises: a seated figure, its pelvic floor in close-up, and
/// the rhythm of one repetition. The ring and the number around the close-up
/// count the seconds; the words below say what to do.
///
/// The pictures are rendered in Blender by tool/pelvic_floor/render.py.
class PelvicFloorAnimation extends StatefulWidget {
  const PelvicFloorAnimation({super.key, required this.progress});

  /// One repetition, 0 to 1: first [phase] seconds squeezed, then as long
  /// relaxed.
  final Animation<double> progress;

  /// Seconds. The squeeze lasts as long as the steps on the card say. They
  /// name no rest; St Mark's LARS toolkit asks for at least ten seconds.
  static const double phase = 10;

  @override
  State<PelvicFloorAnimation> createState() => _PelvicFloorAnimationState();
}

class _PelvicFloorAnimationState extends State<PelvicFloorAnimation> {
  /// The figure and the frames of the close-up; empty until decoded.
  List<ui.Image> _images = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final images = [
      for (final name in const ['figure', 'close_up'])
        await _decode('assets/images/pelvic_floor/$name.webp'),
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
    for (final image in _images) {
      image.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: AspectRatio(
            aspectRatio: _PelvicFloorPainter.width / _PelvicFloorPainter.height,
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _PelvicFloorPainter(widget.progress, _images),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            spacing: 4,
            children: [
              AnimatedBuilder(
                animation: widget.progress,
                builder: (context, _) {
                  final bool squeezed = widget.progress.value < 0.5;
                  // Both lie on top of each other, so nothing below moves.
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      _phase(
                        l10n.recKegelSqueeze,
                        AppleStyle.stepsShown,
                        squeezed,
                      ),
                      _phase(l10n.recKegelRelax, AppleStyle.accent, !squeezed),
                    ],
                  );
                },
              ),
              Text(
                l10n.recKegelBreathe,
                style: AppleStyle.note,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _phase(String text, Color color, bool shown) {
    return AnimatedOpacity(
      opacity: shown ? 1 : 0,
      duration: motionDuration(context, 240),
      child: Text(
        text,
        style: AppleStyle.title.copyWith(color: color),
        textAlign: TextAlign.center,
      ),
    );
  }
}

/// Draws in units of a [width] by [height] picture, scaled to the panel.
class _PelvicFloorPainter extends CustomPainter {
  _PelvicFloorPainter(this.progress, this.images) : super(repaint: progress);

  final Animation<double> progress;
  final List<ui.Image> images;

  static const double width = 320;
  static const double height = 212;

  static const Rect _figure = Rect.fromLTWH(4, 6, 125, 200);

  /// The pelvic floor on the figure.
  static const Offset _spot = Offset(40, 127);

  static final Rect _closeUp = Rect.fromCircle(
    center: const Offset(226, 106),
    radius: 78,
  );

  /// The frames of the close-up, from relaxed to squeezed, lie in a square
  /// of [_grid] by [_grid].
  static const int _grid = 4;

  static const Color _muscle = Color(0xFFFF7A3A);

  @override
  void paint(Canvas canvas, Size size) {
    if (images.isEmpty) return;
    final [ui.Image figure, ui.Image frames] = images;
    canvas.scale(size.width / width);
    final Paint paint = Paint()..filterQuality = FilterQuality.medium;

    const double phase = PelvicFloorAnimation.phase;
    final double t = progress.value * 2 * phase;
    final double squeeze = _ease(t) - _ease((t - phase) / 1.5);

    _paintBeam(canvas);
    canvas.drawImageRect(figure, _whole(figure), _figure, paint);
    canvas.drawCircle(
      _spot,
      13,
      Paint()
        ..shader = ui.Gradient.radial(_spot, 13, [
          _muscle.withValues(alpha: 0.35 + 0.65 * squeeze),
          _muscle.withValues(alpha: 0),
        ]),
    );

    canvas.drawCircle(
      _closeUp.center,
      _closeUp.width / 2 + 5,
      Paint()..color = Colors.white,
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(_closeUp));
    // Two neighbouring frames fade into each other, so the movement is even.
    final double at = squeeze * (_grid * _grid - 1);
    final int frame = math.min(at.floor(), _grid * _grid - 2);
    canvas.drawImageRect(frames, _frame(frames, frame), _closeUp, paint);
    canvas.drawImageRect(
      frames,
      _frame(frames, frame + 1),
      _closeUp,
      paint..color = Colors.black.withValues(alpha: at - frame),
    );
    canvas.restore();

    final bool squeezed = t < phase;
    _paintTimer(
      canvas,
      seconds: squeezed ? t : t - phase,
      color: squeezed ? AppleStyle.stepsShown : AppleStyle.accent,
    );
  }

  /// Light falling from the spot on the figure to the edges of the close-up.
  void _paintBeam(Canvas canvas) {
    final Offset away = _spot - _closeUp.center;
    final double radius = _closeUp.width / 2 + 5;
    final double spread = math.acos(radius / away.distance);
    final Offset a = Offset.fromDirection(away.direction - spread, radius);
    final Offset b = Offset.fromDirection(away.direction + spread, radius);
    canvas.drawPath(
      Path()
        ..addPolygon([_spot, _closeUp.center + a, _closeUp.center + b], true),
      Paint()..color = AppleStyle.accent.withValues(alpha: 0.09),
    );
  }

  void _paintTimer(
    Canvas canvas, {
    required double seconds,
    required Color color,
  }) {
    final Rect ring = _closeUp.inflate(5);
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(ring, paint..color = AppleStyle.track);
    canvas.drawArc(
      ring,
      -math.pi / 2,
      2 * math.pi * seconds / PelvicFloorAnimation.phase,
      false,
      paint..color = color,
    );
    // The number stands in the empty space under the body.
    final TextPainter number = TextPainter(
      text: TextSpan(
        text: '${seconds.floor() + 1}',
        style: AppleStyle.number.copyWith(color: color),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    number.paint(
      canvas,
      Offset(_closeUp.center.dx, _closeUp.bottom - 15) -
          number.size.center(Offset.zero),
    );
    number.dispose();
  }

  static Rect _whole(ui.Image image) =>
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());

  static Rect _frame(ui.Image frames, int index) {
    final double side = frames.width / _grid;
    return Rect.fromLTWH(
      index % _grid * side,
      index ~/ _grid * side,
      side,
      side,
    );
  }

  static double _ease(double x) =>
      Curves.easeInOut.transform(x.clamp(0.0, 1.0));

  @override
  bool shouldRepaint(_PelvicFloorPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.images != images;
}
