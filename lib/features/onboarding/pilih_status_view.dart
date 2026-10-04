import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/skeleton.dart';
import 'pilih_status_controller.dart';

/// L03 Pilih Status (DESIGN.md bagian 6 L3):
/// 2 kartu vertikal (Mahasiswa / Umum), terpilih = border 2 primary +
/// latar primary-container, tombol "Lanjut" menempel bawah (disabled
/// kalau belum pilih) -> simpan t_user.status -> L04.
class PilihStatusView extends GetView<PilihStatusController> {
  const PilihStatusView({super.key});

  static const _opsi = [
    (
      nilai: 'mahasiswa',
      judul: 'Saya Mahasiswa',
      sub: 'Kos, kampus, uang saku',
      ikon: Icons.school_outlined,
    ),
    (
      nilai: 'umum',
      judul: 'Saya Umum',
      sub: 'Gaji, kebutuhan rumah',
      ikon: Icons.work_outline,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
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
                loading: (_) => const Padding(
                  padding: EdgeInsets.fromLTRB(16, 24, 16, 16),
                  child: Column(
                    children: [
                      SkeletonBox(tinggi: 24, lebar: 180, radius: 4),
                      SizedBox(height: 8),
                      SkeletonBox(tinggi: 14, lebar: 260, radius: 4),
                      SizedBox(height: 24),
                      SkeletonKartu(tinggi: 160),
                      SizedBox(height: 12),
                      SkeletonKartu(tinggi: 160),
                    ],
                  ),
                ),
                kosong: (_) => EmptyStateView(
                  icon: Icons.person_outline,
                  pesan: 'Belum ada sesi pengguna',
                  sub: 'Masuk atau lanjut sebagai tamu dulu.',
                  aksiLabel: 'Ke Login',
                  onAksi: () => Get.offAllNamed(AppRoutes.login),
                ),
                error: (_) => ErrorStateView(onRetry: controller.muat),
                siap: (_) => Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                        children: [
                          Text(
                            'Kamu sekarang?',
                            style: teks.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Buat nentuin pertanyaan yang kamu isi',
                            style: teks.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 24),
                          for (final opsi in _opsi) ...[
                            Obx(
                              () => _KartuStatus(
                                judul: opsi.judul,
                                sub: opsi.sub,
                                ikon: opsi.ikon,
                                terpilih:
                                    controller.pilihan.value == opsi.nilai,
                                onTap: () => controller.pilih(opsi.nilai),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                        ],
                      ),
                    ),
                    _Bawah(controller: controller),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KartuStatus extends StatelessWidget {
  const _KartuStatus({
    required this.judul,
    required this.sub,
    required this.ikon,
    required this.terpilih,
    required this.onTap,
  });

  final String judul;
  final String sub;
  final IconData ikon;
  final bool terpilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final warna = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        height: 160,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: terpilih
              ? warna.primaryContainer
              : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: terpilih ? warna.primary : AppColors.border,
            width: terpilih ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              ikon,
              size: 32,
              color: terpilih ? warna.primary : AppColors.textSecondary,
            ),
            const Spacer(),
            Text(judul, style: teks.titleMedium),
            const SizedBox(height: 4),
            Text(
              sub,
              style: teks.bodySmall?.copyWith(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bawah extends StatelessWidget {
  const _Bawah({required this.controller});

  final PilihStatusController controller;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Obx(
            () => controller.errorSimpan.value == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      controller.errorSimpan.value!,
                      textAlign: TextAlign.center,
                      style: teks.bodySmall?.copyWith(
                        fontSize: 12,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
          ),
          Obx(
            () => AppButton(
              label: 'Lanjut',
              loading: controller.menyimpan.value,
              onPressed: controller.bisaLanjut ? controller.lanjut : null,
            ),
          ),
        ],
      ),
    );
  }
}
