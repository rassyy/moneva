import 'package:get/get.dart';

import '../../core/locale/locale_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../core/state/badge_bell_controller.dart';
import '../../core/state/page_state_controller.dart';
import '../../core/theme/theme_controller.dart';
import '../../data/database/db_helper.dart';
import '../onboarding/kuis_controller.dart';

/// L13 Profil Pengguna (DESIGN.md bagian 6 L13):
/// 1. kartu header (avatar inisial + nama/email, atau "Mode Tamu" buat tamu)
/// 2. kartu status (chip Mahasiswa/Umum + "Ganti status" -> dialog -> kuis ulang)
/// 3. grup Pengaturan: Tema (L05), Bahasa (L06), Notifikasi (t_user.izin_notifikasi)
/// 4. grup Lainnya: Dompet (L14), Kategori (L18), Cara Kerja AI (L17),
///    Cadangan Data (T20 export/import JSON), Ulangi Kuis (dialog -> L04/L03),
///    Keluar (dialog -> L02)
/// 5. bottom nav tab Profil, 6. footer versi
///
/// Sesi lokal: t_user.sesi_aktif = 1. "Keluar" cuma menyiapkan sesi - data
/// transaksi dan jawaban kuis lokal TIDAK dihapus (PRD bagian 5: aplikasi
/// tanpa backend, semua data tinggal di HP).
class ProfilController extends PageStateController {
  // Identitas (butir 1).
  final nama = 'Pengguna Tamu'.obs;
  final email = RxnString();
  final inisial = 'T'.obs;

  /// true kalau user tanpa email + password (LoginController.lanjutTamu).
  final modeTamu = false.obs;

  /// 'mahasiswa' | 'umum' | null (belum isi status).
  final statusUser = RxnString();

  /// Ringkasan dompet (shortcut pengaturan, DESIGN L13).
  final jumlahDompet = 0.obs;
  final totalDompet = 0.0.obs;

  /// t_user.izin_notifikasi (default on per DESIGN L13 butir 3).
  final notifikasi = true.obs;

  int? userId;

  ThemeController get tema => Get.find<ThemeController>();
  LocaleController get locale => Get.find<LocaleController>();

  /// Label status buat chip (DESIGN L13 butir 2).
  String get labelStatus => switch (statusUser.value) {
    'mahasiswa' => 'Mahasiswa',
    'umum' => 'Umum',
    _ => 'Belum diisi',
  };

  @override
  Future<bool> ambilData() async {
    if (!Get.isRegistered<DbHelper>()) {
      throw StateError('DbHelper belum terdaftar');
    }
    final db = Get.find<DbHelper>();
    final user = await db.userDao.sesiAktif();
    if (user == null) return false;
    userId = user['id']! as int;

    final mail = (user['email'] as String?)?.trim() ?? '';
    modeTamu.value = mail.isEmpty;
    email.value = mail.isEmpty ? null : mail;

    final namaAsli = (user['nama'] as String?)?.trim() ?? '';
    nama.value = modeTamu.value
        ? 'Mode Tamu'
        : (namaAsli.isNotEmpty ? namaAsli : mail);
    inisial.value = _hurufAwal(nama.value);

    final statusDb = user['status'] as String?;
    statusUser.value =
        (statusDb == null || statusDb.isEmpty) ? null : statusDb;

    // Preferensi tema + bahasa disinkronkan ke t_user (bukan shared_prefs).
    final temaKey = user['tema'] as String?;
    if (temaKey != null && temaKey.isNotEmpty) tema.pilih(temaKey);
    locale.terapkan(user['bahasa'] as String?);

    notifikasi.value = (user['izin_notifikasi'] as num?) != 0;

    // Selalu ada "Dompet Utama" sebelum kartu dompet L13 dibaca (DESIGN
    // L14 state "kosong ga mungkin" + keputusan desain 6 "default 1 Dompet
    // Utama"). Tanpa seed di sini, kunjungan pertama L13 tepat setelah kuis
    // (belum pernah buka L09/L14) nampilin "0 dompet aktif".
    await db.dompetDao.pastikanDefault(userId!);

    await muatDompet();

    return true;
  }

  /// Ringkasan dompet buat kartu shortcut (DESIGN L13). Dipisah dari
  /// [ambilData] supaya L14 bisa sinkron ulang setelah CRUD dompet.
  Future<void> muatDompet() async {
    if (userId == null) return;
    if (!Get.isRegistered<DbHelper>()) return;
    final dompet = await Get.find<DbHelper>().dompetDao.byUser(userId!);
    jumlahDompet.value = dompet.length;
    totalDompet.value = dompet.fold(
      0.0,
      (double sum, d) => sum + ((d['saldo_awal'] as num?) ?? 0).toDouble(),
    );
  }

