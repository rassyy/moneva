import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/skeleton.dart';
import 'home_controller.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  void _tidakTersedia(BuildContext context, String pesan) {
    Get.snackbar(
      'Belum dibuat',
      pesan,
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  Widget build(BuildContext context) {
    final connectivity = Get.find<ConnectivityController>();

    return Column(
      children: [
        Obx(
          () => PageHeader(
            judul: '${controller.sapaan.value}, Rasya',
            sub: controller.tanggal.value,
            trailing: IconButton(
              onPressed: () => _tidakTersedia(
                context,
                'Daftar peringatan menyusul di T14.',
              ),
              icon: const Icon(Icons.notifications_outlined, size: 24),
              tooltip: 'Peringatan',
            ),
          ),
        ),
        Obx(
          () => connectivity.offline.value
              ? const OfflineStrip()
              : const SizedBox.shrink(),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: PageStateView(
              controller: controller,
              loading: (_) => ListView(
                padding: EdgeInsets.zero,
                children: const [
                  SkeletonKartu(tinggi: 96),
                  SizedBox(height: 12),
                  SkeletonKartu(tinggi: 48),
                  SizedBox(height: 12),
                  SkeletonKartu(tinggi: 116),
                  SizedBox(height: 12),
                  SkeletonList(jumlah: 3),
                ],
              ),
              kosong: (_) => ListView(
                padding: EdgeInsets.zero,
                children: [
                  AppCard(
                    tonal: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sisa saldo',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontSize: 12,
                                  ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '0',
                          style: Theme.of(context).textTheme.displaySmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Ikuti kuis onboarding buat isi pemasukan',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontSize: 12,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  EmptyStateView(
                    icon: Icons.receipt_long_outlined,
                    pesan: 'Belum ada transaksi. Mulai catat yang pertama.',
                    sub: 'Catat pengeluaran pertama biar sisa saldo kelihatan.',
                    aksiLabel: 'Tambah',
                    onAksi: () => _tidakTersedia(
                      context,
                      'Layar Tambah Transaksi menyusul di T09.',
                    ),
                  ),
                ],
              ),
              error: (_) => ErrorStateView(
                onRetry: controller.muat,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
