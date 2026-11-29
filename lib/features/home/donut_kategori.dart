// Visualisasi pemakaian anggaran ala Bibit (Opsi A):
// Satu progress bar tunggal yang mulus (tinggi 8, radius pill) dengan warna
// semantik (primer saat aman, amber saat menipis, merah saat lewat/kritis).
// Mempertahankan nama kelas & properti [bagian], [dasar], [persenSisa] agar
// kompatibel penuh dengan kontrak widget & tes L08.

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'ringkas_bulan.dart';

class DonutKategori extends StatelessWidget {
  const DonutKategori({
    super.key,
    required this.bagian,
    required this.dasar,
    required this.persenSisa,
  });

  static const double tinggiBar = 8;

  /// Semua kategori (9 bawaan) - disimpan untuk kontrak data L08.
  final List<BagianKategori> bagian;

  /// Penyebut dana penuh (lihat RingkasBulan.dasarDonut).
  final double dasar;

  /// Persen sisa dana (0..100).
  final double persenSisa;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sisaBulat = persenSisa.round();
    final rasioTerpakai = ((100 - persenSisa) / 100).clamp(0.0, 1.0);

    final warnaIsi = sisaBulat <= 15
        ? AppColors.danger
        : sisaBulat <= 35
            ? AppColors.warning
            : scheme.primary;

    return Container(
      width: double.infinity,
      height: tinggiBar,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0).withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: rasioTerpakai,
          child: Container(
            decoration: BoxDecoration(
              color: warnaIsi,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
      ),
    );
  }
}
