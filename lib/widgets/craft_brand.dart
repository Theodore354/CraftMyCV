import 'package:flutter/material.dart';

const craftAqua = Color(0xFF50E5D2);
const craftMidnight = Color(0xFF091426);
const craftPanel = Color(0xFF14243A);
const craftMuted = Color(0xFFA9B9CA);

final craftTheme = ThemeData(
  useMaterial3: true,
  colorScheme: const ColorScheme.dark(
    primary: craftAqua,
    onPrimary: craftMidnight,
    surface: craftPanel,
    onSurface: Color(0xFFF1F5F9),
    onSurfaceVariant: craftMuted,
    outline: Color(0xFF7890A7),
  ),
  scaffoldBackgroundColor: craftMidnight,
  appBarTheme: const AppBarTheme(
    backgroundColor: craftMidnight,
    foregroundColor: Color(0xFFF1F5F9),
    surfaceTintColor: Colors.transparent,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 52),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
  ),
  inputDecorationTheme: const InputDecorationTheme(
    filled: true,
    fillColor: craftPanel,
    border: OutlineInputBorder(),
  ),
);

final craftLightTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.light,
  colorScheme: const ColorScheme.light(
    primary: Color(0xFF00695F),
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: Color(0xFF112639),
    onSurfaceVariant: Color(0xFF4D6574),
    outline: Color(0xFF8399A3),
  ),
  scaffoldBackgroundColor: const Color(0xFFF2F6F5),
  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0xFFF2F6F5),
    foregroundColor: Color(0xFF112639),
    surfaceTintColor: Colors.transparent,
  ),
  filledButtonTheme: craftTheme.filledButtonTheme,
  textButtonTheme: craftTheme.textButtonTheme,
  inputDecorationTheme: const InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(),
  ),
);

InputDecoration craftFieldDecoration(
  BuildContext context,
  String label, {
  String? hint,
  Widget? suffixIcon,
}) {
  final colors = Theme.of(context).colorScheme;
  final shape = OutlineInputBorder(borderRadius: BorderRadius.circular(12));
  return InputDecoration(
    labelText: label,
    hintText: hint,
    suffixIcon: suffixIcon,
    floatingLabelBehavior: FloatingLabelBehavior.always,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    border: shape,
    enabledBorder: shape.copyWith(
      borderSide: BorderSide(color: colors.outline.withValues(alpha: .66)),
    ),
    focusedBorder: shape.copyWith(
      borderSide: BorderSide(color: colors.primary, width: 2),
    ),
  );
}

class CraftWordmark extends StatelessWidget {
  const CraftWordmark({super.key, this.titleSize = 17});
  final double titleSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 32,
          height: 32,
          child: CustomPaint(painter: _CvMark()),
        ),
        const SizedBox(width: 9),
        Flexible(
          child: Text(
            'Craft My CV',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: titleSize, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _CvMark extends CustomPainter {
  const _CvMark();
  @override
  void paint(Canvas canvas, Size size) {
    const navy = Color(0xFF0F172A);
    const aqua = Color(0xFF5EEAD4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(9)),
      Paint()..color = navy,
    );
    canvas.save();
    canvas.scale(size.width / 108, size.height / 108);
    final stroke = Paint()
      ..color = aqua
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
        ..lineTo(50, 62)
        ..moveTo(58, 68)
        ..lineTo(67, 77)
        ..lineTo(86, 58),
      stroke,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CvMark oldDelegate) => false;
}

class CraftBottomBar extends StatelessWidget {
  const CraftBottomBar({
    super.key,
    required this.primary,
    this.secondary,
    this.secondaryFirst = false,
  });
  final Widget primary;
  final Widget? secondary;
  final bool secondaryFirst;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (secondary == null) {
                return SizedBox(
                  width: double.infinity,
                  child: CraftPressResponse(child: primary),
                );
              }
              if (constraints.maxWidth < 300 ||
                  MediaQuery.textScalerOf(context).scale(16) > 24) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CraftPressResponse(child: primary),
                    const SizedBox(height: 6),
                    secondary!,
                  ],
                );
              }
              return Row(
                children: secondaryFirst
                    ? [
                        secondary!,
                        const SizedBox(width: 12),
                        Expanded(child: CraftPressResponse(child: primary)),
                      ]
                    : [
                        Expanded(child: CraftPressResponse(child: primary)),
                        const SizedBox(width: 12),
                        secondary!,
                      ],
              );
            },
          ),
        ),
      ),
    ),
  );
}

/// Pointer-only polish: the child still owns tap, keyboard, and accessibility.
class CraftPressResponse extends StatefulWidget {
  const CraftPressResponse({super.key, required this.child});
  final Widget child;

  @override
  State<CraftPressResponse> createState() => _CraftPressResponseState();
}

class _CraftPressResponseState extends State<CraftPressResponse> {
  int? _pointer;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return Listener(
      onPointerDown: (event) => setState(() => _pointer = event.pointer),
      onPointerUp: (event) {
        if (_pointer == event.pointer) setState(() => _pointer = null);
      },
      onPointerCancel: (event) {
        if (_pointer == event.pointer) setState(() => _pointer = null);
      },
      child: AnimatedScale(
        scale: _pointer == null ? 1 : .985,
        duration: const Duration(milliseconds: 105),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
