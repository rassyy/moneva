import 'package:flutter/material.dart';

/// Dimensi dan spacing terpusat untuk MONEVA (berdasarkan MCP Stitch & DESIGN.md).
class AppDimens {
  const AppDimens._();

  /// Gutter horizontal standar: 20px (mockup Stitch L08-L18 & audit checklist)
  static const double gutter = 20.0;
  static const EdgeInsets paddingHorizontal =
      EdgeInsets.symmetric(horizontal: gutter);

  /// Jarak vertikal antar blok besar: 24px (menggantikan 12/13px agar dashboard lega)
  static const double gapSection = 24.0;

  /// Jarak vertikal standar antar elemen form / blok: 16px
  static const double gapBlock = 16.0;

  /// Jarak vertikal antar baris/kartu dalam daftar: 12px
  static const double gapItem = 12.0;

  /// Jarak baris rapat: 8px
  static const double gapTight = 8.0;

  /// Jarak horizontal antar inline chip / icon: 8px
  static const double gapInline = 8.0;

  /// Inset kiri standar untuk divider setelah ikon pastel (40px + 16px = 56px)
  static const double dividerIndent = 56.0;
}
