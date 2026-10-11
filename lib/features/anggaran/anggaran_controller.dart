import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/date/sekarang.dart';
import '../../core/notifikasi/notifikasi_service.dart';
import '../../core/notifikasi/notifikasi_spec.dart';
import '../../core/routes/app_routes.dart';
import '../../core/state/page_state_controller.dart';
import '../../core/utils/formatter.dart' as fmt;
import '../../data/database/db_helper.dart';
import '../home/ringkas_bulan.dart';
import '../onboarding/kuis_pertanyaan.dart';
import '../onboarding/rencana_alokasi.dart';
import '../shell/shell_controller.dart';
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
/// jadi refresh ga nambah baris - cuma level/persen yang naik. Kalau level
/// benar-benar naik (waspada -> bahaya -> lewat) dan user mengizinkan
/// notifikasi, satu notifikasi dikirim (T18).
class AnggaranController extends PageStateController {
  /// Periode aktif 'YYYY-MM' (default bulan berjalan).
  PeriodeBulan periode = PeriodeBulan.dari(DateTime.now());

  /// Label chip periode, contoh "Oktober 2026".
  String labelPeriode = '';

  /// Ringkasan + baris siap render (terisi kalau status siap).
  RingkasAnggaran ringkas = RingkasAnggaran.kosong;

  /// Ambang waspada hasil baca t_profil_keuangan (fallback 0.75).
  double ambang = kAmangWaspadaBawaan;

  /// true kalau t_profil_keuangan user ada (hasil K-Means tersimpan).
  bool adaProfil = false;

  /// true kalau user sudah pernah isi kuis (ada t_jawaban_kuis) - gerbang
  /// aksi "Pakai rencana kuis" (T22). Sengaja beda dari [adaProfil]:
  /// simpan profil K-Means bisa gagal (model belum termuat), tapi
  /// rekomendasi tetap bisa dihitung dari jawaban.
  bool adaJawabanKuis = false;

  /// Kategori lengkap (bawaan + custom) buat sheet tambah batas.
  List<Map<String, Object?>> kategoriOpsi = const [];

  /// Saran alokasi rencana kuis per kategori (T22). Dihitung ulang dari
  /// t_jawaban_kuis tiap muat, bukan disimpan di tabel baru. Hanya
  /// kategori dengan alokasi > 0 yang punya entri.
  Map<int, double> saranKuis = const {};

  /// Baris yang lagi diedit di sheet (null = tambah baru).
  BarisAnggaran? baris;
  int? kategoriTerpilih;

  /// Sorot baris di L12 dari tap item L15 (DESIGN L15 butir 2 "map ke
  /// kategori itu"): id kategori peringatan yang dibuka. Hilang waktu user
  /// tap baris lain (bukaSheet) atau pindah tab shell (pindah layar).
  final fokusKategoriId = Rxn<int>();

  int? userId;

  /// Listener pindah tab shell - sorot [fokusKategoriId] cuma berlaku di
  /// tab Anggaran, jadi hilang begitu user pindah layar (DESIGN L15:
  /// "map ke kategori itu" selama di L12 saja).
  Worker? _awasTab;

  @override
  void onInit() {
    super.onInit();
    labelPeriode = fmt.labelPeriode(periode.kunci);
    if (Get.isRegistered<ShellController>()) {
      _awasTab = ever(Get.find<ShellController>().tab, (tab) {
        if (tab != 2) fokusKategoriId.value = null;
      });
    }
  }

