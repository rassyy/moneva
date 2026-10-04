import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/locale/locale_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/skeleton.dart';
import 'pilih_bahasa_controller.dart';

/// L06 Pilih Bahasa (DESIGN.md bagian 6 L6):
/// 3 kartu tinggi 76 (nama + contoh), terpilih border 2 primary + centang,
/// catatan "Bisa diganti kapan aja di Profil." + tombol Lanjut -> L07.
class PilihBahasaView extends GetView<PilihBahasaController> {
  const PilihBahasaView({super.key});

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
                loading: (_) => const Padding(
                  padding: EdgeInsets.fromLTRB(16, 24, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(tinggi: 24, lebar: 200, radius: 4),
                      SizedBox(height: 24),
                      SkeletonKartu(tinggi: 76),
                      SizedBox(height: 12),
                      SkeletonKartu(tinggi: 76),
                      SizedBox(height: 12),
                      SkeletonKartu(tinggi: 76),
                    ],
                  ),
                ),
                kosong: (_) => EmptyStateView(
                  icon: Icons.language,
                  pesan: 'Belum ada sesi pengguna',
                  sub: 'Masuk atau lanjut sebagai tamu dulu.',
                  aksiLabel: 'Ke Login',
                  onAksi: () => Get.offAllNamed(AppRoutes.login),
                ),
                error: (_) => ErrorStateView(onRetry: controller.muat),
                siap: (_) => _Isi(controller: controller),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Isi extends StatelessWidget {
  const _Isi({required this.controller});

  final PilihBahasaController controller;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
            children: [
              Text('Bahasa tampilan', style: textTheme.titleLarge),
              const SizedBox(height: 16),
              for (final (kode, nama, contoh) in LocaleController.daftar) ...[
                Obx(
                  () => _KartuBahasa(
                    nama: nama,
                    contoh: contoh,
                    terpilih: controller.locale.bahasa.value == kode,
                    onTap: () => controller.pilih(kode),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 4),
              Text(
                'Bisa diganti kapan aja di Profil.',
                style: textTheme.bodySmall?.copyWith(fontSize: 12),
              ),
            ],
          ),
        ),
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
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
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                            color: AppColors.danger,
                          ),
                        ),
                      ),
              ),
              Obx(
                () => AppButton(
                  label: controller.locale.tr('next'),
                  loading: controller.menyimpan.value,
                  onPressed: controller.lanjut,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _KartuBahasa extends StatelessWidget {
  const _KartuBahasa({
    required this.nama,
    required this.contoh,
    required this.terpilih,
    required this.onTap,
  });

  final String nama;
  final String contoh;
  final bool terpilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final warna = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        height: 76,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: terpilih ? warna.primary : AppColors.border,
            width: terpilih ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(nama, style: textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    contoh,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
            if (terpilih) ...[
              const SizedBox(width: 8),
              Icon(Icons.check_circle, size: 20, color: warna.primary),
            ],
          ],
        ),
      ),
    );
  }
}
