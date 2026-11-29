import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/state/page_state_controller.dart';
import '../../data/database/db_helper.dart';
import '../../data/database/transaksi_dao.dart';
import '../anggaran/anggaran_controller.dart';
import '../home/home_controller.dart';
import '../riwayat/riwayat_controller.dart';

/// L11 Detail / Edit / Hapus Transaksi (DESIGN.md bagian 6 L11).
/// Id transaksi dikirim L10 lewat Get.arguments.
class DetailController extends PageStateController {
  int? id;
  Map<String, Object?>? baris;

  String get namaKategori =>
      (baris?['kategori_nama'] as String?) ?? 'Tanpa kategori';
  String? get warnaKategori => baris?['kategori_warna'] as String?;
  String? get iconKategori => baris?['kategori_icon_key'] as String?;
  String get namaDompet => (baris?['dompet_nama'] as String?) ?? '-';
  String get deskripsi =>
      ((baris?['deskripsi'] as String?) ?? '').isEmpty
          ? 'Tanpa keterangan'
          : baris!['deskripsi']! as String;

  /// Prediksi AI ikut ditulis di L11 ("dianalisis otomatis", L09 butir 8).
  bool get otomatis =>
      ((baris?['sumber_prediksi'] as String?) ?? 'manual') != 'manual';
  double? get confidence => (baris?['confidence'] as num?)?.toDouble();

  @override
  Future<bool> ambilData() async {
    id ??= _idDariArgumen();
    if (!Get.isRegistered<DbHelper>()) {
      throw StateError('DbHelper belum terdaftar');
    }
    if (id == null) return false;

    final row = await Get.find<DbHelper>().transaksiDao.detail(id!);
    if (row == null) {
      baris = null;
      return false;
    }
    baris = row;
    return true;
  }

  int? _idDariArgumen() {
    final arg = Get.arguments;
    if (arg is int) return arg;
    if (arg is Map) return (arg['id'] as num?)?.toInt();
    return null;
  }

  /// Tombol Edit -> L09 mode update (baris lengkap lewat arguments).
  void edit() =>
      Get.toNamed<dynamic>(AppRoutes.tambahTransaksi, arguments: baris);

  /// Hapus baris -> balik ke L10 -> toast + aksi Undo 5 detik (5.15).
  Future<void> hapus() async {
    final asli = baris;
    if (id == null || asli == null) return;

    await Get.find<DbHelper>().transaksiDao.delete(id!);
    Get.back();

    Get.snackbar(
      'Transaksi dihapus',
      'Transaksi tadi bisa diurungkan selama 5 detik.',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 5),
      mainButton: TextButton(
        onPressed: () => urungkan(_barisAsli(asli)),
        child: const Text(
          'Urungkan',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
    );
    _segarkan();
  }

  /// Undo hapus: tulis balik baris asli (id ikut) lalu refresh daftar.
  Future<void> urungkan(Map<String, Object?> barisAsli) async {
    await Get.find<DbHelper>().transaksiDao.insert(barisAsli);
    Get.snackbar(
      'Transaksi dipulihkan',
      'Baris tadi balik ke daftar riwayat.',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(milliseconds: 2500),
    );
    _segarkan();
  }

  /// Kolom t_transaksi doang (buang nama/warna kategori hasil join).
  static Map<String, Object?> _barisAsli(Map<String, Object?> row) => {
    for (final k in TransaksiDao.kolomAsli)
      if (row.containsKey(k)) k: row[k],
  };

  /// Refresh L10 + L12 dulu (supaya t_peringatan terbarui) baru L08.
  Future<void> _segarkan() async {
    if (Get.isRegistered<RiwayatController>()) {
      Get.find<RiwayatController>().muat();
    }
    if (Get.isRegistered<AnggaranController>()) {
      await Get.find<AnggaranController>().muat();
    }
    if (Get.isRegistered<HomeController>()) {
      await Get.find<HomeController>().muat();
    }
  }
}

class DetailTransaksiBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(DetailController());
  }
}
