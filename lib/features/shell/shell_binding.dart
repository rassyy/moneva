import 'package:get/get.dart';

import '../anggaran/anggaran_controller.dart';
import '../home/home_controller.dart';
import '../profil/profil_controller.dart';
import '../riwayat/riwayat_controller.dart';
import 'shell_controller.dart';

class ShellBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ShellController>(() => ShellController());
    Get.lazyPut<HomeController>(() => HomeController());
    Get.lazyPut<RiwayatController>(() => RiwayatController());
    Get.lazyPut<AnggaranController>(() => AnggaranController());
    Get.lazyPut<ProfilController>(() => ProfilController());
  }
}
