import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/state/page_state_controller.dart';
import '../../core/theme/theme_controller.dart';
import '../../data/database/db_helper.dart';

/// L05 Pilih Tema Warna (DESIGN.md bagian 6 L5):
/// pilihan langsung ter-apply lewat ThemeController (GetX), disimpan ke
/// t_user.tema waktu Lanjut. Dari onboarding lanjut ke L06, dari Profil balik.
class PilihTemaController extends PageStateController {
  final menyimpan = false.obs;
  final errorSimpan = RxnString();

  ThemeController get temaCtrl => Get.find<ThemeController>();

  /// true kalau masuk dari L04 (onboarding) - argumen route.
  bool get onboarding {
    final arg = Get.arguments;
    return arg is Map && arg['onboarding'] == true;
  }

  @override
  Future<bool> ambilData() async {
    if (!Get.isRegistered<DbHelper>()) {
      throw StateError('DbHelper belum terdaftar');
    }
    final user = await Get.find<DbHelper>().userDao.sesiAktif();
    if (user == null) return false;
    final tema = user['tema'] as String?;
    if (tema != null && tema.isNotEmpty) temaCtrl.pilih(tema);
    return true;
  }

  void pilih(String key) {
    temaCtrl.pilih(key);
    errorSimpan.value = null;
  }

  Future<void> lanjut() async {
    if (menyimpan.value) return;
    menyimpan.value = true;
    errorSimpan.value = null;
    try {
      final userDao = Get.find<DbHelper>().userDao;
      final id = await userDao.sesiAktifId();
      if (id == null) {
        errorSimpan.value = 'Sesi tidak ketemu, masuk ulang dulu';
        return;
      }
      await userDao.simpanTema(id, temaCtrl.tema.value);
      if (onboarding) {
        await Get.toNamed<dynamic>(
          AppRoutes.pilihBahasa,
          arguments: {'onboarding': true},
        );
      } else {
        Get.back();
      }
    } catch (_) {
      errorSimpan.value = 'Tema belum tersimpan, coba lagi';
    } finally {
      menyimpan.value = false;
    }
  }
}

class PilihTemaBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(PilihTemaController());
  }
}
