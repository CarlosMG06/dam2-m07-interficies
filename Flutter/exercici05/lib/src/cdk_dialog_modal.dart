import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'cdk_theme_notifier.dart';

// Copyright © 2023 Albert Palacios. All Rights Reserved.
// Licensed under the BSD 3-clause license, see LICENSE file for details.

class CDKDialogModal extends StatefulWidget {
  final bool isAnimated;
  final bool animateContentResize;
  final bool isTranslucent;
  final VoidCallback? onHide;
  final String? title;
  final bool showCloseButton;
  final Widget child;

  const CDKDialogModal({
    super.key,
    this.isAnimated = false,
    this.animateContentResize = true,
    this.isTranslucent = false,
    this.onHide,
    this.title,
    this.showCloseButton = true,
    required this.child,
  });

  @override
  State<CDKDialogModal> createState() => _CDKDialogModalState();
}

class _CDKDialogModalState extends State<CDKDialogModal>
    with SingleTickerProviderStateMixin {
  static const int _animationMillis = 200;
  static const Duration _resizeAnimationDuration = Duration(milliseconds: 160);
  static const double _screenPadding = 10.0;
  static const double _chromePadding = 8.0;
  static const double _dialogRadius = 8.0;

  AnimationController? _animationController;
  Animation<double>? _scaleAnimation;

  @override
  void initState() {
    super.initState();

    if (widget.isAnimated) {
      _animationController = AnimationController(
        duration: const Duration(milliseconds: _animationMillis),
        vsync: this,
      );

      _scaleAnimation = CurvedAnimation(
        parent: _animationController!,
        curve: Curves.easeOutBack,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _animationController?.forward();
        }
      });
    }
  }

  @override
  void dispose() {
    _animationController?.dispose();
    super.dispose();
  }

  void hide() {
    widget.onHide?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = CDKThemeNotifier.of(context)!.changeNotifier;
    final mediaQuery = MediaQuery.maybeOf(context);
    final disableResizeAnimation = mediaQuery?.disableAnimations ?? false;

    final backgroundColor = !widget.isTranslucent
        ? theme.background
        : theme.isLight
            ? theme.background.withValues(alpha: 0.25)
            : theme.background.withValues(alpha: 0.5);

    final dialogContents = DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(_dialogRadius)),
      ),
      child: widget.child,
    );

    final rawDialogSurface = _CDKDialogModalSurface(
      chromePadding: _chromePadding,
      radius: _dialogRadius,
      colorBackground: backgroundColor,
      isLightTheme: theme.isLight,
      isTranslucent: widget.isTranslucent,
      title: widget.title,
      showCloseButton: widget.showCloseButton,
      onClose: widget.onHide,
      child: !widget.isTranslucent
          ? dialogContents
          : ClipRRect(
              borderRadius: const BorderRadius.all(
                Radius.circular(_dialogRadius),
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 7.5, sigmaY: 7.5),
                child: dialogContents,
              ),
            ),
    );

    // Constrain dialog height so it doesn't expand to fill the screen.
    final dialogSurface = ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 400.0),
      child: rawDialogSurface,
    );

    final resizeAnimatedDialog =
        !widget.animateContentResize || disableResizeAnimation
            ? dialogSurface
            : AnimatedSize(
                duration: _resizeAnimationDuration,
                curve: Curves.easeOut,
                alignment: Alignment.center,
                clipBehavior: Clip.hardEdge,
                child: dialogSurface,
              );

    final dialogBody = widget.isAnimated && _scaleAnimation != null
        ? ScaleTransition(
            scale: _scaleAnimation!,
            child: resizeAnimatedDialog,
          )
        : resizeAnimatedDialog;

    return Positioned.fill(
      child: Padding(
        padding: const EdgeInsets.all(_screenPadding),
        child: Align(
          alignment: Alignment.center,
          child: RepaintBoundary(
            child: dialogBody,
          ),
        ),
      ),
    );
  }
}

class _CDKDialogModalSurface extends StatelessWidget {
  const _CDKDialogModalSurface({
    required this.chromePadding,
    required this.radius,
    required this.colorBackground,
    required this.isLightTheme,
    required this.isTranslucent,
    required this.child,
    this.title,
    this.showCloseButton = true,
    this.onClose,
  });

