import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:moneva/core/theme/app_colors.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/theme/tema_palet.dart';

void main() {
  test('tiga tema punya token sesuai DESIGN.md bagian 3', () {
    for (final palet in TemaPalet.daftar) {
      final tema = AppTheme.build(palet.key);

      expect(tema.colorScheme.primary, palet.primary);
      expect(tema.colorScheme.primaryContainer, palet.primaryContainer);
      expect(tema.colorScheme.surface, AppColors.surface);
      expect(tema.colorScheme.outline, AppColors.border);
      expect(tema.scaffoldBackgroundColor, AppColors.background);

      expect(tema.textTheme.displaySmall?.fontSize, 28);
      expect(tema.textTheme.displaySmall?.fontWeight, FontWeight.w700);
      expect(tema.textTheme.titleLarge?.fontSize, 20);
      expect(tema.textTheme.titleMedium?.fontSize, 16);
      expect(tema.textTheme.titleMedium?.fontWeight, FontWeight.w600);
      expect(tema.textTheme.bodyMedium?.fontSize, 14);
      expect(tema.textTheme.labelLarge?.fontWeight, FontWeight.w600);
      expect(tema.textTheme.bodySmall?.fontSize, 12);
      expect(tema.textTheme.labelSmall?.fontSize, 10);
      expect(tema.textTheme.labelSmall?.letterSpacing, 0.5);
    }
  });

  test('tema tak dikenal jatuh ke Teal', () {
    expect(TemaPalet.of('hijau').key, 'teal');
    expect(TemaPalet.daftar.length, 3);
  });

  test('warna 9 kategori bawaan fixed dan lengkap', () {
    expect(AppColors.kategoriBawaan.length, 9);
    expect(
      AppColors.kategoriBawaan['Makanan & Minuman'],
      const Color(0xFFF59E0B),
    );
    expect(
      AppColors.kategoriBawaan['Kos & Tempat Tinggal'],
      const Color(0xFF14B8A6),
    );
    expect(
      AppColors.kategoriBawaan['Lainnya'],
      const Color(0xFF6B7280),
    );
  });
}
