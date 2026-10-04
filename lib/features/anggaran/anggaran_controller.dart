import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/state/page_state_controller.dart';
import '../../core/utils/formatter.dart' as fmt;
import '../../data/database/db_helper.dart';
import '../home/ringkas_bulan.dart';
import 'anggaran_model.dart';
import 'anggaran_sheet.dart';

/// L12 Anggaran (DESIGN.md bagian 6 L12) - butir 1..6:
/// 1. top bar "Anggaran" + chip periode "Oktober 2026" (tap -> bulan
///    sebelumnya/berikutnya)
/// 2. kartu ringkasan 3 kolom Total / Terpakai / Sisa
/// 3. daftar kartu per kategori + progress bar (5.6) + link "Ubah batas"
/// 4. urut: kategori lewat batas dulu, lalu persen tertinggi
/// 5. bottom nav tab Anggaran aktif (di ShellView)
/// 6. "Ubah batas" -> sheet nominal + stepper cepat (+/-10.000)
///
/// Peringatan (PRD bagian 8): tiap muat dihitung ulang dari t_transaksi lalu
/// t_peringatan ditulis satu baris per t_anggaran (unik kategori + periode),
/// jadi refresh ga nambah baris - cuma level/persen yang naik. Notifikasi
/// lokal belum dibuat (T18).
class AnggaranController extends PageStateController {
  /// Periode aktif 'YYYY-MM' (default bulan berjalan).
  PeriodeBulan periode = PeriodeBulan.dari(DateTime.now());

  /// Label chip periode, contoh "Oktober 2026".
  String labelPeriode = '';

  /// Ringkasan + baris siap render (terisi kalau status siap).
  RingkasAnggaran ringkas = RingkasAnggaran.kosong;

  /// Ambang waspada hasil baca t_profil_keuangan (fallback 0.75).
  double ambang = kAmangWaspadaBawaan;

  /// true kalau t_profil_keuangan user ada (kuis sudah pernah jalan).
  bool adaProfil = false;

  /// Kategori lengkap (bawaan + custom) buat sheet tambah batas.
  List<Map<String, Object?>> kategoriOpsi = const [];

  /// Baris yang lagi diedit di sheet (null = tambah baru).
  BarisAnggaran? baris;
  int? kategoriTerpilih;

  int? userId;

  @override
  void onInit() {
    super.onInit();
    labelPeriode = fmt.labelPeriode(periode.kunci);
  }

  @override
  Future<bool> ambilData() async {
    if (!Get.isRegistered<DbHelper>()) {
      throw StateError('DbHelper belum terdaftar');
    }
    final db = Get.find<DbHelper>();
    final user = await db.userDao.sesiAktif();
    if (user == null) return false;
    userId = user['id']! as int;
    labelPeriode = fmt.labelPeriode(periode.kunci);

    kategoriOpsi = <Map<String, Object?>>[
      ...await db.kategoriDao.bawaan(),
      ...await db.kategoriDao.milikUser(userId!),
    ];

    final profil = await db.profilKeuanganDao.byUser(userId!);
    adaProfil = profil != null;
    ambang = ambangWaspada((profil?['skor_sensitivitas'] as num?)?.toDouble());

    final anggaran = await db.anggaranDao.periode(userId!, periode.kunci);
    final transaksi = await db.transaksiDao.rentangTanggal(
      userId!,
      periode.mulai,
      periode.sampai,
    );
    final peringatan = await db.peringatanDao.byUser(userId!);

    ringkas = hitungRingkas(
      anggaran: anggaran,
      kategori: kategoriOpsi,
      transaksi: transaksi,
      sensitivitas: (profil?['skor_sensitivitas'] as num?)?.toDouble(),
      peringatan: peringatan,
    );

    await _tulisPeringatan(db, ringkas);

    return anggaran.isNotEmpty;
  }

