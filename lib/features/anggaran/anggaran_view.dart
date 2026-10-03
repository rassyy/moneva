import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/skeleton.dart';
import 'anggaran_controller.dart';

class AnggaranView extends GetView<AnggaranController> {
  const AnggaranView({super.key});

  @override
  Widget build(BuildContext context) {
    final connectivity = Get.find<ConnectivityController>();

    return Column(
      children: [
        const PageHeader(judul: 'Anggaran'),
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
              loading: (_) => const SkeletonList(jumlah: 5),
              kosong: (_) => EmptyStateView(
                icon: Icons.savings_outlined,
                pesan: 'Anggaran kamu belum ada',
                sub: 'Ikuti kuis dulu buat bikin anggaran sesuai kebiasaanmu.',
                aksiLabel: 'Ikuti kuis',
                onAksi: () => Get.snackbar(
                  'Belum dibuat',
                  'Kuis onboarding menyusul di T05.',
                  snackPosition: SnackPosition.BOTTOM,
                  duration: const Duration(milliseconds: 1500),
                ),
              ),
              error: (_) => ErrorStateView(onRetry: controller.muat),
            ),
          ),
        ),
      ],
    );
  }
}
