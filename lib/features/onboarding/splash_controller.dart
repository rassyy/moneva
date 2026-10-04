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
    String? status;
    try {
      final userDao = Get.find<DbHelper>().userDao;
      userId = await userDao.sesiAktifId();
      status = userId == null
          ? null
          : (await userDao.sesiAktif())?['status'] as String?;
    } catch (_) {
      userId = null;
    }
    if (!Get.isRegistered<SplashController>()) return;

    if (userId == null) {
      Get.offAllNamed(AppRoutes.login);
    } else if (status == null || status.isEmpty) {
      // Sesi ada tapi onboarding L03 belum jalan.
      Get.offAllNamed(AppRoutes.pilihStatus);
    } else {
      Get.offAllNamed(AppRoutes.shell);
    }
  }
}

class SplashBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(SplashController());
  }
}
