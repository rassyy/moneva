import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Progress bar kategori (DESIGN.md 5.6, dipakai L12 dan L7):
/// tinggi 8, radius 4, latar `border`. Isi hijau < 75%, `warning` 75-89%,
/// `danger` >= 90%. Lewat 100% bar penuh (rasio dibatasi 1).
/// [level] dari t_peringatan bisa menaikkan warna: 'waspada' / 'bahaya' /
/// 'lewat' dipakai baris yang levelnya sudah naik di t_peringatan.
class ProgressAnggaran extends StatelessWidget {
  const ProgressAnggaran({
    super.key,
    required this.rasio,
    this.level,
  });

  /// pemakaian / batas (boleh > 1, bar tetap penuh).
  final double rasio;

  /// Level t_peringatan tersimpan ('waspada' | 'bahaya' | 'lewat').
  final String? level;

  static const double tinggi = 8;

  /// Warna isi sesuai level; tanpa level pakai ambang DESIGN 5.6 (75/90).
  Color warna({double? ambang}) {
    switch (level) {
      case 'lewat':
      case 'bahaya':
        return AppColors.danger;
      case 'waspada':
        return AppColors.warning;
    }
    final batasWaspada = ambang ?? 0.75;
    if (rasio >= 0.90) return AppColors.danger;
    if (rasio >= batasWaspada) return AppColors.warning;
    return AppColors.success;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Pemakaian anggaran ${(rasio * 100).floor()} persen',
      child: Container(
        // Track harus selebar slot. FractionallySizedBox mengukur dirinya
        // dari isi, bukan dari constraint masuk - tanpa lebar tegas, rasio 0
        // bikin seluruh bar 0 piksel dan track `border` tak pernah kepakai.
        width: double.infinity,
        height: tinggi,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.border,
          borderRadius: BorderRadius.circular(4),
        ),
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: rasio.clamp(0.0, 1.0),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut,
            height: tinggi,
            decoration: BoxDecoration(
              color: warna(),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ),
    );
  }
}