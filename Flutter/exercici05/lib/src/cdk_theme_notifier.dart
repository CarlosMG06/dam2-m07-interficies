import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' as material;
import 'cdk_theme.dart';

// Copyright © 2023 Albert Palacios. All Rights Reserved.
// Licensed under the BSD 3-clause license, see LICENSE file for details.

// Legacy notifier bridge. New widgets should prefer ThemeExtension tokens.
class CDKThemeNotifier extends InheritedNotifier<CDKTheme> {
  const CDKThemeNotifier({
    super.key,
    required super.child,
    required CDKTheme changeNotifier,
  }) : super(notifier: changeNotifier);

  CDKTheme get changeNotifier => notifier!;

  static CDKThemeColorTokens colorTokensOf(BuildContext context) {
    final extension =
        material.Theme.of(context).extension<CDKThemeColorTokens>();
    if (extension != null) {
      return extension;
    }
    return of(context)?.changeNotifier.colorTokens ??
        const CDKThemeColorTokens(
          background: Color(0xFFF2F5FB),
          backgroundSecondary0: Color(0xFFE8F1FB),
          backgroundSecondary1: Color(0xFFB9D1EA),
          backgroundSecondary2: Color(0xFFD9E6F2),
          colorText: Color(0xFF000000),
          colorTextSecondary: Color(0xFF2B2B2B),
          accent50: Color(0xFFDDEAF8),
          accent100: Color(0xFFB8D4F0),
          accent200: Color(0xFF7AA8DE),
          accent300: Color(0xFF3167B7),
          accent: Color(0xFF0A64AD),
          accent500: Color(0xFF094A8C),
          accent600: Color(0xFF05326E),
        );
  }

  static CDKThemeRuntimeTokens runtimeTokensOf(BuildContext context) {
    final extension =
        material.Theme.of(context).extension<CDKThemeRuntimeTokens>();
    if (extension != null) {
      return extension;
    }
    return of(context)?.changeNotifier.runtimeTokens ??
        const CDKThemeRuntimeTokens(
          isLight: true,
          isAppFocused: true,
          appearanceConfig: CDKThemeAppearance.system,
          accentName: 'systemBlue',
        );
  }

  static CDKThemeRadiusTokens radiusTokensOf(BuildContext context) {
    return material.Theme.of(context).extension<CDKThemeRadiusTokens>() ??
        CDKTheme.radiusTokens;
  }

  static CDKThemeSpacingTokens spacingTokensOf(BuildContext context) {
    return material.Theme.of(context).extension<CDKThemeSpacingTokens>() ??
        CDKTheme.spacingTokens;
  }

  static CDKThemeElevationTokens elevationTokensOf(BuildContext context) {
    return material.Theme.of(context).extension<CDKThemeElevationTokens>() ??
        CDKTheme.elevationTokens;
  }

  static CDKThemeTypographyTokens typographyTokensOf(BuildContext context) {
    return material.Theme.of(context).extension<CDKThemeTypographyTokens>() ??
        CDKTheme.typographyTokens;
  }

  static CDKThemeNotifier? of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<CDKThemeNotifier>();
  }
}
