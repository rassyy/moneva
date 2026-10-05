import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import '../../core/routes/app_routes.dart';
import '../../core/state/badge_bell_controller.dart';
import '../../core/state/page_state_controller.dart';
import '../../data/database/db_helper.dart';
import '../shell/shell_controller.dart';
import 'ringkas_bulan.dart';

/// L08 Beranda (DESIGN.md bagian 6 L08). Semua data lokal:
/// - t_transaksi periode berjalan -> kartu saldo, donut, top-3 (ringkas_bulan)
/// - t_peringatan belum dibaca    -> strip alert + badge lonceng
/// - t_hutang_piutang berjalan    -> kartu hutang
class HomeController extends PageStateController {
  final sapaan = 'Pagi'.obs;
  final tanggal = ''.obs;
  final namaUser = 'Rasya'.obs;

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

  /// Sisa t_hutang_piutang status 'berjalan' (kartu hutang, 0 tetap tampil).
  double harusTerima = 0;
  double harusBayar = 0;

  PeriodeBulan periode = PeriodeBulan.dari(DateTime.now());

  /// Label profil L07 (DESIGN L08 butir 3, label internal bukan label klaster).
  static const String profil = 'Seimbang';

  @override
  void onInit() {
    super.onInit();
    _siapkanWaktu();
  }

  Future<void> _siapkanWaktu() async {
    await initializeDateFormatting('id_ID');
    final now = DateTime.now();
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

    periode = PeriodeBulan.dari(DateTime.now());
    final semua = await db.transaksiDao.byUser(userId);
    if (semua.isEmpty) {
      _kosongkan();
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
    ringkas = RingkasBulan.hitung(transaksi: bulanIni, kategori: kategori);
    terakhir = semua.take(5).toList();

    await _muatPeringatan(db, userId, kategori);
    await _muatHutang(db, userId);
    return true;
  }

  void _kosongkan() {
    ringkas = RingkasBulan.kosong;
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

  Future<void> _muatHutang(DbHelper db, int userId) async {
    harusTerima = 0;
    harusBayar = 0;
    final rows = await db.hutangPiutangDao.berjalan(userId);
    for (final r in rows) {
      final nominal = ((r['nominal'] as num?) ?? 0).toDouble();
      final dibayar = ((r['dibayar'] as num?) ?? 0).toDouble();
      final sisa = nominal - dibayar;
      if (r['arah'] == 'piutang') {
        harusTerima += sisa;
      } else {
        harusBayar += sisa;
      }
    }
  }

  /// Strip alert "Lihat" -> tab Anggaran (DESIGN 2.3).
  void keAnggaran() => Get.find<ShellController>().pindah(2);

  /// Lonceng L08 -> L15 Daftar Peringatan (T14).
  void kePeringatan() => Get.toNamed<dynamic>(AppRoutes.peringatan);

  /// Kartu hutang -> L16 (T15).
  void keHutang() => Get.snackbar(
    'Belum dibuat',
    'Hutang piutang menyusul di T15.',
    snackPosition: SnackPosition.BOTTOM,
    duration: const Duration(milliseconds: 1500),
  );

  /// Tombol kosong "Catat transaksi pertama" -> L09.
  void tambahTransaksi() => Get.toNamed<dynamic>(AppRoutes.tambahTransaksi);
}
