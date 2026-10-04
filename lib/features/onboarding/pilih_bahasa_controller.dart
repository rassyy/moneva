import 'package:get/get.dart';

import '../../core/locale/locale_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../core/state/page_state_controller.dart';
import '../../data/database/db_helper.dart';

/// L06 Pilih Bahasa (DESIGN.md bagian 6 L6): 3 opsi (id-formal, id-santai,
/// en) sesuai DESIGN 8.1 - pilihan langsung ter-apply lewat LocaleController
/// dan disimpan ke t_user.bahasa waktu Lanjut -> L07.
class PilihBahasaController extends PageStateController {
  final menyimpan = false.obs;
  final errorSimpan = RxnString();

  LocaleController get locale => Get.find<LocaleController>();

  /// true kalau masuk dari L05 mode onboarding - lanjut ke L07;
  /// dari Profil balik ke Profil saja.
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
    locale.terapkan(user['bahasa'] as String?);
    return true;
  }

  void pilih(String kode) {
    locale.pilih(kode);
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
      await userDao.simpanBahasa(id, locale.bahasa.value);
      if (onboarding) {
        await Get.toNamed<dynamic>(AppRoutes.hasilRencana);
      } else {
        Get.back();
      }
    } catch (_) {
      errorSimpan.value = 'Bahasa belum tersimpan, coba lagi';
    } finally {
      menyimpan.value = false;
    }
  }
}

class PilihBahasaBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(PilihBahasaController());
  }
}
