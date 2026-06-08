import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'cdk_theme_notifier.dart';
import 'cdk_theme.dart';

// Copyright © 2023 Albert Palacios. All Rights Reserved.
// Licensed under the BSD 3-clause license, see LICENSE file for details.

class CDKProgressBar extends StatefulWidget {
  final double value;
  final bool isIndeterminate;
  final bool isRunning;

  const CDKProgressBar({
    super.key,
    this.value = 0.0,
    this.isIndeterminate = false,
    this.isRunning = false,
  });

  @override
  State<CDKProgressBar> createState() => _CDKProgressBarState();
}

class _CDKProgressBarState extends State<CDKProgressBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _progressAnimation; // Animació per al progrés
  Timer? _timer;
  final int _animationMillis = 500;
  final int _animationMillisIndeterminate = 2500;

  @override
  void initState() {
    super.initState();

    if (widget.value < 0 || widget.value > 1) {
      throw Exception(
          "_CDKProgressBarState initState: value must be between 0 and 1");
    }

    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _animationMillis),
    );

    _progressAnimation = Tween<double>(
      begin: 0.0,
      end: widget.value,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.linear,
    ))
      ..addListener(() {
        setState(() {});
      });

    if (!widget.isIndeterminate) {
      _controller.value = widget.value;
    }

    if (widget.isIndeterminate && widget.isRunning) {
      startIndeterminateAnimation();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(CDKProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    super.didUpdateWidget(oldWidget);
    if (widget.isIndeterminate != oldWidget.isIndeterminate ||
        widget.isRunning != oldWidget.isRunning) {
      if (widget.isIndeterminate && widget.isRunning) {
        startIndeterminateAnimation();
      } else {
        stopIndeterminateAnimation();
      }
    } else if (!widget.isIndeterminate) {
      if (oldWidget.value >= 0.95 && widget.value <= 0.05) {
        // Si el canvi és de 100 a 0, actualitza directament el progress sense animació
        _controller.value = 0.0;
        _controller.duration = const Duration(milliseconds: 0);
        _progressAnimation =
            Tween<double>(begin: 0.0, end: 0.0).animate(_controller);
      } else if (widget.value != oldWidget.value) {
        // En cas contrari, crea una nova Tween i inicia l'animació
        _controller.duration = Duration(milliseconds: _animationMillis);
        var tween =
            Tween<double>(begin: _progressAnimation.value, end: widget.value);
        _progressAnimation = tween.animate(_controller)
          ..addListener(() {
            setState(() {});
          });
        _controller.forward(from: 0.0);
      }
    }
  }

  void startIndeterminateAnimation() {
    _controller.duration =
        Duration(milliseconds: _animationMillisIndeterminate);
    _timer?.cancel();
    _timer = Timer(Duration.zero, () {
      _controller.forward();
    });

    _controller.addStatusListener(_statusListener);
  }

  void stopIndeterminateAnimation() {
    _timer?.cancel();
    _controller.stop();
    _controller.removeStatusListener(_statusListener);
    _controller.reset();
    _controller.duration = Duration(milliseconds: _animationMillis);
  }

  void _statusListener(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _controller.reverse();
    } else if (status == AnimationStatus.dismissed) {
      _controller.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    CDKTheme theme = CDKThemeNotifier.of(context)!.changeNotifier;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          painter: _CDKProgressBarPainter(
              colorAccent: theme.accent,
              backgroundColor: theme.backgroundSecondary1,
              progress: widget.isIndeterminate
                  ? _controller.value
                  : _progressAnimation.value,
              isIndeterminate: widget.isIndeterminate,
              isIndeterminateAnimating:
                  widget.isIndeterminate && widget.isRunning,
              hasAppFocus: theme.isAppFocused),
          child: child,
        );
      },
      child: Container(), // Aquest és el child que no es reconstruirà
    );
  }
}

class _CDKProgressBarPainter extends CustomPainter {
  final Color colorAccent;
  final Color backgroundColor;
  final double progress;
  final bool isIndeterminate;
  final bool isIndeterminateAnimating;
  final bool hasAppFocus;

  _CDKProgressBarPainter(
      {required this.colorAccent,
      required this.backgroundColor,
      required this.progress,
      required this.isIndeterminate,
      this.isIndeterminateAnimating = false,
      this.hasAppFocus = true});

  @override
  void paint(Canvas canvas, Size size) {
    Paint backgroundPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill;

    Paint progressPaint = Paint()
      ..color = hasAppFocus ? colorAccent : CDKTheme.grey
      ..style = PaintingStyle.fill;

    // Calcula l'alçada i la posició vertical centrada de la barra
    const double barHeight = 6.0;
    final double verticalOffset = (size.height - barHeight) / 2;
    const double segmentSize = barHeight;
    const double segmentSpacing = 2.0;
    const double segmentAdvance = segmentSize + segmentSpacing;

    // Dibuixa el fons de la barra
    Rect backgroundRect = Rect.fromLTWH(
      0,
      verticalOffset,
      size.width,
      barHeight,
    );
    canvas.drawRect(backgroundRect, backgroundPaint);

    Paint segmentBorderPaint = Paint()
      ..color = CDKTheme.grey600
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final int segmentCount = (size.width / segmentAdvance).floor();
    if (segmentCount == 0) {
      return;
    }

    List<bool> activeSegments = List<bool>.filled(segmentCount, false);
    if (isIndeterminate && isIndeterminateAnimating) {
      const int activeSegmentCount = 3;
      final int maxStartIndex =
          (segmentCount - activeSegmentCount).clamp(0, segmentCount - 1);
      final int startIndex = (maxStartIndex * progress.clamp(0.0, 1.0)).round();
      final int endIndex =
          (startIndex + activeSegmentCount).clamp(0, segmentCount);
      for (int i = startIndex; i < endIndex; i++) {
        activeSegments[i] = true;
      }
    } else if (!isIndeterminate) {
      final double filledWidth = size.width * progress;
      final int activeCount = (filledWidth / segmentAdvance).ceil();
      for (int i = 0; i < activeCount && i < segmentCount; i++) {
        activeSegments[i] = true;
      }
    }

    for (int i = 0; i < segmentCount; i++) {
      final double left = i * segmentAdvance;
      Rect segmentRect = Rect.fromLTWH(
        left,
        verticalOffset,
        segmentSize,
        barHeight,
      );

      Paint fillPaint = Paint()
        ..color = activeSegments[i] ? progressPaint.color : backgroundColor
        ..style = PaintingStyle.fill;
      canvas.drawRect(segmentRect, fillPaint);
      canvas.drawRect(segmentRect, segmentBorderPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CDKProgressBarPainter oldDelegate) {
    return oldDelegate.colorAccent != colorAccent ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.progress != progress ||
        oldDelegate.hasAppFocus != hasAppFocus ||
        oldDelegate.isIndeterminate != isIndeterminate ||
        oldDelegate.isIndeterminateAnimating != isIndeterminateAnimating;
  }
}
