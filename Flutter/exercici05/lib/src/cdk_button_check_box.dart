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
  final bool isSelected;
  final bool hasAppFocus;
  final double size;
  final bool isLightTheme;

  CDKButtonCheckBoxPainter({
    required this.colorAccent,
    required this.isSelected,
    required this.hasAppFocus,
    required this.size,
    required this.isLightTheme,
  });

  @override
  void paint(Canvas canvas, Size size) {
    Rect squareRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: size.width,
      height: size.height,
    );

    const double cornerRadius = 4.0;

    Paint paint = Paint()
      ..style = PaintingStyle.fill
      ..color = CDKTheme.white;
    canvas.drawRRect(
      RRect.fromRectAndRadius(squareRect, const Radius.circular(cornerRadius)),
      paint,
    );

    paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = hasAppFocus ? colorAccent : CDKTheme.grey600;
    canvas.drawRRect(
      RRect.fromRectAndRadius(squareRect, const Radius.circular(cornerRadius)),
      paint,
    );

    if (isSelected) {
      Rect innerRect = squareRect.deflate(3.0);
      paint = Paint()
        ..style = PaintingStyle.fill
        ..color = colorAccent;
      canvas.drawRRect(
        RRect.fromRectAndRadius(innerRect, const Radius.circular(2.5)),
        paint,
      );

      paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = CDKTheme.white;
      Path checkPath = Path();
      checkPath.moveTo(size.width * 0.22, size.height * 0.52);
      checkPath.lineTo(size.width * 0.43, size.height * 0.72);
      checkPath.lineTo(size.width * 0.8, size.height * 0.28);
      canvas.drawPath(checkPath, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CDKButtonCheckBoxPainter oldDelegate) {
    return oldDelegate.colorAccent != colorAccent ||
        oldDelegate.isSelected != isSelected ||
        oldDelegate.hasAppFocus != hasAppFocus ||
        oldDelegate.size != size;
  }
}
