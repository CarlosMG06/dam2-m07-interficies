import 'package:flutter/cupertino.dart';
import 'cdk_theme_notifier.dart';
import 'cdk_theme.dart';

// Copyright © 2023 Albert Palacios. All Rights Reserved.
// Licensed under the BSD 3-clause license, see LICENSE file for details.

class CDKButtonRadio extends StatelessWidget {
  final bool isSelected;
  final ValueChanged<bool>? onSelected;
  final double size;
  final Widget child;

  const CDKButtonRadio({
    super.key,
    this.isSelected = false,
    this.onSelected,
    this.size = 16.0,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    CDKTheme theme = CDKThemeNotifier.of(context)!.changeNotifier;

    return GestureDetector(
      onTap: () {
        onSelected?.call(!isSelected);
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: CDKButtonRadioPainter(
              colorAccent: theme.accent,
              isSelected: isSelected,
              hasAppFocus: theme.isAppFocused,
              size: size,
              isLightTheme: theme.isLight,
            ),
          ),
          const SizedBox(width: 4),
          Baseline(
            baseline: size / 1.5,
            baselineType: TextBaseline.alphabetic,
            child: child is Text
                ? Text(
                    (child as Text).data!,
                    style: (child as Text).style?.copyWith(fontSize: 14) ??
                        const TextStyle(fontSize: 14),
                  )
                : child,
          ),
        ],
      ),
    );
  }
}

class CDKButtonRadioPainter extends CustomPainter {
  final Color colorAccent;
  final bool isSelected;
  final bool hasAppFocus;
  final double size;
  final bool isLightTheme;

  CDKButtonRadioPainter({
    required this.colorAccent,
    required this.isSelected,
    required this.hasAppFocus,
    required this.size,
    required this.isLightTheme,
  });

  @override
  void paint(Canvas canvas, Size size) {
    double radius = size.width / 2;
    double innerRadius = size.width * 0.32;
    Offset center = Offset(size.width / 2, size.height / 2);

    Paint paint = Paint()
      ..style = PaintingStyle.fill
      ..color = CDKTheme.white;
    canvas.drawCircle(center, radius, paint);

    paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = hasAppFocus ? colorAccent : CDKTheme.grey600;
    canvas.drawCircle(center, radius, paint);

    if (isSelected) {
      paint = Paint()
        ..style = PaintingStyle.fill
        ..color = colorAccent;
      canvas.drawCircle(center, innerRadius, paint);

      paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = CDKTheme.white;
      canvas.drawCircle(center, innerRadius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CDKButtonRadioPainter oldDelegate) {
    return oldDelegate.colorAccent != colorAccent ||
        oldDelegate.isSelected != isSelected ||
        oldDelegate.hasAppFocus != hasAppFocus ||
        oldDelegate.isLightTheme != isLightTheme ||
        oldDelegate.size != size;
  }
}
