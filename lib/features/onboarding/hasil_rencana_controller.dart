import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/state/page_state_controller.dart';
import '../../data/database/db_helper.dart';
import 'kuis_pertanyaan.dart';
import 'rencana_alokasi.dart';

/// L07 Hasil Rencana Keuangan (DESIGN.md bagian 6 L07):
/// baca jawaban kuis dari t_jawaban_kuis lalu hitung alokasi bulanan
/// (lihat rencana_alokasi.dart). Lanjut "Mulai Catat" -> L08 (stack bersih).
class HasilRencanaController extends PageStateController {
  JawabanKuis jawaban = JawabanKuis.kosong;
  String statusUser = 'mahasiswa';
  RencanaAlokasi? rencana;

  /// Nama profil KMeans - statis dulu, AiService dipanggil di T18
  /// (label klaster tidak ditampilkan, DESIGN keputusan 1).
  static const namaProfil = 'Seimbang';

  @override
  Future<bool> ambilData() async {
    if (!Get.isRegistered<DbHelper>()) {
      throw StateError('DbHelper belum terdaftar');
    }
    final db = Get.find<DbHelper>();
    final user = await db.userDao.sesiAktif();
    if (user == null) return false;

    statusUser = (user['status'] as String?) ?? 'mahasiswa';
    final rows = await db.jawabanKuisDao.byUser(user['id']! as int);
    jawaban = JawabanKuis.dariBaris(rows);
    rencana = hitungRencana(jawaban, kategoriSeed: DbHelper.kategoriBawaanSeed);
    return true;
  }

  /// Tombol "Mulai Catat" -> L08, onboarding ditutup (stack bersih).
  void mulaiCatat() => Get.offAllNamed<dynamic>(AppRoutes.shell);
}

class HasilRencanaBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(HasilRencanaController());
  }
}
