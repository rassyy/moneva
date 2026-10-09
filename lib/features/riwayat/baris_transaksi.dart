import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/utils/formatter.dart';
import '../../core/utils/ikon_kategori.dart';
import '../../core/widgets/app_chip.dart';
import '../home/ringkas_bulan.dart';

/// Baris transaksi 5.5 (dipakai L10): tinggi 64, ikon kategori 40x40
/// radius 12 latar warna 15%, nama 14/600, subteks 12 'kategori · jam',
/// kanan nominal 16/700 + chip nama dompet.
/// Keluar = text-primary (bukan merah), masuk = success (DESIGN bagian 4).
class BarisTransaksi extends StatelessWidget {
  const BarisTransaksi({super.key, required this.baris, this.onTap});

  final Map<String, Object?> baris;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final masuk = baris['jenis'] == 'masuk';
    final nominal = ((baris['nominal'] as num?) ?? 0).toInt();

    final warna = masuk
        ? AppColors.success
        : warnaDariHex(baris['kategori_warna'] as String?);

    final kategori = (baris['kategori_nama'] as String?) ??
        (masuk ? 'Pemasukan' : 'Tanpa kategori');
    final jam = jamDari((baris['tanggal'] as String?) ?? '');
    final subteks = jam.isEmpty ? kategori : '$kategori · $jam';
    final dompet = baris['dompet_nama'] as String?;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: AppShadows.ambientSm,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: warna.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      masuk
                          ? Icons.payments_outlined
                          : ikonDariKey((baris['kategori_icon_key'] as String?) ?? ''),
                      size: 20,
                      color: warna,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (baris['deskripsi'] as String?)?.isEmpty ?? true
                              ? 'Tanpa keterangan'
                              : baris['deskripsi']! as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: teks.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subteks,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: teks.bodySmall?.copyWith(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${masuk ? '+' : '-'}${formatRupiah(nominal)}',
                        style: teks.titleSmall?.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: masuk ? AppColors.success : AppColors.textPrimary,
                        ),
                      ),
                      if (dompet != null && dompet.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        AppChip(label: dompet, kecil: true),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
