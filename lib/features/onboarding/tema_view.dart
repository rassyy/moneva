import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/locale/locale_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tema_palet.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/skeleton.dart';
import 'pilih_tema_controller.dart';

/// L05 Pilih Tema Warna (DESIGN.md bagian 6 L5):
/// 3 kartu preview 132px, terpilih = border 2 primary-light + centang,
/// pilihan langsung ter-apply (GetX) dan disimpan ke t_user.tema di Lanjut.
class TemaView extends GetView<PilihTemaController> {
  const TemaView({super.key});

  @override
  Widget build(BuildContext context) {
    final offline = Get.find<ConnectivityController>().offline;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Pilih Tema Warna')),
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
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 16),
                  child: Column(
                    children: [
                      SkeletonBox(tinggi: 24, lebar: 220, radius: 4),
                      SizedBox(height: 16),
                      SkeletonKartu(tinggi: 132),
                      SizedBox(height: 12),
                      SkeletonKartu(tinggi: 132),
                      SizedBox(height: 12),
                      SkeletonKartu(tinggi: 132),
                    ],
                  ),
                ),
                kosong: (_) => EmptyStateView(
                  icon: Icons.palette_outlined,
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

  final PilihTemaController controller;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Pilih tampilan favoritmu', style: textTheme.titleLarge),
              const SizedBox(height: 16),
              for (final palet in TemaPalet.daftar) ...[
                Obx(
                  () => _KartuTema(
                    palet: palet,
                    terpilih: controller.temaCtrl.tema.value == palet.key,
                    onTap: () => controller.pilih(palet.key),
                  ),
                ),
                const SizedBox(height: 12),
              ],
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
                  label: Get.find<LocaleController>().tr('next'),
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

class _KartuTema extends StatelessWidget {
  const _KartuTema({
    required this.palet,
    required this.terpilih,
    required this.onTap,
  });

  final TemaPalet palet;
  final bool terpilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        height: 132,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: terpilih ? palet.primaryLight : AppColors.border,
            width: terpilih ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: palet.primaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SALDO KECIL',
                            style: textTheme.labelSmall?.copyWith(
                              fontSize: 8,
                              color: palet.primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Rp 500.000',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall?.copyWith(
                              fontSize: 13,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    height: 24,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: palet.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '+ Catatan',
                      style: textTheme.labelSmall?.copyWith(
                        fontSize: 9,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: CircularProgressIndicator(
                      value: 0.66,
                      strokeWidth: 6,
                      backgroundColor: AppColors.border,
                      valueColor: AlwaysStoppedAnimation(palet.primary),
                    ),
                  ),
                  if (terpilih) ...[
                    const SizedBox(width: 8),
                    Icon(
                      Icons.check_circle,
                      size: 20,
                      color: palet.primaryLight,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(palet.nama, style: textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}
