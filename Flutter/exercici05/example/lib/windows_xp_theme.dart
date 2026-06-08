import 'package:flutter/material.dart';
import 'package:flutter_cupertino_desktop_kit/flutter_cupertino_desktop_kit.dart';

// Windows XP Typography (Tahoma font)
const customTypographyTokens = CDKThemeTypographyTokens(
  caption: TextStyle(
    fontSize: 11.0,
    fontWeight: FontWeight.w400,
    height: 1.2,
    fontFamily: 'Tahoma, Arial, sans-serif',
  ),
  body: TextStyle(
    fontSize: 12.0,
    fontWeight: FontWeight.w400,
    height: 1.35,
    fontFamily: 'Tahoma, Arial, sans-serif',
  ),
  bodyStrong: TextStyle(
    fontSize: 12.0,
    fontWeight: FontWeight.w500,
    height: 1.35,
    fontFamily: 'Tahoma, Arial, sans-serif',
  ),
  title: TextStyle(
    fontSize: 13.0,
    fontWeight: FontWeight.w500,
    height: 1.3,
    fontFamily: 'Tahoma, Arial, sans-serif',
  ),
  button: TextStyle(
    fontSize: 12.0,
    fontWeight: FontWeight.w400,
    height: 1.2,
    fontFamily: 'Tahoma, Arial, sans-serif',
  ),
);

// Windows XP Color Scheme
const customColorTokens = CDKThemeColorTokens(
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

// Windows XP Border Radius (minimal rounding)
const customRadiusTokens = CDKThemeRadiusTokens(
  small: 2.0,
  medium: 3.0,
  large: 4.0,
  rounded: 6.0,
);

// Windows XP Spacing
const customSpacingTokens = CDKThemeSpacingTokens(
  xs: 2.0,
  sm: 4.0,
  md: 8.0,
  lg: 10.0,
);

// Windows XP Elevation (very flat)
const customElevationTokens = CDKThemeElevationTokens(
  softShadowBlur: 0.0,
  softShadowYOffset: 0.0,
  focusRingSpread: 1.0,
  focusRingBlur: 0.0,
);
