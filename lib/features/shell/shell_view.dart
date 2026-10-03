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
      bottomNavigationBar: Obx(
        () => MonevaBottomNav(
          index: controller.tab.value,
          onPilih: controller.pindah,
        ),
      ),
    );
  }
}
