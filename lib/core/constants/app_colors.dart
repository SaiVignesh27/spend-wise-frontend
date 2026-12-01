import 'package:flutter/material.dart';

/// The single source of colour for the app (VEKIVO brand, light mode only).
/// Use these semantic names; never write a colour literal in a screen.
///
/// Grey and white dominate; teal is for important actions and active states; ink for headings and figures.
abstract final class AppColors {
  // Brand
  static const primary = Color(0xFF0E6B63); // Deep Teal
  static const primaryDark = Color(0xFF0A5751); // Dark Teal: hover / pressed
  static const primarySoft = Color(0xFFE4F2EF); // Teal Mist: selected states
  static const primarySubtle = Color(0xFFF0F8F6); // Pale Teal

  // Text
  static const ink = Color(0xFF111418);
  static const textSecondary = Color(0xFF4B5563); // Slate
  static const textMuted = Color(0xFF667180); // Graphite

  // Status
  static const success = Color(0xFF16845B); // Jade
  static const successSoft = Color(0xFFE5F4EC);
  static const warning = Color(0xFFB7791F); // Amber
  static const warningSoft = Color(0xFFFBF3E2);
  static const danger = Color(0xFFC2413B); // Rose
  static const dangerSoft = Color(0xFFFBE9E8);
  static const info = Color(0xFF2563EB); // Azure
  static const infoSoft = Color(0xFFE8F0FD);
  static const gold = Color(0xFFB8893A); // Muted Gold: premium accent, sparingly

  // Surfaces
  static const canvas = Color(0xFFF4F6F7); // Pearl
  static const canvasAlt = Color(0xFFF0F2F4); // Mist
  static const surface = Color(0xFFFFFFFF);
  static const inputFill = Color(0xFFF3F5F7);
  static const border = Color(0xFFE1E5E9); // Fog
  static const borderStrong = Color(0xFFD1D7DE); // Soft Grey

  /// Category and series colours, in the order charts use them.
  static const chart = <Color>[
    primary,
    gold,
    Color(0xFF5B6BD6),
    Color(0xFF2F9E8F),
    danger,
    Color(0xFF8A94A6),
    Color(0xFFD9779B),
  ];

  /// Auth hero and splash only.
  static const heroGradient = LinearGradient(
    colors: [ink, primary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
