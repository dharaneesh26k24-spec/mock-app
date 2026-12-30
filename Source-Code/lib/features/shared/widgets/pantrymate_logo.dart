import 'package:flutter/material.dart';
import 'package:pantrymate/core/theme/app_colors.dart';

/// Original PantryMate brand mark combining a grocery basket and pantry items.
class PantryMateLogo extends StatelessWidget {
  const PantryMateLogo({
    super.key,
    this.size = 44,
    this.showBadge = true,
    this.badgeColor = AppColors.forest,
    this.inverted = false,
  });

  final double size;
  final bool showBadge;
  final Color badgeColor;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final artwork = CustomPaint(
      size: Size.square(showBadge ? size * 0.7 : size),
      painter: _PantryMateLogoPainter(inverted: inverted),
    );

    if (!showBadge) {
      return SizedBox.square(dimension: size, child: Center(child: artwork));
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: badgeColor,
        borderRadius: BorderRadius.circular(size * 0.34),
        boxShadow: [
          BoxShadow(
            color: AppColors.forest.withOpacity(inverted ? 0.12 : 0.16),
            blurRadius: size * 0.28,
            offset: Offset(0, size * 0.1),
          ),
        ],
      ),
      child: Center(child: artwork),
    );
  }
}

class _PantryMateLogoPainter extends CustomPainter {
  const _PantryMateLogoPainter({required this.inverted});

  final bool inverted;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final basketColor = inverted ? AppColors.forest : AppColors.cream;
    final weaveColor =
        inverted ? AppColors.sage.withOpacity(0.55) : AppColors.forestDark.withOpacity(0.18);
    final handleColor = inverted ? AppColors.forestDark : AppColors.sage;
    final jarBodyColor = inverted ? AppColors.sage : AppColors.white;
    final leafColor = inverted ? AppColors.forestSoft : const Color(0xFF9CCB9A);
    final orangeColor = AppColors.orange;
    final orangeDark = AppColors.orangeDark;

    // Basket curved handle behind the food items
    final handlePaint = Paint()
      ..color = handleColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.068
      ..strokeCap = StrokeCap.round;
    final handlePath = Path()
      ..moveTo(w * 0.26, h * 0.48)
      ..cubicTo(
        w * 0.26,
        h * 0.11,
        w * 0.74,
        h * 0.11,
        w * 0.74,
        h * 0.48,
      );
    canvas.drawPath(handlePath, handlePaint);

    // 1. Pantry jar peeking on the left
    final jarRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.24, h * 0.28, w * 0.22, h * 0.26),
      Radius.circular(w * 0.055),
    );
    canvas.drawRRect(jarRect, Paint()..color = jarBodyColor);
    // Jar label band
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.26, h * 0.37, w * 0.18, h * 0.085),
        Radius.circular(w * 0.025),
      ),
      Paint()..color = orangeColor.withOpacity(0.85),
    );
    // Jar lid
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.26, h * 0.23, w * 0.18, h * 0.062),
        Radius.circular(w * 0.025),
      ),
      Paint()..color = orangeDark,
    );

    // 2. Round orange produce peeking in the middle-right
    canvas.drawCircle(
      Offset(w * 0.56, h * 0.41),
      w * 0.11,
      Paint()..color = orangeColor,
    );

    // 3. Leafy produce sprigs rising behind the right side
    final leafPaint = Paint()..color = leafColor;
    final leftLeaf = Path()
      ..moveTo(w * 0.67, h * 0.42)
      ..quadraticBezierTo(w * 0.59, h * 0.27, w * 0.68, h * 0.19)
      ..quadraticBezierTo(w * 0.74, h * 0.29, w * 0.67, h * 0.42);
    canvas.drawPath(leftLeaf, leafPaint);

    final rightLeaf = Path()
      ..moveTo(w * 0.69, h * 0.44)
      ..quadraticBezierTo(w * 0.77, h * 0.30, w * 0.86, h * 0.33)
      ..quadraticBezierTo(w * 0.81, h * 0.44, w * 0.69, h * 0.44);
    canvas.drawPath(rightLeaf, leafPaint);

    // Tiny carrot tip peeking on far right
    final carrotPath = Path()
      ..moveTo(w * 0.62, h * 0.49)
      ..lineTo(w * 0.74, h * 0.31)
      ..lineTo(w * 0.80, h * 0.49)
      ..close();
    canvas.drawPath(carrotPath, Paint()..color = orangeDark);

    // 4. Grocery basket body (rounded trapezoid)
    final bodyPath = Path()
      ..moveTo(w * 0.14, h * 0.52)
      ..lineTo(w * 0.86, h * 0.52)
      ..lineTo(w * 0.77, h * 0.84)
      ..quadraticBezierTo(w * 0.75, h * 0.89, w * 0.68, h * 0.89)
      ..lineTo(w * 0.32, h * 0.89)
      ..quadraticBezierTo(w * 0.25, h * 0.89, w * 0.23, h * 0.84)
      ..close();
    canvas.drawPath(bodyPath, Paint()..color = basketColor);

    // Basket top rim lip
    final rimRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.10, h * 0.46, w * 0.80, h * 0.095),
      Radius.circular(w * 0.048),
    );
    canvas.drawRRect(rimRect, Paint()..color = basketColor);

    // Subtle rim separator line
    final weavePaint = Paint()
      ..color = weaveColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.032
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.18, h * 0.555),
      Offset(w * 0.82, h * 0.555),
      weavePaint,
    );

    // Vertical basket weave ribs
    canvas.drawLine(
      Offset(w * 0.36, h * 0.635),
      Offset(w * 0.38, h * 0.81),
      weavePaint,
    );
    canvas.drawLine(
      Offset(w * 0.50, h * 0.635),
      Offset(w * 0.50, h * 0.81),
      weavePaint,
    );
    canvas.drawLine(
      Offset(w * 0.64, h * 0.635),
      Offset(w * 0.62, h * 0.81),
      weavePaint,
    );

    // Horizontal weave line accent
    canvas.drawLine(
      Offset(w * 0.27, h * 0.72),
      Offset(w * 0.73, h * 0.72),
      weavePaint..strokeWidth = w * 0.024,
    );
  }

  @override
  bool shouldRepaint(covariant _PantryMateLogoPainter oldDelegate) =>
      oldDelegate.inverted != inverted;
}
