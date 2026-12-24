import 'package:flutter/material.dart';

import '../studio_brand.dart';
import 'ui_style.dart';

BrandPalette _p(int bg, int surface, int alt, int ink, int muted, int line, {required bool dark}) => dark
    ? BrandPalette(
        bg: Color(bg), surface: Color(surface), surfaceAlt: Color(alt), ink: Color(ink), muted: Color(muted), line: Color(line),
        good: const Color(0xFF4ADE80), bad: const Color(0xFFF87171), info: const Color(0xFF7CB3FF), warning: const Color(0xFFFBBF24))
    : BrandPalette(
        bg: Color(bg), surface: Color(surface), surfaceAlt: Color(alt), ink: Color(ink), muted: Color(muted), line: Color(line),
        good: const Color(0xFF15803D), bad: const Color(0xFFC62828), info: const Color(0xFF2458C5), warning: const Color(0xFFA16207));

/// The colours of the palettes that are the same in every app: Light and Dark.
/// Standard, Brand and Zinc have their own code in tokens.dart.
final sharedPalettes = <ColorPalette, ({BrandPalette light, BrandPalette dark})>{
  ColorPalette.slate: (
    light: _p(0xFFF8FAFC, 0xFFFFFFFF, 0xFFEEF2F6, 0xFF0F172A, 0xFF5B6B80, 0xFFDDE4EC, dark: false),
    dark: _p(0xFF0B1220, 0xFF131C2E, 0xFF1E293B, 0xFFF1F5F9, 0xFF94A3B8, 0xFF2A3850, dark: true),
  ),
  ColorPalette.nord: (
    light: _p(0xFFECEFF4, 0xFFFFFFFF, 0xFFE1E7F0, 0xFF2E3440, 0xFF5D6880, 0xFFD2DAE6, dark: false),
    dark: _p(0xFF2E3440, 0xFF3B4252, 0xFF434C5E, 0xFFECEFF4, 0xFFAEB9CC, 0xFF4C566A, dark: true),
  ),
  ColorPalette.rose: (
    light: _p(0xFFFFF5F5, 0xFFFFFFFF, 0xFFFBE8EA, 0xFF3B1F2B, 0xFF7F5F6C, 0xFFF1D8DC, dark: false),
    dark: _p(0xFF1C1418, 0xFF271C22, 0xFF35262E, 0xFFFBEFF2, 0xFFBFA3AE, 0xFF443039, dark: true),
  ),
  ColorPalette.forest: (
    light: _p(0xFFF3F7F1, 0xFFFFFFFF, 0xFFE4EDE0, 0xFF1B2A1E, 0xFF576B5B, 0xFFD3DFCF, dark: false),
    dark: _p(0xFF0E1611, 0xFF17221B, 0xFF223027, 0xFFEAF3EC, 0xFF9BB0A1, 0xFF2D3D33, dark: true),
  ),
  ColorPalette.lavender: (
    light: _p(0xFFF7F5FF, 0xFFFFFFFF, 0xFFECE8FD, 0xFF241E3D, 0xFF686085, 0xFFDFD9F6, dark: false),
    dark: _p(0xFF14111F, 0xFF1E1A2E, 0xFF2A2440, 0xFFF2EFFD, 0xFFA9A2C6, 0xFF38304F, dark: true),
  ),
  ColorPalette.paper: (
    light: _p(0xFFF6EFE1, 0xFFFCF8EF, 0xFFECE2CD, 0xFF33291B, 0xFF75654C, 0xFFDDD0B6, dark: false),
    dark: _p(0xFF1A1610, 0xFF252018, 0xFF332C21, 0xFFF3EAD9, 0xFFB5A78E, 0xFF41392B, dark: true),
  ),
  ColorPalette.midnight: (
    light: _p(0xFFF2F4FC, 0xFFFFFFFF, 0xFFE4E8F7, 0xFF10142B, 0xFF5A6184, 0xFFD3D9EF, dark: false),
    dark: _p(0xFF070A18, 0xFF0F1428, 0xFF1A2140, 0xFFEFF2FF, 0xFF98A1C8, 0xFF28305A, dark: true),
  ),
  ColorPalette.terminal: (
    light: _p(0xFFF4F7F4, 0xFFFFFFFF, 0xFFE6ECE6, 0xFF0E1A12, 0xFF506056, 0xFFCAD5CD, dark: false),
    dark: _p(0xFF050805, 0xFF0B110C, 0xFF131C15, 0xFFD6F5DD, 0xFF7FA189, 0xFF1F2E23, dark: true),
  ),
  ColorPalette.sunset: (
    light: _p(0xFFFFF7F0, 0xFFFFFFFF, 0xFFFDEADB, 0xFF33201A, 0xFF7E6358, 0xFFF3DCCB, dark: false),
    dark: _p(0xFF1B100F, 0xFF281917, 0xFF372420, 0xFFFFF1EA, 0xFFC4A598, 0xFF46302A, dark: true),
  ),
  // Gold words only on black: by day the gold is the darker antique gold.
  ColorPalette.blackGold: (
    light: const BrandPalette(
        bg: Color(0xFFF7F1E5), surface: Color(0xFFFFFCF6), surfaceAlt: Color(0xFFEFE7D6), ink: Color(0xFF0C0B0A), muted: Color(0xFF5F574B), line: Color(0xFFE0D6C2),
        good: Color(0xFF2F6B3A), bad: Color(0xFFA8322A), info: Color(0xFF44607A), warning: Color(0xFF80601F)),
    dark: const BrandPalette(
        bg: Color(0xFF0C0B0A), surface: Color(0xFF191714), surfaceAlt: Color(0xFF23201C), ink: Color(0xFFF7F1E5), muted: Color(0xFFB8AE9E), line: Color(0xFF38332B),
        good: Color(0xFF86B97F), bad: Color(0xFFE9806E), info: Color(0xFF9DB4D0), warning: Color(0xFFE9CB86)),
  ),
};
