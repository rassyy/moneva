import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/state/page_state_controller.dart';
import '../../data/database/db_helper.dart';

/// L03 Pilih Status (DESIGN.md bagian 6 L3) - pilihan 'mahasiswa' | 'umum'
/// disimpan ke `t_user.status`, dipakai L4 (teks soal conditional) dan L7.
class PilihStatusController extends PageStateController {
  /// Nilai: 'mahasiswa' | 'umum' | null (belum pilih).
  final pilihan = RxnString();

  /// State loading tombol Lanjut + error simpan inline.
  final menyimpan = false.obs;
  final errorSimpan = RxnString();

  @override
  Future<bool> ambilData() async {
    final user = await Get.find<DbHelper>().userDao.sesiAktif();
    if (user == null) return false;
    pilihan.value = user['status'] as String?;
    return true;
  }

  void pilih(String status) {
    pilihan.value = status;
    errorSimpan.value = null;
  }

  bool get bisaLanjut => pilihan.value != null && !menyimpan.value;

  /// Simpan ke t_user.status lalu lanjut ke L04 (kuis).
  Future<void> lanjut() async {
    if (pilihan.value == null || menyimpan.value) return;
    menyimpan.value = true;
    errorSimpan.value = null;
    try {
      final userDao = Get.find<DbHelper>().userDao;
      final id = await userDao.sesiAktifId();
      if (id == null) {
        errorSimpan.value = 'Sesi tidak ketemu, masuk ulang dulu';
        status.value = PageStatus.kosong;
        return;
      }
      await userDao.simpanStatus(id, pilihan.value!);
      await Get.toNamed<dynamic>(AppRoutes.kuis);
    } catch (_) {
      errorSimpan.value = 'Belum tersimpan, coba lagi';
    } finally {
      menyimpan.value = false;
    }
  }
}

class PilihStatusBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(PilihStatusController());
  }
}
