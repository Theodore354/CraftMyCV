import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A single cold-launch flourish. The real app starts immediately beneath it.
class CraftLaunchReveal extends StatefulWidget {
  const CraftLaunchReveal({
    super.key,
    required this.child,
    this.firstFrameReady,
  });
  final Widget child;

  /// In the live app, wait until the logo has been drawn before moving it.
  final Future<void>? firstFrameReady;

  static const duration = Duration(milliseconds: 1150);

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
      final ready = widget.firstFrameReady;
      if (ready == null) {
        _clock.forward();
      } else {
        ready.then((_) {
          if (mounted && !_finished) _clock.forward();
        });
      }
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
    final settle = _progress(time, .71, 1);
    final bloom = _progress(time, .02, .54);
    final wobble = TweenSequence<double>([
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 8),
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -.17), weight: 15),
      TweenSequenceItem(tween: Tween(begin: -.17, end: .14), weight: 16),
      TweenSequenceItem(tween: Tween(begin: .14, end: -.07), weight: 14),
      TweenSequenceItem(tween: Tween(begin: -.07, end: .025), weight: 10),
      TweenSequenceItem(tween: Tween(begin: .025, end: 0.0), weight: 8),
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 29),
    ]).transform(time);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Opacity(
        key: const ValueKey('craft-launch-overlay'),
        opacity: 1 - settle,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _midnight,
            gradient: RadialGradient(
              radius: .61,
              colors: [
                Color.lerp(_midnight, const Color(0xff145854), bloom * .85)!,
                _midnight,
              ],
            ),
          ),
          child: Center(
            child: Transform.rotate(
              key: const ValueKey('craft-launch-logo'),
              angle: wobble,
              child: Transform.scale(
                scale: 1 + .09 * bloom - .04 * settle,
                child: SizedBox.square(
                  dimension: 160,
                  child: CustomPaint(painter: _LaunchMark(bloom: bloom)),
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
  const _LaunchMark({required this.bloom});
  final double bloom;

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
    canvas.drawPath(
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
    );
    canvas.drawPath(
      Path()
        ..moveTo(58, 68)
        ..lineTo(67, 77)
        ..lineTo(86, 58),
      stroke,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LaunchMark oldDelegate) => bloom != oldDelegate.bloom;
}
