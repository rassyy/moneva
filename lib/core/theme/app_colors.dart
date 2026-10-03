import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  static const surface = Color(0xFFFFFFFF);
  static const background = Color(0xFFF8FAFC);
  static const textPrimary = Color(0xFF0F172A);
  static const textSecondary = Color(0xFF64748B);
  static const textDisabled = Color(0xFF94A3B8);
  static const border = Color(0xFFE2E8F0);
  static const scrim = Color(0x730F172A);

  static const success = Color(0xFF22C55E);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);
  static const info = Color(0xFF3B82F6);

  static const makanan = Color(0xFFF59E0B);
  static const transportasi = Color(0xFF3B82F6);
  static const hiburan = Color(0xFF8B5CF6);
  static const belanjaOnline = Color(0xFFEC4899);
  static const kuliah = Color(0xFF6366F1);
  static const kos = Color(0xFF14B8A6);
  static const tagihan = Color(0xFFEF4444);
  static const lainnya = Color(0xFF6B7280);
  static const kesehatan = Color(0xFF22C55E);

  static const kategoriBawaan = <String, Color>{
    'Makanan & Minuman': makanan,
    'Transportasi': transportasi,
    'Hiburan': hiburan,
    'Belanja Online': belanjaOnline,
    'Kuliah': kuliah,
    'Kos & Tempat Tinggal': kos,
    'Tagihan & Langganan': tagihan,
    'Lainnya': lainnya,
    'Kesehatan': kesehatan,
  };
}
