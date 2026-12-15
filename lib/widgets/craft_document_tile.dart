import 'package:flutter/material.dart';

/// A small paper surface shared by the draft card and live PDF preview.
class CraftDocumentPaper extends StatelessWidget {
  const CraftDocumentPaper({super.key, this.image, this.width = 68});
  final Widget? image;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: AspectRatio(
      aspectRatio: .707,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: const Color(0xFFD5E2E2)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: image ?? const CustomPaint(painter: _PaperLines()),
        ),
      ),
    ),
  );
}

class _PaperLines extends CustomPainter {
  const _PaperLines();

  @override
  void paint(Canvas canvas, Size size) {
    void line(double x, double y, double w, double h, Color color) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            x * size.width,
            y * size.height,
            w * size.width,
            h * size.height,
          ),
          const Radius.circular(2),
        ),
        Paint()..color = color,
      );
    }

    line(.12, .12, .38, .07, const Color(0xFF127767));
    line(.12, .23, .60, .025, const Color(0xFFAAC6C2));
    line(.12, .36, .24, .035, const Color(0xFF527570));
    for (var i = 0; i < 3; i++) {
      line(
        .12,
        .44 + i * .08,
        i == 2 ? .56 : .74,
        .023,
        const Color(0xFFD1E0DE),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PaperLines oldDelegate) => false;
}
