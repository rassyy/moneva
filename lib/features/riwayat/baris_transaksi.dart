import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/utils/formatter.dart';
import '../../core/utils/ikon_kategori.dart';
import '../home/ringkas_bulan.dart';

/// Baris transaksi (dipakai L10): ikon kategori 40x40 radius 12 latar 14%,
/// nama 14/600, subteks 12 'kategori · jam', kanan nominal 15/700 + label
/// dompet ringkas. Mendukung mode [grouped] (di dalam 1 kartu per hari).
class BarisTransaksi extends StatelessWidget {
  const BarisTransaksi({
    super.key,
    required this.baris,
    this.onTap,
    this.grouped = false,
  });

  final Map<String, Object?> baris;
  final VoidCallback? onTap;
  final bool grouped;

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

    final konten = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: grouped ? null : BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: warna.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  masuk
                      ? Icons.payments_outlined
                      : ikonDariKey(
                          (baris['kategori_icon_key'] as String?) ?? '',
                        ),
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
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: masuk ? AppColors.success : AppColors.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (dompet != null && dompet.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      dompet,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: teks.bodySmall?.copyWith(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (grouped) return konten;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
          boxShadow: AppShadows.ambientSm,
        ),
        child: konten,
      ),
    );
  }
}
