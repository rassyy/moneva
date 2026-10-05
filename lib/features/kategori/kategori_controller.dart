import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/state/page_state_controller.dart';
import '../../data/database/db_helper.dart';
import 'kategori_model.dart';
import 'kategori_sheet.dart';

/// L18 Kelola Kategori (DESIGN.md bagian 6 L18) - urutan butir 1..5:
/// 1. top bar "<- Kelola Kategori" + ikon + di kanan (tambah)
/// 2. grup "Kategori bawaan" (overline): 9 baris chip warna + ikon 24 +
///    nama 14/600 + toggle mata. Tidak ada tombol hapus.
/// 3. grup "Kategori kamu": baris + chip kata kunci (maks 3, sisanya "+n")
///    + hapus `danger`
/// 4. sheet tambah kategori: nama (maks 20) + grid ikon + kata kunci
/// 5. counter "n dari 20 kategori kustom" di bawah judul grup
///
/// Batas & aturan (kartu task T16):
/// - maks 20 kategori custom
/// - nama unik case-insensitive terhadap bawaan dan custom lain
/// - kategori bawaan tidak bisa diubah/dihapus, hanya disembunyikan
/// - hapus custom yang sudah dipakai transaksi -> disembunyikan, bukan dihapus
/// - kata kunci disimpan lowercase, dipisah koma, tanpa spasi ganda; peta
///   kategori_id -> daftar kata itu yang dibaca AiService.kategorikan()
///   (PRD bagian 8)
class KategoriController extends PageStateController {
  /// Daftar siap render (2 grup + counter).
  DaftarKategori daftar = DaftarKategori.kosong;

  /// Baris custom yang lagi dibuka di sheet edit (null = tambah baru).
  BarisKategori? baris;

  /// Error inline terakhir dari sheet (bisa di-reset dari controller juga).
  String? pesanValidasi;

  /// Baris custom yang terakhir disembunyikan karena sudah dipakai transaksi
  /// (buat tombol "Batalkan" di pesan snackbar).
  BarisKategori? disembunyikanTerakhir;

  int? userId;

  /// Naik tiap [muat] selesai - dipakai Obx di luar PageStateView (ikon +
  /// di AppBar) supaya ikut rebuild setelah daftar berubah. [daftar] sendiri
  /// field biasa, bukan observable.
  final revisi = 0.obs;

  bool get modeEdit => baris != null;

  /// DESIGN L18 butir 5: tombol + nonaktif + teks batas tercapai.
  bool get bolehTambah => daftar.jumlahCustom < maksKategoriKustom;

  @override
  Future<bool> ambilData() async {
    if (!Get.isRegistered<DbHelper>()) {
      throw StateError('DbHelper belum terdaftar');
    }
    final db = Get.find<DbHelper>();
    final user = await db.userDao.sesiAktif();
    if (user == null) return false;
    userId = user['id']! as int;

    final bawaan = await db.kategoriDao.bawaan();
    final custom = await db.kategoriDao.milikUser(userId!);

    final ids = [
      ...bawaan.map((k) => (k['id'] as num?)?.toInt() ?? 0),
      ...custom.map((k) => (k['id'] as num?)?.toInt() ?? 0),
    ].where((id) => id > 0).toList();

    daftar = hitungKategori(
      bawaan: bawaan,
      custom: custom,
      jumlahTransaksiPerKategori:
          await db.kategoriDao.jumlahTransaksiSemua(ids),
    );

    revisi.value++;

    // 9 kategori bawaan selalu ada (seed T02), jadi daftar tidak pernah kosong
    // selama ada sesi user - state kosong cuma buat kasus belum login.
    return daftar.bawaan.isNotEmpty || daftar.custom.isNotEmpty;
  }

  /// Buka sheet tambah ([barisDipilih] null) atau edit satu kategori custom.
  Future<void> bukaSheet({BarisKategori? barisDipilih}) async {
    baris = barisDipilih;
    pesanValidasi = null;
    await Get.bottomSheet<void>(
      KategoriSheet(controller: this),
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    );
    baris = null;
    pesanValidasi = null;
  }