  /// Tulis t_peringatan per kategori:
  /// - belum ada baris + level terhitung -> insert
  /// - baris ada + level sekarang lebih parah -> update level + persen
  /// - level null (di bawah ambang) -> ga ada baris baru
  /// Kuncinya [PeringatanDao.byAnggaran] = satu baris per kategori per bulan.
  Future<void> _tulisPeringatan(DbHelper db, RingkasAnggaran hasil) async {
    if (userId == null) return;
    final waktu = DateTime.now().toIso8601String();

    for (final b in hasil.baris) {
      final levelBaru = levelUntuk(b.rasio, ambang);
      if (levelBaru == null) continue;

      final ada = await db.peringatanDao.byAnggaran(b.anggaranId);
      if (ada == null) {
        await db.peringatanDao.insert({
          'user_id': userId,
          'anggaran_id': b.anggaranId,
          'kategori_id': b.kategoriId,
          'level': levelBaru,
          'persen_pemakaian': b.persen.toDouble(),
          'sudah_dibaca': 0,
          'dibuat_pada': waktu,
        });
        continue;
      }

      final levelLama = ada['level'] as String?;
      final gabungan = levelTerparah(levelLama, levelBaru);
      final persenLama =
          (ada['persen_pemakaian'] as num?)?.toDouble() ?? 0;
      if (gabungan != levelLama || persenLama != b.persen.toDouble()) {
        await db.peringatanDao.update(ada['id']! as int, {
          'level': gabungan,
          'persen_pemakaian': b.persen.toDouble(),
        });
      }
    }
  }

  /// Pindah periode (chip periode L12 butir 1) lalu muat ulang.
  Future<void> geserPeriode(int bulan) async {
    final dasar = DateTime(
      int.parse(periode.kunci.substring(0, 4)),
      int.parse(periode.kunci.substring(5, 7)),
    );
    periode = PeriodeBulan.dari(DateTime(dasar.year, dasar.month + bulan, 1));
    labelPeriode = fmt.labelPeriode(periode.kunci);
    await muat();
  }

  /// Simpan batas kategori di periode aktif (insert atau update).
  /// [batas] wajib > 0, [kategoriId] wajib diisi (validasi dipanggil sheet).
  /// Toast "Batas tersimpan" responsibility-nya sheet (UI), bukan di sini.
  Future<bool> simpanBatas({
    required int kategoriId,
    required double batas,
  }) async {
    if (userId == null || kategoriId <= 0 || batas <= 0) return false;

    await Get.find<DbHelper>().anggaranDao.simpanBatas(
          userId: userId!,
          kategoriId: kategoriId,
          periodeBulan: periode.kunci,
          batasNominal: batas,
        );
    await muat();
    return true;
  }

  /// Hapus batas satu kategori di periode aktif (CRUD t_anggaran).
  Future<bool> hapusBatas(int anggaranId) async {
    if (userId == null) return false;
    await Get.find<DbHelper>().anggaranDao.hapusBatas(anggaranId);
    await muat();
    return true;
  }

  /// Buka sheet Ubah/Tambah batas (DESIGN 5.12 + L12 butir 6).
  /// [barisDipilih] null = tambah batas baru, ada = ubah batas kategori itu.
  Future<void> bukaSheet({BarisAnggaran? barisDipilih}) async {
    baris = barisDipilih;
    kategoriTerpilih = barisDipilih?.kategoriId;
    await Get.bottomSheet<void>(
      AnggaranSheet(controller: this),
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    );
    baris = null;
    kategoriTerpilih = null;
  }

  /// Nama kategori dari daftar t_kategori (buat chip di sheet).
  String namaKategori(int? kategoriId) {
    if (kategoriId == null) return '';
    for (final k in kategoriOpsi) {
      if ((k['id'] as num?)?.toInt() == kategoriId) return k['nama']! as String;
    }
    return '';
  }

  /// Warna hex kategori (buat ikon sheet).
  String warnaKategori(int? kategoriId) {
    if (kategoriId == null) return '#6B7280';
    for (final k in kategoriOpsi) {
      if ((k['id'] as num?)?.toInt() == kategoriId) {
        return (k['warna'] as String?) ?? '#6B7280';
      }
    }
    return '#6B7280';
  }

  /// Tombol kosong "Ikuti kuis" -> L04 (DESIGN L12 state kosong).
  void keKuis() => Get.toNamed<dynamic>(AppRoutes.kuis);
}
