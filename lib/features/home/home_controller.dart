import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import '../../core/date/sekarang.dart';
import '../../core/routes/app_routes.dart';
import '../../core/state/badge_bell_controller.dart';
import '../../core/state/page_state_controller.dart';
import '../../data/database/db_helper.dart';
import '../shell/shell_controller.dart';
import 'ringkas_bulan.dart';

/// Tingkat kesehatan keuangan untuk pill dinamis di Hero Card Beranda.
enum TingkatProfil { aman, normal, waspada, bahaya }

class StatusProfilBeranda {
  const StatusProfilBeranda({required this.label, required this.tingkat});

  final String label;
  final TingkatProfil tingkat;
}

/// L08 Beranda (DESIGN.md bagian 6 L08). Semua data lokal:
/// - t_dompet + t_transaksi periode berjalan -> kartu saldo, alokasi, top-3
/// - t_peringatan belum dibaca + t_profil_keuangan -> strip alert, badge, pill status
/// - t_hutang_piutang berjalan -> kartu hutang
class HomeController extends PageStateController {
  final sapaan = 'Pagi'.obs;
  final tanggal = ''.obs;
  final namaUser = 'Pengguna'.obs;

  /// Badge lonceng L08 + L13 (DESIGN 5.11). Sumber tunggal di
  /// [BadgeBellController]; HomeController cuma mengisi ulang saat muat.
  BadgeBellController get badge => Get.find<BadgeBellController>();

  /// Ringkasan bulan berjalan (terisi kalau status siap).
  RingkasBulan ringkas = RingkasBulan.kosong;

  /// 5 transaksi terbaru semua periode - kartu "Terakhir" (DESIGN L08 butir 7).
  List<Map<String, Object?>> terakhir = const [];

  /// Peringatan belum dibaca paling mendesak (persen_pemakaian tertinggi).
  /// null = ga ada peringatan -> strip alert disembunyikan.
  Map<String, Object?>? peringatan;
  String namaKategoriPeringatan = 'Anggaran';
  double? sisaAnggaranPeringatan;

  /// Skor sensitivitas dari t_profil_keuangan (null jika belum ada).
  double? skorSensitivitas;

  /// Sisa t_hutang_piutang status 'berjalan' (kartu hutang, 0 tetap tampil).
  /// Di-refresh juga oleh L16 (T15) setiap mutasi, biar kartu di L08 dan
  /// kartu ringkasan L16 tidak pernah beda.
  double harusTerima = 0;
  double harusBayar = 0;

  PeriodeBulan periode = PeriodeBulan.dari(sekarang());

  /// Status/profil dinamis untuk Hero Card Beranda: bereaksi langsung ke
  /// peringatan anggaran (lewat/bahaya/waspada), saldo minus, dan rasio sisa.
  StatusProfilBeranda get statusProfil {
    final level = peringatan?['level'] as String?;
    if (level == 'lewat' || ringkas.sisa < 0) {
      return const StatusProfilBeranda(
        label: 'Overbudget',
        tingkat: TingkatProfil.bahaya,
      );
    }
    if (level == 'bahaya') {
      return const StatusProfilBeranda(
        label: 'Hampir Habis',
        tingkat: TingkatProfil.bahaya,
      );
    }
    if (level == 'waspada') {
      return const StatusProfilBeranda(
        label: 'Waspada',
        tingkat: TingkatProfil.waspada,
      );
    }
    if (ringkas.totalDana > 0 &&
        ringkas.pengeluaran > 0 &&
        ringkas.persenSisa < 30) {
      return const StatusProfilBeranda(
        label: 'Menipis',
        tingkat: TingkatProfil.waspada,
      );
    }
    if (ringkas.totalDana > 0 &&
        ringkas.pengeluaran > 0 &&
        ringkas.persenSisa >= 75) {
      return const StatusProfilBeranda(
        label: 'Profil: Hemat',
        tingkat: TingkatProfil.aman,
      );
    }
    if (skorSensitivitas != null && skorSensitivitas! <= 0.65) {
      return const StatusProfilBeranda(
        label: 'Profil: Ketat',
        tingkat: TingkatProfil.normal,
      );
    }
    return const StatusProfilBeranda(
      label: 'Profil: Seimbang',
      tingkat: TingkatProfil.normal,
    );
  }

  @override
  void onInit() {
    super.onInit();
    _siapkanWaktu();
  }

  Future<void> _siapkanWaktu() async {
    await initializeDateFormatting('id_ID');
    final now = sekarang();
    final jam = now.hour;
    sapaan.value = jam < 11
        ? 'Pagi'
        : jam < 15
            ? 'Siang'
            : jam < 18
                ? 'Sore'
                : 'Malam';
    tanggal.value = DateFormat('EEEE, d MMMM', 'id_ID').format(now);
  }

