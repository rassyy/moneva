// L13b Cadangan Data (T20) - controller export/import JSON.
//
// Layar ini diakses dari L13 "Cadangan Data". Empat state ikut aturan umum
// DESIGN.md: loading skeleton, kosong (belum ada akun aktif), error + coba
// lagi, offline strip (lihat cadangan_view.dart).
//
// Akses berkas lewat [LayananBerkasCadangan] biar share sheet / file picker
// (plugin Android) bisa diganti fake di tes.

import 'package:get/get.dart';

import '../../core/backup/cadangan_berkas.dart';
import '../../core/backup/cadangan_format.dart';
import '../../core/backup/cadangan_service.dart';
import '../../core/locale/locale_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../core/state/page_state_controller.dart';
import '../../core/theme/theme_controller.dart';
import '../../data/database/db_helper.dart';

class CadanganController extends PageStateController {
  CadanganController({LayananBerkasCadangan? berkas})
    : _berkas = berkas ?? const BerkasCadangan();

  final LayananBerkasCadangan _berkas;

  /// true selama ekspor / impor berjalan - tombol jadi loading.
  final sibuk = false.obs;

  /// Pesan status terakhir (sukses / batal / gagal) - tampil di layar.
  final pesan = RxnString();

  /// Hasil impor terakhir buat dialog ringkasan.
  final hasilImpor = Rxn<HasilImpor>();

  int? userId;

  /// Isi file yang sudah lolos validasi, menunggu keputusan mode impor.
  IsiCadangan? isiFile;

  String? _teksFile;

  @override
  Future<bool> ambilData() async {
    if (!Get.isRegistered<DbHelper>()) {
      throw StateError('DbHelper belum terdaftar');
    }
    final user = await Get.find<DbHelper>().userDao.sesiAktif();
    if (user == null) return false;
    final id = user['id'] as int?;
    if (id == null) return false;
    userId = id;
    return true;
  }

  // ---------------------------------------------------------------- Export.

  /// Ekspor 9 tabel user aktif -> file `moneva-backup-YYYYMMDD-HHmm.json`
  /// -> share sheet (pilihan "Downloads" ada di sana).
  Future<String?> ekspor() async {
    if (sibuk.value) return null;
    sibuk.value = true;
    pesan.value = null;
    try {
      final id = userId ?? await _cariUser();
      if (id == null) {
        pesan.value = 'Belum ada akun aktif. Masuk dulu sebelum ekspor.';
        return null;
      }
      final teks = await CadanganService.dariDb().ekspor(id);
      final nama = namaBerkasCadangan();
      final tersimpan = await _berkas.simpan(isi: teks, namaFile: nama);
      pesan.value = tersimpan != null
          ? 'File $tersimpan sudah dibagikan. Simpan baik-baik - isinya memuat '
              'data keuangan dan hash kata sandi kamu.'
          : 'Ekspor dibatalkan. Tidak ada file yang disimpan.';
      return tersimpan;
    } catch (_) {
      pesan.value = 'Ekspor gagal. Coba lagi.';
      return null;
    } finally {
      sibuk.value = false;
    }
  }

  // ---------------------------------------------------------------- Import.

  /// Ambil file dari file picker + validasi. Balik HasilBaca (galat = pesan
  /// siap tampil); kalau valid, [isiFile] terisi dan siap dipakai dialog
  /// pilih mode.
  Future<HasilBaca> ambilFile() async {
    if (sibuk.value) return const HasilBaca.salah('Masih memproses data.');
    pesan.value = null;
    hasilImpor.value = null;

    final teks = await _berkas.pilih();
    if (teks == null) {
      return const HasilBaca.salah('Pemilihan file dibatalkan.');
    }

    final hasil = CadanganService.dariDb().baca(teks);
    if (hasil.valid) {
      _teksFile = teks;
      isiFile = hasil.isi;
    } else {
      _teksFile = null;
      isiFile = null;
      pesan.value = hasil.galat;
    }
    return hasil;
  }

  /// Terapkan isi file terpilih dengan [mode]. Ganti = data lama habis,
  /// Gabung = id lama dilewatkan. Transaktikal: gagal di tengah = DB utuh.
  Future<HasilImpor?> jalankanImpor(ModeImpor mode) async {
    final teks = _teksFile;
    final isi = isiFile;
    if (teks == null || isi == null) {
      pesan.value = 'Belum ada file cadangan yang dipilih.';
      return null;
    }

    sibuk.value = true;
    try {
      final hasil = await CadanganService.dariDb().impor(
        isi: isi,
        mode: mode,
      );
      hasilImpor.value = hasil;
      pesan.value = mode == ModeImpor.ganti
          ? 'Data diganti: ${hasil.totalMasuk} baris masuk dari file.'
          : 'Data digabung: ${hasil.totalMasuk} baris masuk, '
              '${hasil.totalDilewati} baris lama dilewatkan.';
      return hasil;
    } catch (e) {
      // Transaksi sudah dibatalkan otomatis - data lama tetap utuh.
      pesan.value = 'Impor gagal: data lama tidak berubah. Periksa file lagi.';
      return null;
    } finally {
      sibuk.value = false;
    }
  }

  /// Jumlah baris sekarang (semua data yang hilang kalau mode Ganti).
  Future<Map<String, int>> hitungYangHilang() =>
      CadanganService.dariDb().hitungSaatIni();

  // ------------------------------------------------------- Setelah impor.

  /// Pindah ke layar awal (sama tujuannya dengan L01 Splash): data sudah
  /// berganti total jadi controller lama (Beranda / Riwayat / Anggaran /
  /// Profil) harus dibuat ulang. Preferensi tema + bahasa ikut dibaca dari
  /// data hasil impor (satu sumber: t_user, PRD bagian 6).
  Future<void> setelahImpor() async {
    isiFile = null;
    _teksFile = null;

    final db = Get.isRegistered<DbHelper>() ? Get.find<DbHelper>() : null;
    final user = await db?.userDao.sesiAktif();

    if (user != null) {
      final tema = user['tema'] as String?;
      if (tema != null && tema.isNotEmpty) {
        Get.find<ThemeController>().pilih(tema);
      }
      Get.find<LocaleController>().terapkan(user['bahasa'] as String?);
    }

    final status = user?['status'] as String? ?? '';
    if (user == null) {
      await Get.offAllNamed<dynamic>(AppRoutes.login);
    } else if (status.isEmpty) {
      await Get.offAllNamed<dynamic>(AppRoutes.pilihStatus);
    } else {
      await Get.offAllNamed<dynamic>(AppRoutes.shell);
    }
  }

  /// Buka L02 - dipakai tombol di state kosong.
  void keLogin() => Get.offAllNamed<dynamic>(AppRoutes.login);

  Future<int?> _cariUser() async {
    if (!Get.isRegistered<DbHelper>()) return null;
    return Get.find<DbHelper>().userDao.sesiAktifId();
  }
}
