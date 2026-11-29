import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/utils/formatter.dart';
import '../../core/utils/ikon_kategori.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/skeleton.dart';
import 'hasil_rencana_controller.dart';
import 'rencana_alokasi.dart';

/// L07 Hasil Rencana Keuangan (DESIGN.md bagian 6 L07) - persis butir 1..6:
/// overline + judul, hero card ringkasan ala Bibit 3 baris + badge profil,
/// panel peringatan (kalau kebiasaan ga muat), daftar alokasi per kategori
/// dengan mini bar proporsi, dua pilihan keluar: "Pakai rekomendasi anggaran"
/// atau "Atur sendiri nanti" -> L08.
class HasilRencanaView extends GetView<HasilRencanaController> {
  const HasilRencanaView({super.key});

  @override
  Widget build(BuildContext context) {
    final offline = Get.find<ConnectivityController>().offline;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        title: const SizedBox.shrink(),
      ),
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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: const [
        SkeletonBox(tinggi: 12, lebar: 180, radius: 4),
        SizedBox(height: 8),
        SkeletonBox(tinggi: 24, lebar: 260, radius: 4),
        SizedBox(height: 16),
        SkeletonKartu(tinggi: 168),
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
    final scheme = Theme.of(context).colorScheme;
    final rencana = controller.rencana;
    if (rencana == null) {
      return EmptyStateView(
        icon: Icons.savings_outlined,
        pesan: 'Hasil belum termuat',
        aksiLabel: 'Muat ulang',
        onAksi: controller.muat,
      );
    }

    final totalAlokasi = rencana.sisaDialokasikan > 0
        ? rencana.sisaDialokasikan
        : 1.0;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              // 1. Overline + judul
              Text(
                'RENCANA KEUANGAN KAMU',
                style: teks.labelSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Ini perkiraanmu bulan ini',
                style: teks.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),

              // 2. Hero card ringkasan ala Bibit (gradien primer + 3 baris + badge profil)
              _KartuRingkasanHero(rencana: rencana),
              const SizedBox(height: 12),

              // 3. panel peringatan - cuma kalau kebiasaan ga muat
              if (rencana.peringatan != null) ...[
                _PanelPeringatan(pesan: rencana.peringatan!),
                const SizedBox(height: 12),
              ],

              // 4. alokasi per kategori (Lainnya tak tampil - DESIGN L07)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Alokasi per kategori',
                      style: teks.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${rencana.tampil.length} kategori',
                    style: teks.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < rencana.tampil.length; i++) ...[
                      _BarisAlokasi(
                        alokasi: rencana.tampil[i],
                        proporsi: (rencana.tampil[i].alokasi / totalAlokasi)
                            .clamp(0.0, 1.0),
                      ),
                      if (i < rencana.tampil.length - 1)
                        Divider(
                          height: 1,
                          color: AppColors.border.withValues(alpha: 0.6),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),

        // 5. dua pilihan keluar -> L08 (T24-2)
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border(
              top: BorderSide(color: AppColors.border.withValues(alpha: 0.6)),
            ),
            boxShadow: AppShadows.navShadow,
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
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

class _KartuRingkasanHero extends StatelessWidget {
  const _KartuRingkasanHero({required this.rencana});

  final RencanaAlokasi rencana;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final primaryDark =
        Color.lerp(scheme.primary, const Color(0xFF0B1220), 0.24) ??
        scheme.primary;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [scheme.primary, primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.tonal(scheme.primary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Badge profil (label internal, bukan label klaster KMeans)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  size: 13,
                  color: Colors.white,
                ),
                const SizedBox(width: 6),
                Text(
                  'Profil: ${HasilRencanaController.namaProfil}',
                  style: teks.labelSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Sisa dialokasikan (label dipangkas dulu biar angka miliar aman)
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  'Sisa dialokasikan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: teks.bodySmall?.copyWith(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatRupiah(rencana.sisaDialokasikan),
                style: teks.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Rincian Pemasukan & Pengeluaran tetap di panel frosted
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                _BarisRingkas(
                  label: 'Pemasukan',
                  nilai: formatRupiah(rencana.pemasukan),
                ),
                const SizedBox(height: 8),
                Divider(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.18),
                ),
                const SizedBox(height: 8),
                _BarisRingkas(
                  label: 'Pengeluaran tetap',
                  nilai: formatRupiah(rencana.pengeluaranTetap),
                ),
              ],
            ),
          ),
        ],
      ),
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
            style: teks.bodySmall?.copyWith(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          nilai,
          style: teks.titleSmall?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.warning.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.warning_amber_rounded,
              size: 20,
              color: AppColors.warning,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kebiasaan kamu ga muat sama budget',
                  style: teks.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  pesan,
                  style: teks.bodySmall?.copyWith(
                    fontSize: 12,
                    color: AppColors.textPrimary,
                    height: 1.4,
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
  const _BarisAlokasi({required this.alokasi, required this.proporsi});

  final AlokasiKategori alokasi;
  final double proporsi;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final iconKey = alokasi.iconKey;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: alokasi.warna.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(ikonDariKey(iconKey), size: 22, color: alokasi.warna),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        alokasi.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: teks.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${formatRupiah(alokasi.alokasi)} / bulan',
                      style: teks.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: proporsi,
                          minHeight: 5,
                          backgroundColor: AppColors.border.withValues(
                            alpha: 0.6,
                          ),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            alokasi.warna,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'maks ${formatRupiah(alokasi.maksHarian)}/hari',
                      style: teks.bodySmall?.copyWith(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
