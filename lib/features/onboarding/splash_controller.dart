import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../data/database/db_helper.dart';

/// L01 Splash - tahan 1,5 detik (DESIGN.md bagian 6 L1) lalu pilih tujuan:
/// sesi login lokal ada -> Beranda (L08), belum -> Login (L02).
class SplashController extends GetxController {
  @override
  void onInit() {
    super.onInit();
    _lanjut();
  }

  Future<void> _lanjut() async {
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!Get.isRegistered<SplashController>()) return;

    int? userId;
    try {
      userId = await Get.find<DbHelper>().userDao.sesiAktifId();
    } catch (_) {
      userId = null;
    }
    if (!Get.isRegistered<SplashController>()) return;

    Get.offAllNamed(userId == null ? AppRoutes.login : AppRoutes.shell);
  }
}

class SplashBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(SplashController());
  }
}
