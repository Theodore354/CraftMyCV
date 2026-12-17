import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A single cold-launch flourish. The real app starts immediately beneath it.
class CraftLaunchReveal extends StatefulWidget {
  const CraftLaunchReveal({super.key, required this.child});
  final Widget child;

  static const duration = Duration(milliseconds: 620);

  @override
  State<CraftLaunchReveal> createState() => _CraftLaunchRevealState();
}

class _CraftLaunchRevealState extends State<CraftLaunchReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock =
      AnimationController(vsync: this, duration: CraftLaunchReveal.duration)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted) {
            setState(() => _finished = true);
          }
        });
  bool _finished = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_finished) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      if (_started) _clock.stop();
      _finished = true;
    } else if (!_started) {
      _started = true;
      _clock.forward();
    }
  }

  @override
  void dispose() {
    // Accessing a late controller here also covers the no-motion path.
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keep the child's slot stable even when removing the launch layer.
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (!_finished)
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: AnimatedBuilder(
                  animation: _clock,
                  builder: (context, _) => _LaunchFrame(time: _clock.value),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

const _midnight = Color(0xff0f172a);
const _aqua = Color(0xff5eead4);

double _progress(
  double time,
  double start,
  double end, [
  Curve curve = Curves.easeOutCubic,
]) => curve.transform(((time - start) / (end - start)).clamp(0.0, 1.0));

class _LaunchFrame extends StatelessWidget {
  const _LaunchFrame({required this.time});
  final double time;

  @override
  Widget build(BuildContext context) {
    final settle = _progress(time, .62, 1);
    final appear = _progress(time, .2, .59);
    final bloom = _progress(time, .03, .57);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Opacity(
        key: const ValueKey('craft-launch-overlay'),
        opacity: 1 - settle,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _midnight,
            gradient: RadialGradient(
              center: const Alignment(0, -.1),
              radius: .61,
              colors: [
                Color.lerp(_midnight, const Color(0xff114449), bloom * .84)!,
                _midnight,
              ],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: Transform.translate(
                offset: Offset(0, -10 * settle),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox.square(
                        dimension: 112,
                        child: CustomPaint(
                          painter: _LaunchMark(
                            document: _progress(time, 0, .43),
                            check: _progress(time, .28, .63),
                            bloom: bloom,
                          ),
                        ),
                      ),
                      Opacity(
                        opacity: appear,
                        child: Text(
                          'Craft My CV',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.65,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LaunchMark extends CustomPainter {
  const _LaunchMark({
    required this.document,
    required this.check,
    required this.bloom,
  });
  final double document, check, bloom;

  void _draw(Canvas canvas, Path path, Paint stroke, double progress) {
    final parts = path.computeMetrics().toList(growable: false);
    var left =
        parts.fold<double>(0, (sum, part) => sum + part.length) * progress;
    for (final part in parts) {
      if (left <= 0) break;
      canvas.drawPath(
        part.extractPath(0, left.clamp(0.0, part.length)),
        stroke,
      );
      left -= part.length;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 108, size.height / 108);
    final halo = Paint()
      ..color = _aqua.withValues(alpha: .12 * bloom)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(const Offset(54, 54), 41 + 10 * bloom, halo);
    final stroke = Paint()
      ..color = _aqua
      ..strokeWidth = 5.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    _draw(
      canvas,
      Path()
        ..moveTo(54, 82)
        ..lineTo(33, 82)
        ..lineTo(30, 79)
        ..lineTo(30, 29)
        ..lineTo(33, 26)
        ..lineTo(59, 26)
        ..lineTo(75, 42)
        ..lineTo(75, 51)
        ..moveTo(59, 26)
        ..lineTo(59, 40)
        ..lineTo(61, 42)
        ..lineTo(75, 42)
        ..moveTo(41, 51)
        ..lineTo(60, 51)
        ..moveTo(41, 62)
        ..lineTo(50, 62),
      stroke,
      document,
    );
    _draw(
      canvas,
      Path()
        ..moveTo(58, 68)
        ..lineTo(67, 77)
        ..lineTo(86, 58),
      stroke,
      check,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LaunchMark oldDelegate) =>
      document != oldDelegate.document ||
      check != oldDelegate.check ||
      bloom != oldDelegate.bloom;
}
