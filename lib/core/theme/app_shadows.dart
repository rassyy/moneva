import 'package:flutter/material.dart';

/// Token shadow terpusat untuk MONEVA (berdasarkan MCP Stitch & DESIGN.md).
class AppShadows {
  const AppShadows._();

  /// Ambient shadow halus untuk kartu kecil / header (Bibit-style subtle)
  static const List<BoxShadow> ambientSm = [
    BoxShadow(
      color: Color(0x060F172A),
      blurRadius: 8,
      offset: Offset(0, 2),
      spreadRadius: 0,
    ),
  ];

  /// Ambient shadow global untuk AppCard — ultra-halus supaya bersih & tidak berat
  static const List<BoxShadow> ambientMd = [
    BoxShadow(
      color: Color(0x0A0F172A),
      blurRadius: 14,
      offset: Offset(0, 3),
      spreadRadius: 0,
    ),
  ];

  /// Shadow ke atas untuk Bottom Navigation Bar
  static const List<BoxShadow> navShadow = [
    BoxShadow(
      color: Color(0x0A000000),
      blurRadius: 12,
      offset: Offset(0, -2),
      spreadRadius: 0,
    ),
  ];

  /// Shadow elevasi untuk FAB
  static const List<BoxShadow> fabShadow = [
    BoxShadow(
      color: Color(0x290F172A),
      blurRadius: 8,
      offset: Offset(0, 2),
      spreadRadius: 0,
    ),
  ];

  /// Shadow untuk kartu tonal beraksen warna primer
  static List<BoxShadow> tonal(Color primaryColor) => [
        BoxShadow(
          color: primaryColor.withValues(alpha: 0.08),
          blurRadius: 16,
          offset: const Offset(0, 4),
          spreadRadius: 0,
        ),
      ];
}
