import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/locale/locale_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_chip.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/skeleton.dart';
import 'profil_controller.dart';

class ProfilView extends GetView<ProfilController> {
  const ProfilView({super.key});

  void _belum(String tugas) {
    Get.snackbar(
      'Belum dibuat',
      'Fitur ini menyusul di $tugas.',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  Widget build(BuildContext context) {
    final connectivity = Get.find<ConnectivityController>();
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        const PageHeader(judul: 'Profil'),
        Obx(
          () => connectivity.offline.value
              ? const OfflineStrip()
              : const SizedBox.shrink(),
        ),
        Expanded(
          child: PageStateView(
            controller: controller,
            loading: (_) => const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                children: [
                  SkeletonKartu(tinggi: 96),
                  SizedBox(height: 12),
                  SkeletonList(jumlah: 5),
                ],
              ),
            ),
            kosong: (_) => const EmptyStateView(
              icon: Icons.person_outline,
              pesan: 'Profil belum siap',
              sub: 'Data profil muncul setelah kamu masuk.',
            ),
            error: (_) => ErrorStateView(onRetry: controller.muat),
            siap: (_) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
              children: [
                AppCard(
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor:
                            Theme.of(context).colorScheme.primaryContainer,
                        child: Text(
                          'M',
                          style: textTheme.titleLarge?.copyWith(
                            color:
                                Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Pengguna Baru',
                              style: textTheme.titleMedium),
                          const SizedBox(height: 2),
                          Text(
                            'Belum masuk akun',
                            style: textTheme.bodySmall
                                ?.copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: Row(
                    children: [
                      const AppChip(label: 'Belum ada status'),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => _belum('T04'),
                        child: Text(
                          'Atur status',
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                            color:
                                Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text('Pengaturan', style: textTheme.labelSmall),
                const SizedBox(height: 8),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _Baris(
                        ikon: Icons.palette_outlined,
                        label: 'Tema Warna',
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Obx(
                              () => Text(
                                Get.find<ThemeController>().palet.nama,
                                style: textTheme.bodySmall
                                    ?.copyWith(fontSize: 12),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.chevron_right,
                              size: 16,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                        onTap: () =>
                            Get.toNamed(AppRoutes.tema),
                      ),
                      const _Pembatas(),
                      _Baris(
                        ikon: Icons.language,
                        label: 'Bahasa Tampilan',
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Obx(
                              () => Text(
                                Get.find<LocaleController>().namaSingkat(),
                                style: textTheme.bodySmall
                                    ?.copyWith(fontSize: 12),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.chevron_right,
                              size: 16,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                        onTap: () =>
                            Get.toNamed(AppRoutes.pilihBahasa),
                      ),
                      const _Pembatas(),
                      _Baris(
                        ikon: Icons.notifications_outlined,
                        label: 'Notifikasi',
                        trailing: Obx(
                          () => Switch(
                            value: controller.notifikasi.value,
                            onChanged: (v) =>
                                controller.notifikasi.value = v,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text('Lainnya', style: textTheme.labelSmall),
                const SizedBox(height: 8),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _Baris(
                        ikon: Icons.account_balance_wallet_outlined,
                        label: 'Kelola Dompet',
                        trailing: const Icon(
                          Icons.chevron_right,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        onTap: () => _belum('T13'),
                      ),
                      const _Pembatas(),
                      _Baris(
                        ikon: Icons.category_outlined,
                        label: 'Kelola Kategori',
                        trailing: const Icon(
                          Icons.chevron_right,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        onTap: () => _belum('T16'),
                      ),
                      const _Pembatas(),
                      _Baris(
                        ikon: Icons.auto_awesome_outlined,
                        label: 'Cara Kerja AI',
                        trailing: const Icon(
                          Icons.chevron_right,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        onTap: () => _belum('T17'),
                      ),
                      const _Pembatas(),
                      _Baris(
                        ikon: Icons.replay,
                        label: 'Ulangi Kuis',
                        trailing: const Icon(
                          Icons.chevron_right,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        onTap: () => _belum('T12'),
                      ),
                      const _Pembatas(),
                      _Baris(
                        ikon: Icons.logout,
                        label: 'Keluar',
                        warnaTeks: AppColors.danger,
                        onTap: () => _belum('T12'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'MONEVA v1.0 · Dibuat pakai Flutter',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris({
    required this.ikon,
    required this.label,
    this.trailing,
    this.onTap,
    this.warnaTeks,
  });

  final IconData ikon;
  final String label;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? warnaTeks;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SizedBox(
      height: 56,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(ikon, size: 24, color: warnaTeks),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: textTheme.bodyMedium?.copyWith(
                    color: warnaTeks,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class _Pembatas extends StatelessWidget {
  const _Pembatas();

  @override
  Widget build(BuildContext context) {
    return const Divider(indent: 52, height: 1);
  }
}