  /// Simpan kategori custom baru ([id] null) atau ubah yang lama.
  /// [warna] disimpan hex atas (#RRGGBB), [iconKey] kunci pool DESIGN bagian 9.
  Future<bool> simpan({
    int? id,
    required String nama,
    required String warna,
    required String iconKey,
    required List<String> kataKunci,
  }) async {
    if (userId == null) return false;

    // Batas 20 kategori custom (DESIGN L18 butir 5).
    if (id == null && daftar.jumlahCustom >= maksKategoriKustom) {
      pesanValidasi = 'Batas $maksKategoriKustom kategori kustom tercapai';
      return false;
    }

    // Nama wajib + maks 20 karakter (DESIGN L18 butir 4).
    final bersih = nama.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (bersih.isEmpty) {
      pesanValidasi = 'Nama kategori wajib diisi';
      return false;
    }
    if (bersih.length > maksPanjangNamaKategori) {
      pesanValidasi =
          'Nama kategori maksimal $maksPanjangNamaKategori karakter';
      return false;
    }

    // Nama unik case-insensitive terhadap bawaan + custom lain. Query DB yang
    // jadi acuan (bukan daftar in-memory) supaya tetap benar walau daftar
    // belum sempat ter-muat ulang.
    final bentrok = await Get.find<DbHelper>().kategoriDao.namaSudahDipakai(
          bersih,
          userId: userId!,
          kecualiId: id,
        );
    if (bentrok) {
      pesanValidasi = id == null
          ? 'Kategori dengan nama ini sudah ada'
          : 'Ada kategori lain dengan nama ini';
      return false;
    }

    // Kata kunci: rapikan (lowercase, spasi beruntun jadi satu, maks 20
    // karakter per kata) lalu validasi jumlah.
    final kata = <String>[];
    final dilihat = <String>{};
    for (final mentah in kataKunci) {
      final rapi = rapikanKataKunci(mentah);
      if (rapi != null && dilihat.add(rapi)) kata.add(rapi);
    }
    final errorKata = validasiKataKunci(kata);
    if (errorKata != null) {
      pesanValidasi = errorKata;
      return false;
    }

    final db = Get.find<DbHelper>();
    final kolom = <String, Object?>{
      'nama': bersih,
      'warna': _hexAtas(warna),
      'icon_key': iconKey,
      'kata_kunci': gabungKataKunci(kata),
    };

    if (id == null) {
      await db.kategoriDao.insert({
        ...kolom,
        'user_id': userId,
        'is_bawaan': 0,
        'is_hidden': 0,
      });
    } else {
      await db.kategoriDao.update(id, kolom);
    }

    pesanValidasi = null;
    await muat();
    return true;
  }

  /// Sembunyikan / tampilkan kategori (bawaan maupun custom).
  /// is_hidden cuma influential dari picker; data lama tetap pakai kategori itu
  /// (DESIGN L18 butir 2).
  Future<void> setHidden(int id, bool tersembunyi) async {
    if (userId == null) return;
    await Get.find<DbHelper>().kategoriDao.setHidden(id, tersembunyi);
    await muat();
  }

  /// Hapus kategori custom (kartu task T16):
  /// - kategori bawaan -> ditolak (UI memang tidak punya tombol hapus)
  /// - sudah dipakai transaksi -> TIDAK dihapus, disembunyikan saja
  /// - belum dipakai -> dihapus
  Future<HasilHapusKategori> hapus(int id) async {
    if (userId == null) return HasilHapusKategori.ditolak;
    final dituju = _cari(id);
    if (dituju == null) return HasilHapusKategori.ditolak;
    if (!bolehHapusKategori(dituju)) return HasilHapusKategori.ditolak;

    final db = Get.find<DbHelper>();

    if (dituju.jumlahTransaksi > 0) {
      await db.kategoriDao.setHidden(id, true);
      disembunyikanTerakhir = dituju;
      await muat();
      return HasilHapusKategori.disembunyikan;
    }

    await db.kategoriDao.delete(id);
    await muat();
    return HasilHapusKategori.dihapus;
  }

  /// Batalkan sembunyi terakhir (aksi di snackbar setelah kategori disembunyikan).
  Future<bool> batalkanSembunyi() async {
    final dituju = disembunyikanTerakhir;
    if (dituju == null) return false;
    await Get.find<DbHelper>().kategoriDao.setHidden(dituju.id, false);
    disembunyikanTerakhir = null;
    await muat();
    return true;
  }

  BarisKategori? _cari(int id) {
    for (final c in daftar.custom) {
      if (c.id == id) return c;
    }
    for (final b in daftar.bawaan) {
      if (b.id == id) return b;
    }
    return null;
  }

  /// '#f59e0b' -> '#F59E0B' (disimpan konsisten, enak dibandingkan).
  static String _hexAtas(String hex) {
    final bersih = hex.trim().toUpperCase();
    return bersih.startsWith('#') ? bersih : '#$bersih';
  }
}