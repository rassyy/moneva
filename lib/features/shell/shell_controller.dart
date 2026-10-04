import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';

class ShellController extends GetxController {
  final tab = 0.obs;

  void pindah(int i) {
    tab.value = i;
  }

  /// FAB L08 (butir 8) -> L09 Tambah Transaksi.
  void tambahTransaksi() => Get.toNamed<dynamic>(AppRoutes.tambahTransaksi);
}
