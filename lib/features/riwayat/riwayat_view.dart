import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/skeleton.dart';
import 'riwayat_controller.dart';

class RiwayatView extends GetView<RiwayatController> {
  const RiwayatView({super.key});

  @override
  Widget build(BuildContext context) {
    final connectivity = Get.find<ConnectivityController>();

    return Column(
      children: [
        const PageHeader(judul: 'Riwayat'),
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
              loading: (_) => const SkeletonList(jumlah: 6),
              kosong: (_) => const EmptyStateView(
                icon: Icons.receipt_long_outlined,
                pesan: 'Belum ada riwayat',
                sub: 'Transaksi yang kamu catat bakal muncul di sini.',
              ),
              error: (_) => ErrorStateView(onRetry: controller.muat),
            ),
          ),
        ),
      ],
    );
  }
}