  static String _hurufAwal(String teks) {
    for (final kode in teks.trim().runes) {
      return String.fromCharCode(kode).toUpperCase();
    }
    return '?';
  }

  // -------------------------------------------------------------- Navigasi.

  /// Butir 3: Tema -> L05 (preferensi disimpan di sana, lalu balik ke L13).
  void keTema() => Get.toNamed<dynamic>(AppRoutes.tema);

  /// Butir 3: Bahasa -> L06.
  void keBahasa() => Get.toNamed<dynamic>(AppRoutes.pilihBahasa);

  /// Butir 4: Kelola Dompet -> L14 (T13).
  void keDompet() => Get.toNamed<dynamic>(AppRoutes.dompet);

  /// Lonceng header L13 -> L15 Daftar Peringatan (T14).
  void kePeringatan() => Get.toNamed<dynamic>(AppRoutes.peringatan);

  /// Butir 4: Kelola Kategori -> L18 (T16).
  void keKategori() => Get.toNamed<dynamic>(AppRoutes.kelolaKategori);

  /// L17 Cara Kerja AI (T17) - juga dibuka dari info kecil di bawah label
  /// "AI: {kategori}" di L09.
  /// Butir 4: Cara Kerja AI -> L17 (T17). Dipanggil juga dari info kecil di
  /// bawah label "AI: {kategori}" di L09.
  void keCaraAi() => Get.toNamed<dynamic>(AppRoutes.caraKerjaAi);

  /// T20: Cadangan Data (ekspor/import JSON) -> L13b.
  void keCadangan() => Get.toNamed<dynamic>(AppRoutes.cadangan);

  // ---------------------------------------------------- Ganti statusUser/kuis.

  /// DESIGN L13 butir 2: "Ganti status" -> dialog -> kuis ulang dari Q1
  /// (wajib reset jawaban + profil keuangan, biar pertanyaan conditional L04
  /// ikut berubah sesuai status baru).
  Future<void> gantiStatusDanUlangKuis() async {
    if (userId == null) return;
    final db = Get.find<DbHelper>();
    await db.jawabanKuisDao.hapusSemua(userId!);
    await db.profilKeuanganDao.hapus(userId!);
    // statusUser dikosongkan dulu supaya L03 terbuka fresh (L03 baca t_user.statusUser).
    await db.userDao.simpanStatus(userId!, '');
    Get.delete<KuisController>(force: true);
    await Get.offAllNamed<dynamic>(AppRoutes.pilihStatus);
  }

  /// Butir 4: "Ulangi Kuis" -> dialog -> L04. Jawaban kuis lama + profil
  /// keuangan dibuang, lalu kuis dibuka lagi dari Q1. Data transaksi lokal
  /// tetap ada.
  Future<void> ulangKuis() async {
    if (userId == null) return;
    final db = Get.find<DbHelper>();
    await db.jawabanKuisDao.hapusSemua(userId!);
    await db.profilKeuanganDao.hapus(userId!);
    Get.delete<KuisController>(force: true);
    await Get.offAllNamed<dynamic>(AppRoutes.kuis);
  }

  // ------------------------------------------------------------------ Keluar.

  /// Butir 4: "Keluar" -> dialog -> L02. Cuma t_user.sesi_aktif = 0; tidak ada
  /// data lokal yang dihapus (bisa login lagi pakai akun yang sama).
  Future<void> keluar() async {
    final db = Get.find<DbHelper>();
    await db.userDao.tutupSesi();
    userId = null;
    // Badge ikut kosong - user berikutnya tidak lihat peringatan sesi lama.
    if (Get.isRegistered<BadgeBellController>()) {
      Get.find<BadgeBellController>().reset();
    }
    await Get.offAllNamed<dynamic>(AppRoutes.login);
  }

  // -------------------------------------------------------------- Preferensi.

  /// Simpan t_user.izin_notifikasi (0/1).
  Future<void> setNotifikasi(bool nilai) async {
    notifikasi.value = nilai;
    if (userId == null) return;
    try {
      await Get.find<DbHelper>().userDao.simpanNotifikasi(userId!, nilai);
    } catch (_) {
      // Toggle tetap tampil optimistic - DB lokal gagal bukan kondisi fatal.
    }
  }
}