  final double chromePadding;
  final double radius;
  final Color colorBackground;
  final bool isLightTheme;
  final bool isTranslucent;
  final Widget child;
  final String? title;
  final bool showCloseButton;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    // Paint the surface and stack interactive elements over it. Using
    // CustomPaint with a child Stack ensures the painted surface sizes to
    // the content, and overlays (title/close) can be positioned correctly.
    return CustomPaint(
      painter: _CDKDialogModalSurfacePainter(
        chromePadding: chromePadding,
        radius: radius,
        colorBackground: colorBackground,
        isLightTheme: isLightTheme,
        isTranslucent: isTranslucent,
      ),
      child: Stack(
        children: [
          // Content placed below the title bar
          Padding(
            padding: EdgeInsets.fromLTRB(
              chromePadding,
              chromePadding + _CDKDialogModalSurfacePainter.titleBarHeight,
              chromePadding,
              chromePadding,
            ),
            child: child,
          ),
          // Title bar contents (text + close button)
          if (title != null && title!.isNotEmpty)
            Positioned(
              left: chromePadding + 8.0,
              top: chromePadding,
              right: chromePadding + (showCloseButton ? 44.0 : 8.0),
              height: _CDKDialogModalSurfacePainter.titleBarHeight,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  title!,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                    color: Color(0xFFFFFFFF),
                  ),
                ),
              ),
            ),
          if (showCloseButton)
            Positioned(
              right: chromePadding + 8.0,
              top: chromePadding + 4.0,
              width: 28.0,
              height: 20.0,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  // Call provided onClose callback (wired to modal's onHide)
                  onClose?.call();
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFE81123),
                    borderRadius: BorderRadius.circular(3.0),
                    border: Border.all(color: const Color(0xFF7A0B12)),
                  ),
                  child: Center(
                    child: Text(
                      '×',
                      style: TextStyle(
                        color: const Color(0xFFFFFFFF),
                        fontSize: 14,
                        height: 1.0,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CDKDialogModalSurfacePainter extends CustomPainter {
  const _CDKDialogModalSurfacePainter({
    required this.chromePadding,
    required this.radius,
    required this.colorBackground,
    required this.isLightTheme,
    required this.isTranslucent,
  });

  final double chromePadding;
  final double radius;
  final Color colorBackground;
  final bool isLightTheme;
  final bool isTranslucent;

  // Height reserved for the title bar painted at the top of the dialog.
  static const double titleBarHeight = 28.0;

  @override
  void paint(Canvas canvas, Size size) {
    final contentWidth = math.max(0.0, size.width - (chromePadding * 2));
    final contentHeight = math.max(0.0, size.height - (chromePadding * 2));
    final contourRect = Rect.fromLTWH(
      chromePadding,
      chromePadding,
      contentWidth,
      contentHeight,
    );

    // Draw the main window surface with rounded corners
    final paintBack = Paint()
      ..color = colorBackground
      ..style = PaintingStyle.fill;
    final outerRRect =
        RRect.fromRectAndRadius(contourRect, Radius.circular(radius));
    canvas.drawRRect(outerRRect, paintBack);

    // Draw the title bar (blue gradient) at the top, with rounded top corners
    final titleBarRect = Rect.fromLTWH(
      contourRect.left,
      contourRect.top,
      contourRect.width,
      titleBarHeight,
    );
    final titleRRect = RRect.fromRectAndCorners(
      titleBarRect,
      topLeft: Radius.circular(radius),
      topRight: Radius.circular(radius),
    );

    // XP-like blue gradient for title bar
    final titleGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: isTranslucent
          ? [Color(0xCC0B57A3), Color(0xCC2B86D6)]
          : [Color(0xFF0B57A3), Color(0xFF2B86D6)],
    ).createShader(titleBarRect);
    final paintTitle = Paint()..shader = titleGradient;
    canvas.drawRRect(titleRRect, paintTitle);

    // Content background should be white or translucent white
    final contentRect = Rect.fromLTWH(
      contourRect.left,
      contourRect.top + titleBarHeight,
      contourRect.width,
      math.max(0.0, contourRect.height - titleBarHeight),
    );
    final contentRRect = RRect.fromRectAndCorners(
      contentRect,
      bottomLeft: Radius.circular(radius),
      bottomRight: Radius.circular(radius),
    );
    final contentPaint = Paint()
      ..color =
          isTranslucent ? const Color(0x99FFFFFF) : const Color(0xFFFFFFFF);
    canvas.drawRRect(contentRRect, contentPaint);

    // Draw a subtle inner bevel between title and content
    final bevelPaint = Paint()
      ..color = isLightTheme ? const Color(0x66FFFFFF) : const Color(0x88000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(titleBarRect.left, titleBarRect.bottom),
        Offset(titleBarRect.right, titleBarRect.bottom), bevelPaint);

    // Draw outer border
    final paintBorder = Paint()
      ..strokeWidth = 1.0
      ..color = const Color(0xFF5A5F63)
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(outerRRect, paintBorder);
  }

  @override
  bool shouldRepaint(covariant _CDKDialogModalSurfacePainter oldDelegate) {
    return chromePadding != oldDelegate.chromePadding ||
        radius != oldDelegate.radius ||
        colorBackground != oldDelegate.colorBackground ||
        isLightTheme != oldDelegate.isLightTheme;
  }
}