  @override
  void onClose() {
    _awasTab?.dispose();
    super.onClose();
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

    saranKuis = await _hitungSaran(db, userId!);
    adaJawabanKuis =
        (await db.jawabanKuisDao.byUser(userId!)).isNotEmpty;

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

  /// Tulis t_peringatan per kategori (satu baris per kategori per bulan):
  /// - belum ada baris + level terhitung -> insert
  /// - baris ada + level sekarang lebih parah -> update level + persen
  /// - level null (di bawah ambang) -> ga ada baris baru
  ///
  /// Insert dijaga di [PeringatanDao.naikLevel] (INSERT ... WHERE NOT EXISTS)
  /// supaya dua muat yang barengan tidak insert baris dobel.
  ///
  /// T18: karena t_peringatan sudah satu baris per kategori per bulan dan
  /// level-nya hanya naik, "level lama null atau lebih ringan dari level baru"
  /// persis berarti "level ini belum pernah dinotifikasi" - jadi ini juga
  /// sumber anti-spam: satu notifikasi per kategori per bulan per level.
  Future<void> _tulisPeringatan(DbHelper db, RingkasAnggaran hasil) async {
    if (userId == null) return;
    final waktu = sekarang().toIso8601String();
    final bolehKirim = await _notifikasiDiizinkan(db);

    for (final b in hasil.baris) {
      final levelBaru = levelUntuk(b.rasio, ambang);
      if (levelBaru == null) continue;

      final lama = await db.peringatanDao.byAnggaran(b.anggaranId);
      final levelLama = lama?['level'] as String?;

      await db.peringatanDao.naikLevel(
        anggaranId: b.anggaranId,
        userId: userId!,
        kategoriId: b.kategoriId,
        levelBaru: levelBaru,
        persen: b.persen.toDouble(),
        waktu: waktu,
      );

      // Level baru lebih parah dari yang tersimpan = eskalasi. Refresh dengan
      // level sama tidak memicu apa-apa.
      if (!naikLevel(levelLama, levelBaru)) continue;
      if (!bolehKirim) continue;

      await _kirimNotifikasi(
        NotifikasiAnggaran(
          kategoriId: b.kategoriId,
          periode: periode.kunci,
          level: levelBaru,
          judul: '$namaAplikasi · ${b.nama}',
          pesan: pesanNotifikasiAnggaran(b.rasio * 100),
        ),
      );
    }
  }

  /// true kalau level baru lebih parah dari level tersimpan.
  /// levelLama null = belum ada baris, jadi kandidat level apa pun eskalasi.
  static bool naikLevel(String? levelLama, String? levelBaru) {
    if (levelBaru == null) return false;
    if (levelLama == null) return true;
    return _bobotNotifikasi(levelBaru) > _bobotNotifikasi(levelLama);
  }

  static int _bobotNotifikasi(String level) => switch (level) {
        levelLewat => 3,
        levelBahaya => 2,
        levelWaspada => 1,
        _ => 0,
      };

  /// t_user.izin_notifikasi (L13 switch). Default 1 kalau kolom null.
  Future<bool> _notifikasiDiizinkan(DbHelper db) async {
    try {
      final user = await db.userDao.sesiAktif();
      return (user?['izin_notifikasi'] as num?) != 0;
    } catch (_) {
      return false;
    }
  }

  Future<void> _kirimNotifikasi(NotifikasiAnggaran n) async {
    if (!Get.isRegistered<NotifikasiService>()) return;
    await Get.find<NotifikasiService>().kirim(n);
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

  /// Isi t_anggaran periode aktif dari rencana kuis (T22, tombol
  /// "Pakai rencana kuis" di state kosong L12): INSERT kategori alokasi
  /// > 0 yang belum punya baris di periode ini. Baris yang sudah ada
  /// tidak pernah ditimpa, kategori kustom tidak ada di mapping rencana
  /// jadi dilewati. Return jumlah baris terisi, lalu muat ulang daftar.
  Future<int> pakaiRencanaKuis() async {
    if (userId == null) return 0;
    final db = Get.find<DbHelper>();
    saranKuis = await _hitungSaran(db, userId!);

    var terisi = 0;
    for (final saran in saranKuis.entries) {
      if (await db.anggaranDao.sudahAda(userId!, saran.key, periode.kunci)) {
        continue;
      }
      await db.anggaranDao.insert({
        'user_id': userId!,
        'kategori_id': saran.key,
        'periode': periode.kunci,
        'batas_nominal': saran.value.toInt().toDouble(),
      });
      terisi++;
    }
    await muat();
    return terisi;
  }

  /// Saran rencana kuis untuk satu kategori di sheet T22.
  /// 0 = tanpa saran (pill "Saran kuis" tidak dirender).
  double saranUntuk(int? kategoriId) =>
      kategoriId == null ? 0 : saranKuis[kategoriId] ?? 0;

  /// Hitung saran per kategori: baca t_jawaban_kuis lalu hitungRencana
  /// (rumus T07 di rencana_alokasi.dart - tidak diduplikasi), mapping
  /// nama -> id dari t_kategori. Hanya alokasi > 0 yang masuk.
  Future<Map<int, double>> _hitungSaran(DbHelper db, int userId) async {
    final rows = await db.jawabanKuisDao.byUser(userId);
    final rencana = hitungRencana(
      JawabanKuis.dariBaris(rows),
      kategoriSeed: DbHelper.kategoriBawaanSeed,
    );

    final idDariNama = <String, int>{};
    for (final k in kategoriOpsi) {
      final nama = k['nama']! as String;
      final id = (k['id'] as num?)?.toInt();
      if (id == null) continue;
      idDariNama.putIfAbsent(nama, () => id);
    }

    final saran = <int, double>{};
    for (final kat in rencana.kategori) {
      if (kat.alokasi <= 0) continue;
      final id = idDariNama[kat.nama];
      if (id == null) continue;
      saran[id] = kat.alokasi;
    }
    return saran;
  }

  /// Buka sheet Ubah/Tambah batas (DESIGN 5.12 + L12 butir 6).
  /// [barisDipilih] null = tambah batas baru, ada = ubah batas kategori itu.
  Future<void> bukaSheet({BarisAnggaran? barisDipilih}) async {
    // Tap baris = akhir sorot dari L15 (sorot bukan filter, sheet yang dibuka).
    fokusKategoriId.value = null;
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
