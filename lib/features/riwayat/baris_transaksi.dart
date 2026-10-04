import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatter.dart';
import '../../core/utils/ikon_kategori.dart';
import '../../core/widgets/app_chip.dart';
import '../home/ringkas_bulan.dart';

/// Baris transaksi 5.5 (dipakai L10): tinggi 64, ikon kategori 40x40
/// radius 12 latar warna 15%, nama 14/600, subteks 12 'kategori · jam',
/// kanan nominal 14/700 + chip nama dompet.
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

    return InkWell(
      onTap: onTap,
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 4),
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
                    style: teks.bodyMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subteks,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: teks.bodySmall?.copyWith(fontSize: 12),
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
    );
  }
}
