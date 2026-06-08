import 'package:flutter/cupertino.dart';
import 'cdk_theme_notifier.dart';
import 'cdk_theme.dart';

// Copyright © 2023 Albert Palacios. All Rights Reserved.
// Licensed under the BSD 3-clause license, see LICENSE file for details.

class CDKButtonCheckBox extends StatelessWidget {
  final bool value;
  final double size;
  final ValueChanged<bool>? onChanged;

  const CDKButtonCheckBox({
    super.key,
    required this.value,
    this.onChanged,
    this.size = 16.0,
  });

  @override
  Widget build(BuildContext context) {
    CDKTheme themeManager = CDKThemeNotifier.of(context)!.changeNotifier;

    double boxSize = size;

    return GestureDetector(
      onTap: () {
        onChanged?.call(!value);
      },
      child: CustomPaint(
        size: Size(boxSize, boxSize),
        painter: CDKButtonCheckBoxPainter(
          colorAccent: themeManager.accent,
          colorAccent200: themeManager.accent200,
          colorBackgroundSecondary0: themeManager.backgroundSecondary0,
          isSelected: value,
          hasAppFocus: themeManager.isAppFocused,
          size: boxSize,
          isLightTheme: themeManager.isLight,
        ),
      ),
    );
  }
}

class CDKButtonCheckBoxPainter extends CustomPainter {
  final Color colorAccent;
  final Color colorAccent200;
  final Color colorBackgroundSecondary0;
  final bool isSelected;
  final bool hasAppFocus;
  final double size;

  final bool isLightTheme;

  CDKButtonCheckBoxPainter({
    required this.colorAccent,
    required this.colorAccent200,
    required this.colorBackgroundSecondary0,
    required this.isSelected,
    required this.hasAppFocus,
    required this.size,
    required this.isLightTheme,
  });

  /// Draws a shadow around the checkbox to provide visual depth
  void drawShadow(Canvas canvas, Size size, Rect rect) {
    /// Define the path for the rounded square
    Path squarePath = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(4)));

    /// Restrict the shadow painting to the checkbox area
    canvas.clipPath(squarePath);

    /// Create a Paint object for the shadow
    Paint shadowPaint = Paint();

    /// Offset the shadow based on the theme
    Offset shadowOffset = const Offset(0, 0);
    if (isLightTheme) {
      shadowOffset = const Offset(0, -10);
      shadowPaint = Paint()
        ..color = CDKTheme.black.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    } else {
      shadowOffset = const Offset(0, -8);
      shadowPaint = Paint()
        ..color = CDKTheme.black.withValues(alpha: 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    }

    // Draw shadow
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            rect.shift(shadowOffset), const Radius.circular(4)),
        shadowPaint);

    // Restore drawing clip
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width, size.height));
  }

  @override
  void paint(Canvas canvas, Size size) {
    Rect squareRect = Rect.fromCenter(
        center: Offset(size.width / 2, size.height / 2),
        width: size.width,
        height: size.height);

    // Windows XP style: white background, black border
    Paint paint = Paint()
      ..style = PaintingStyle.fill
      ..color = CDKTheme.white;
    canvas.drawRect(squareRect, paint);

    // Black border
    paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = CDKTheme.black;
    canvas.drawRect(squareRect, paint);

    if (isSelected) {
      // Draw checkmark
      Color selectColor = CDKTheme.black;
      paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = selectColor;

      // Simple checkmark path
      Path checkPath = Path();
      checkPath.moveTo(size.width * 0.2, size.height * 0.5);
      checkPath.lineTo(size.width * 0.4, size.height * 0.7);
      checkPath.lineTo(size.width * 0.8, size.height * 0.3);
      canvas.drawPath(checkPath, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CDKButtonCheckBoxPainter oldDelegate) {
    return oldDelegate.colorAccent != colorAccent ||
        oldDelegate.colorAccent200 != colorAccent200 ||
        oldDelegate.colorBackgroundSecondary0 != colorBackgroundSecondary0 ||
        oldDelegate.isSelected != isSelected ||
        oldDelegate.hasAppFocus != hasAppFocus ||
        oldDelegate.size != size;
  }
}
