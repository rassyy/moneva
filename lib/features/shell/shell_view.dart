import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/widgets/main_bottom_nav.dart';
import '../anggaran/anggaran_view.dart';
import '../home/home_view.dart';
import '../profil/profil_view.dart';
import '../riwayat/riwayat_view.dart';
import 'shell_controller.dart';

class ShellView extends GetView<ShellController> {
  const ShellView({super.key});

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme;

    return Scaffold(
      body: Obx(
        () => IndexedStack(
          index: controller.tab.value,
          children: const [
            HomeView(),
            RiwayatView(),
            AnggaranView(),
            ProfilView(),
          ],
        ),
      ),
      // FAB L08 (squircle ringkas ala Bibit) - cuma di tab Beranda.
      floatingActionButton: Obx(() {
        if (controller.tab.value != 0) return const SizedBox.shrink();
        return FloatingActionButton.small(
          onPressed: controller.tambahTransaksi,
          backgroundColor: warna.primary,
          foregroundColor: warna.onPrimary,
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          tooltip: 'Tambah Transaksi',
          child: const Icon(Icons.add_rounded, size: 22),
        );
      }),
      bottomNavigationBar: Obx(
        () => MonevaBottomNav(
          index: controller.tab.value,
          onPilih: controller.pindah,
        ),
      ),
    );
  }
}
