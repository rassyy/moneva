import 'package:get/get.dart';

import '../../data/database/db_helper.dart';

/// Sumber tunggal badge lonceng (DESIGN 5.11): "Muncul kalau ada peringatan
/// belum dibaca."
///
/// Dipakai header L08 (Beranda) dan L13 (Profil) - keduanya cuma baca
/// [jumlahBelumDibaca]. Yang menulis: HomeController tiap muat, dan
/// PeringatanController (L15) setiap tandai dibaca / muat. Karena satu sumber,
/// badge L08 dan L13 selalu sama dengan isi L15 tanpa perlu saling tahu.
///
/// Kenapa service di core bukan di dalam fitur: L08, L13, dan L15 sama-sama
/// butuh, dan features tidak boleh saling import hanya untuk badge.
class BadgeBellController extends GetxController {
  final jumlahBelumDibaca = 0.obs;

  /// true kalau ada minimal satu peringatan belum dibaca.
  bool get adaBelumDibaca => jumlahBelumDibaca.value > 0;

  /// Hitung ulang dari t_peringatan untuk user sesi aktif.
  /// DB belum siap / tidak ada sesi -> badge 0, bukan error (badge bukan
  /// layar utama, tidak perlu state error sendiri).
  Future<void> muatBadge() async {
    if (!Get.isRegistered<DbHelper>()) {
      jumlahBelumDibaca.value = 0;
      return;
    }

    try {
      final db = Get.find<DbHelper>();
      final user = await db.userDao.sesiAktif();
      if (user == null) {
        jumlahBelumDibaca.value = 0;
        return;
      }
      jumlahBelumDibaca.value = await db.peringatanDao
          .hitungBelumDibaca(user['id']! as int);
    } catch (_) {
      jumlahBelumDibaca.value = 0;
    }
  }

  /// Set langsung dari pemanggil yang sudah tahu jumlahnya (L15 setelah
  /// tandai dibaca - hemat satu query).
  void set(int jumlah) =>
      jumlahBelumDibaca.value = jumlah < 0 ? 0 : jumlah;

  /// Nolkan tanpa query (logout / sesi ditutup).
  void reset() => jumlahBelumDibaca.value = 0;
}
