import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/state/page_state_controller.dart';
import '../../data/database/db_helper.dart';
import 'riwayat_filter.dart';

/// L10 Riwayat (DESIGN.md bagian 6 L10): daftar per hari dari t_transaksi
/// + join nama/warna kategori, chip filter jenis + kategori + hari ini +
/// dompet, search deskripsi, tap baris -> L11.
class RiwayatController extends PageStateController {
  final cari = TextEditingController();

  /// Search aktif (observable - biar Obx di daftar ikut ke-update).
  final kata = ''.obs;
  final jenisFilter = 'semua'.obs;
  final kategoriFilter = RxnInt();

  /// Chip "Hari ini" + "Semua dompet" (DESIGN L10 butir 3, fix Tahap 3).
  final hariIniFilter = false.obs;
  final dompetFilter = RxnInt();

  final daftarTransaksi = <Map<String, Object?>>[].obs;
  final daftarKategori = <Map<String, Object?>>[].obs;
  final daftarDompet = <Map<String, Object?>>[].obs;

  FilterRiwayat get filter => FilterRiwayat(
    jenis: jenisFilter.value,
    kategoriId: kategoriFilter.value,
    kata: kata.value,
    hariIni: hariIniFilter.value,
    dompetId: dompetFilter.value,
  );

  List<Map<String, Object?>> get hasil => terapkanFilter(
    daftarTransaksi,
    filter,
  );

  List<GrupHari> get kelompok => kelompokPerHari(hasil);

  bool get adaFilterAktif => filter.aktif;

  /// 'Belum ada transaksi' (data kosong) vs 'filter ga cocok' (ada data).
  bool get kosongKarenaFilter =>
      status.value == PageStatus.siap && kelompok.isEmpty;

  String namaKategori(int? id) {
    for (final k in daftarKategori) {
      if ((k['id'] as num?)?.toInt() == id) return k['nama']! as String;
    }
    return 'Semua kategori';
  }

  String namaDompet(int? id) {
    for (final d in daftarDompet) {
      if ((d['id'] as num?)?.toInt() == id) return d['nama']! as String;
    }
    return 'Semua dompet';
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

    final baris = await db.transaksiDao.riwayat(userId);
    final kategori = <Map<String, Object?>>[
      ...await db.kategoriDao.bawaan(),
      ...await db.kategoriDao.milikUser(userId),
    ];
    daftarTransaksi.assignAll(baris);
    daftarKategori.assignAll(kategori);
    daftarDompet.assignAll(await db.dompetDao.byUser(userId));
    return baris.isNotEmpty;
  }

  void ubahJenis(String nilai) => jenisFilter.value = nilai;

  void pilihKategoriFilter(int? id) => kategoriFilter.value = id;

  void toggleHariIni() => hariIniFilter.value = !hariIniFilter.value;

  void pilihDompetFilter(int? id) => dompetFilter.value = id;

  void ubahKata(String nilai) => kata.value = nilai;

  void bersihkanFilter() {
    cari.clear();
    kata.value = '';
    jenisFilter.value = 'semua';
    kategoriFilter.value = null;
    hariIniFilter.value = false;
    dompetFilter.value = null;
  }

  /// Baris (5.5) -> L11 Detail Transaksi.
  void bukaDetail(int id) =>
      Get.toNamed<dynamic>(AppRoutes.detailTransaksi, arguments: id);

  @override
  void onClose() {
    cari.dispose();
    super.onClose();
  }
}
