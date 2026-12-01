import 'package:flutter/material.dart';

/// The single source of colour for the app. Use these semantic names; never write a colour literal in a screen.
///
/// Palette: emerald brand, ink text, and clear status colours. Every status colour has a soft tint for backgrounds.
abstract final class AppColors {
  // Brand
  static const primary = Color(0xFF0B7A5E);
  static const primaryLight = Color(0xFF14A37F);
  static const primarySoft = Color(0xFFE6F4EE);

  // Text
  static const ink = Color(0xFF101828);
  static const textSecondary = Color(0xFF3E4A5C);
  static const textMuted = Color(0xFF6B7687);

  // Status
  static const success = Color(0xFF12A36A);
  static const successSoft = Color(0xFFE5F6EE);
  static const warning = Color(0xFFF59E0B);
  static const warningSoft = Color(0xFFFEF3E2);
  static const danger = Color(0xFFE5484D);
  static const dangerSoft = Color(0xFFFDECEC);
  static const info = Color(0xFF3B82F6);
  static const infoSoft = Color(0xFFEAF2FE);

  // Surfaces
  static const canvas = Color(0xFFF6F8FA);
  static const canvasAlt = Color(0xFFEDF1F5);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE2E8F0);

  // Accent used for charts and highlights
  static const violet = Color(0xFF7C5CFA);

  /// Category and series colours, in the order charts use them.
  static const chart = <Color>[primary, violet, warning, info, danger, success, Color(0xFFEC4899)];

  static const brandGradient = LinearGradient(
    colors: [primary, primaryLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const heroGradient = LinearGradient(
    colors: [ink, primary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
