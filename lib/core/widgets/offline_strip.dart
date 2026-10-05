import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Strip offline (DESIGN.md 7 - "strip `warning` 20% di bawah header",
/// tampil di L08 / L10 / L12 / L13 dan layar stack T20).
///
/// Baris pertama = naskah DESIGN 8.2 ("Lagi offline, data nyusul.").
/// Baris kedua  = penjelasan state offline sesuai kartu task T20: data lokal
/// tetap bisa dibaca/tulis tapi isinya bisa saja belum diperbarui.
/// Tinggi tetap 24 (DESIGN 8.1: strip setinggi 24).
class OfflineStrip extends StatelessWidget {
  const OfflineStrip({super.key});

  /// Naskah penjelas tambahan - dipakai tes regresi T20.
  static const String catatanTambahan = 'Data mungkin belum terbaru.';

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return Container(
      height: 24,
      color: AppColors.warning.withValues(alpha: 0.2),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Text(
            'Lagi offline, data nyusul.',
            maxLines: 1,
            style: teks.bodySmall?.copyWith(
              fontSize: 12,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              catatanTambahan,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: teks.bodySmall?.copyWith(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