  @override
  Future<bool> ambilData() async {
    if (!Get.isRegistered<DbHelper>()) {
      throw StateError('DbHelper belum terdaftar');
    }
    final db = Get.find<DbHelper>();
    final user = await db.userDao.sesiAktif();
    if (user == null) return false;

    final userId = user['id']! as int;
    final nama = user['nama'] as String?;
    if (nama != null && nama.isNotEmpty) namaUser.value = nama;

    // Badge lonceng dihitung dari t_peringatan, terpisah dari transaksi -
    // jadi tetap benar walau L08 sedang kosong (tidak ada transaksi).
    await badge.muatBadge();

    // Hitung total saldo awal semua dompet user supaya Sisa saldo di Beranda
    // sinkron dengan saldo awal yang diisi di Kelola Dompet.
    final dompet = await db.dompetDao.byUser(userId);
    var totalSaldoAwal = 0.0;
    for (final d in dompet) {
      totalSaldoAwal += ((d['saldo_awal'] as num?) ?? 0).toDouble();
    }

    // Baca profil keuangan K-Means (jika ada) untuk pill status dinamis.
    final profilDb = await db.profilKeuanganDao.byUser(userId);
    skorSensitivitas = (profilDb?['skor_sensitivitas'] as num?)?.toDouble();

    periode = PeriodeBulan.dari(sekarang());
    final semua = await db.transaksiDao.byUser(userId);
    if (semua.isEmpty) {
      _kosongkan(saldoAwal: totalSaldoAwal);
      return false;
    }

    final kategori = <Map<String, Object?>>[
      ...await db.kategoriDao.bawaan(),
      ...await db.kategoriDao.milikUser(userId),
    ];
    final bulanIni = await db.transaksiDao.rentangTanggal(
      userId,
      periode.mulai,
      periode.sampai,
    );
    ringkas = RingkasBulan.hitung(
      transaksi: bulanIni,
      kategori: kategori,
      saldoAwal: totalSaldoAwal,
    );
    terakhir = semua.take(5).toList();

    await _muatPeringatan(db, userId, kategori);
    await _muatHutang(db, userId);
    return true;
  }

  void _kosongkan({double saldoAwal = 0}) {
    ringkas = saldoAwal == 0
        ? RingkasBulan.kosong
        : RingkasBulan(
            pemasukan: 0,
            pengeluaran: 0,
            saldoAwal: saldoAwal,
            perKategori: const [],
          );
    terakhir = const [];
    peringatan = null;
    sisaAnggaranPeringatan = null;
    harusTerima = 0;
    harusBayar = 0;
  }

  /// Strip alert (DESIGN 5.10) - cuma 1 strip: kategori paling mendesak.
  Future<void> _muatPeringatan(
    DbHelper db,
    int userId,
    List<Map<String, Object?>> kategori,
  ) async {
    peringatan = null;
    sisaAnggaranPeringatan = null;

    final rows = await db.peringatanDao.belumDibaca(userId);
    if (rows.isEmpty) return;

    var teratas = rows.first;
    for (final r in rows) {
      final persen = ((r['persen_pemakaian'] as num?) ?? 0).toDouble();
      final persenTeratas =
          ((teratas['persen_pemakaian'] as num?) ?? 0).toDouble();
      if (persen > persenTeratas) teratas = r;
    }
    peringatan = teratas;

    final kategoriId = teratas['kategori_id'] as int?;
    for (final k in kategori) {
      if (k['id'] == kategoriId) {
        namaKategoriPeringatan = (k['nama'] as String?) ?? namaKategoriPeringatan;
        break;
      }
    }

    // "... sisa {nilai}" - sisa batas anggaran kategori di periode ini.
    final anggaran = await db.anggaranDao.periode(userId, periode.kunci);
    for (final a in anggaran) {
      if (a['kategori_id'] != kategoriId) continue;
      final batas = ((a['batas_nominal'] as num?) ?? 0).toDouble();
      var keluar = 0.0;
      for (final b in ringkas.perKategori) {
        if (b.kategoriId == kategoriId) keluar = b.nilai;
      }
      sisaAnggaranPeringatan = batas - keluar;
      break;
    }
  }

  /// Kartu hutang L08 (butir 6) = total sisa 'berjalan' per arah.
  Future<void> _muatHutang(DbHelper db, int userId) async {
    final total =
        await db.hutangPiutangDao.totalSisaPerArah(userId);
    harusTerima = total['piutang'] ?? 0;
    harusBayar = total['hutang'] ?? 0;
  }

  /// Strip alert "Lihat" -> tab Anggaran (DESIGN 2.3).
  void keAnggaran() => Get.find<ShellController>().pindah(2);

  /// Section "Lihat semua" -> tab Riwayat.
  void keRiwayat() => Get.find<ShellController>().pindah(1);

  /// Aksi cepat Dompet -> L14 Kelola Dompet.
  void keDompet() => Get.toNamed<dynamic>(AppRoutes.dompet);

  /// Lonceng L08 -> L15 Daftar Peringatan (T14).
  void kePeringatan() => Get.toNamed<dynamic>(AppRoutes.peringatan);

  /// Kartu hutang L08 -> L16 Hutang Piutang (T15).
  void keHutang() => Get.toNamed<dynamic>(AppRoutes.hutang);

  /// Tombol kosong "Catat transaksi pertama" -> L09.
  void tambahTransaksi() => Get.toNamed<dynamic>(AppRoutes.tambahTransaksi);
}
