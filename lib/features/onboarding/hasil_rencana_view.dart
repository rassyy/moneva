import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatter.dart';
import '../../core/utils/ikon_kategori.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_chip.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/skeleton.dart';
import 'hasil_rencana_controller.dart';
import 'rencana_alokasi.dart';

/// L07 Hasil Rencana Keuangan (DESIGN.md bagian 6 L07) - persis butir 1..6:
/// overline + judul, card-tonal ringkasan 3 baris, chip profil, panel
/// peringatan (kalau kebiasaan ga muat), daftar alokasi per kategori,
/// dua pilihan keluar: "Pakai rekomendasi anggaran" atau "Atur sendiri
/// nanti" -> L08.
class HasilRencanaView extends GetView<HasilRencanaController> {
  const HasilRencanaView({super.key});

  @override
  Widget build(BuildContext context) {
    final offline = Get.find<ConnectivityController>().offline;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const SizedBox.shrink()),
      body: SafeArea(
        child: Column(
          children: [
            Obx(
              () => offline.value
                  ? const OfflineStrip()
                  : const SizedBox.shrink(),
            ),
            Expanded(
              child: PageStateView(
                controller: controller,
                loading: (_) => const _SkeletonHasil(),
                kosong: (_) => EmptyStateView(
                  icon: Icons.savings_outlined,
                  pesan: 'Belum ada sesi pengguna',
                  sub: 'Masuk atau lanjut sebagai tamu dulu.',
                  aksiLabel: 'Ke Login',
                  onAksi: () => Get.offAllNamed(AppRoutes.login),
                ),
                error: (_) => ErrorStateView(onRetry: controller.muat),
                siap: (_) => const _Isi(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonHasil extends StatelessWidget {
  const _SkeletonHasil();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      children: const [
        SkeletonBox(tinggi: 12, lebar: 180, radius: 4),
        SizedBox(height: 8),
        SkeletonBox(tinggi: 24, lebar: 260, radius: 4),
        SizedBox(height: 16),
        SkeletonKartu(tinggi: 132),
        SizedBox(height: 24),
        SkeletonBox(tinggi: 16, lebar: 160, radius: 4),
        SizedBox(height: 12),
        SkeletonList(jumlah: 4),
      ],
    );
  }
}

class _Isi extends GetView<HasilRencanaController> {
  const _Isi();

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final rencana = controller.rencana;
    if (rencana == null) {
      return EmptyStateView(
        icon: Icons.savings_outlined,
        pesan: 'Hasil belum termuat',
        aksiLabel: 'Muat ulang',
        onAksi: controller.muat,
      );
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
            children: [
              // 1. Overline + judul
              Text(
                'RENCANA KEUANGAN KAMU',
                style: teks.labelSmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Text('Ini perkiraanmu bulan ini', style: teks.titleLarge),
              const SizedBox(height: 16),

              // 2. card-tonal ringkasan 3 baris
              AppCard(
                tonal: true,
                child: Column(
                  children: [
                    _BarisRingkas(
                      label: 'Pemasukan',
                      nilai: formatRupiah(rencana.pemasukan),
                    ),
                    const SizedBox(height: 12),
                    _BarisRingkas(
                      label: 'Pengeluaran tetap',
                      nilai: formatRupiah(rencana.pengeluaranTetap),
                    ),
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        // Label dipangkas dulu (bukan nilainya) - angka saldo
                        // bisa panjang, label dipotong ellipsis biar baris ga
                        // overflow di layar sempit (T21 alur 1).
                        Expanded(
                          child: Text(
                            'Sisa dialokasikan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: teks.bodySmall?.copyWith(fontSize: 12),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          formatRupiah(rencana.sisaDialokasikan),
                          style: teks.titleLarge,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 3. chip profil (label internal, bukan label klaster KMeans)
              AppChip(label: 'Profil: ${HasilRencanaController.namaProfil}'),
              const SizedBox(height: 12),

              // 4. panel peringatan - cuma kalau kebiasaan ga muat
              if (rencana.peringatan != null) ...[
                _PanelPeringatan(pesan: rencana.peringatan!),
                const SizedBox(height: 16),
              ],

              // 5. alokasi per kategori (Lainnya tak tampil - DESIGN L07)
              Text('Alokasi per kategori', style: teks.titleMedium),
              const SizedBox(height: 4),
              for (final k in rencana.tampil) _BarisAlokasi(alokasi: k),
            ],
          ),
        ),

        // 6. dua pilihan keluar -> L08 (T24-2)
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppButton(
                label: 'Pakai rekomendasi anggaran',
                onPressed: controller.pakaiRekomendasiAnggaran,
              ),
              const SizedBox(height: 8),
              AppButton(
                label: 'Atur sendiri nanti',
                variant: AppButtonVariant.secondary,
                onPressed: controller.aturSendiriNanti,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BarisRingkas extends StatelessWidget {
  const _BarisRingkas({required this.label, required this.nilai});

  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return Row(
      children: [
        // Sama dengan baris "Sisa dialokasikan": label yang dipangkas,
        // nilai (angka rupiah) tetap utuh.
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: teks.bodySmall?.copyWith(fontSize: 12),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          nilai,
          style: teks.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _PanelPeringatan extends StatelessWidget {
  const _PanelPeringatan({required this.pesan});

  final String pesan;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_outlined,
            size: 24,
            color: AppColors.warning,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kebiasaan kamu ga muat sama budget',
                  style: teks.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  pesan,
                  style: teks.bodySmall?.copyWith(
                    fontSize: 12,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BarisAlokasi extends StatelessWidget {
  const _BarisAlokasi({required this.alokasi});

  final AlokasiKategori alokasi;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final iconKey = alokasi.iconKey;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: alokasi.warna.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(ikonDariKey(iconKey), size: 24, color: alokasi.warna),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              alokasi.nama,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: teks.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${formatRupiah(alokasi.alokasi)} / bulan',
                style: teks.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                'maks ${formatRupiah(alokasi.maksHarian)}/hari',
                style: teks.bodySmall?.copyWith(fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
