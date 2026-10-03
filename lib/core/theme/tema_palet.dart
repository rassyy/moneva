import 'package:flutter/material.dart';

class TemaPalet {
  const TemaPalet({
    required this.key,
    required this.nama,
    required this.primary,
    required this.primaryLight,
    required this.primaryContainer,
  });

  final String key;
  final String nama;
  final Color primary;
  final Color primaryLight;
  final Color primaryContainer;

  static const teal = TemaPalet(
    key: 'teal',
    nama: 'Teal',
    primary: Color(0xFF0F766E),
    primaryLight: Color(0xFF14B8A6),
    primaryContainer: Color(0xFFF0FDFA),
  );

  static const navy = TemaPalet(
    key: 'navy',
    nama: 'Navy',
    primary: Color(0xFF1E3A5F),
    primaryLight: Color(0xFF3B82F6),
    primaryContainer: Color(0xFFEFF6FF),
  );

  static const pink = TemaPalet(
    key: 'pink',
    nama: 'Soft Pink',
    primary: Color(0xFFBE185D),
    primaryLight: Color(0xFFF472B6),
    primaryContainer: Color(0xFFFDF2F8),
  );

  static const daftar = <TemaPalet>[teal, navy, pink];

  static TemaPalet of(String key) {
    for (final t in daftar) {
      if (t.key == key) return t;
    }
    return teal;
  }
}
