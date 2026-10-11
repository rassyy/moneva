import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../data/database/db_helper.dart';
import 'kuis_pertanyaan.dart';

/// L01 Splash - tahan 1,5 detik (DESIGN.md bagian 6 L1) lalu pilih tujuan:
/// sesi login lokal ada -> Beranda (L08), belum -> Login (L02).
///
/// Fix Tahap 3: sesi ada + onboarding L03 beres tapi kuis L04 belum
/// lengkap (force-stop di tengah kuis) -> splash MELEMPAR KE KUIS, bukan
/// Beranda. Resume soal belum terjawab sudah ditangani KuisController.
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
    bool kuisSelesai = true;
    try {
      final db = Get.find<DbHelper>();
      userId = await db.userDao.sesiAktifId();
      status = userId == null
          ? null
          : (await db.userDao.sesiAktif())?['status'] as String?;
      if (userId != null && status != null && status.isNotEmpty) {
        final rows = await db.jawabanKuisDao.byUser(userId);
        kuisSelesai = kuisLengkap(JawabanKuis.dariBaris(rows));
      }
    } catch (_) {
      userId = null;
    }
    if (!Get.isRegistered<SplashController>()) return;

    if (userId == null) {
      Get.offAllNamed(AppRoutes.login);
    } else if (status == null || status.isEmpty) {
      // Sesi ada tapi onboarding L03 belum jalan.
      Get.offAllNamed(AppRoutes.pilihStatus);
    } else if (!kuisSelesai) {
      // Kuis belum lengkap -> lanjutkan kuis (resume di soal berikutnya).
      Get.offAllNamed(AppRoutes.kuis);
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
