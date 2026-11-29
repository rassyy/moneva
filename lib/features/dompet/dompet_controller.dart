import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/state/page_state_controller.dart';
import '../../data/database/db_helper.dart';
import '../home/home_controller.dart';
import '../profil/profil_controller.dart';
import 'dompet_model.dart';
import 'dompet_sheet.dart';

/// L14 Kelola Dompet (DESIGN.md bagian 6 L14) - urutan butir 1..5:
/// 1. top bar "<- Kelola Dompet" + ikon + di kanan (tambah)
/// 2. kartu ringkasan "Total semua dompet" 12 + angka 20/700
/// 3. daftar dompet (tinggi 68): ikon dompet 24 + nama 14/600 + saldo 14/700,
///    baris default dapat badge chip-neutral "Aktif", tap -> sheet edit
/// 4. sheet tambah dompet: nama (maks 20) + saldo awal (opsional) + tombol
/// 5. hapus dompet berisi transaksi -> dialog konfirmasi dulu
///
/// State: DESIGN L14 bilang "kosong ga mungkin (selalu ada Dompet Utama)",
/// tapi state kosong tetap ada untuk kasus tidak ada sesi user (belum login).
///
/// Catatan desain (DESIGN L14 butir 5 vs kartu task T13): DESIGN prohibit
/// hapus waktu cuma ada satu dompet; kartu task ditambah "default tidak boleh
/// dihapus kalau cuma ada satu dompet". Guard-nya sama - [bolehHapusDompet]:
/// total dompet = 1 -> hapus mati, total > 1 -> hapus boleh (default atau
/// bukan), transaksi yang masih nunjuk dompet itu pindah ke dompet default.
class DompetController extends PageStateController {
  /// Ringkasan + baris siap render.
  RingkasDompet ringkas = RingkasDompet.kosong;

  /// Baris yang lagi dibuka di sheet edit (null = tambah baru).
  BarisDompet? baris;

  /// Error inline terakhir dari sheet, disimpan supaya bisa di-reset dari
  /// controller juga (bukan cuma dari dalam sheet).
  String? pesanValidasi;

  /// Snapshot hapus terakhir, buat aksi undo di toast (DESIGN 5.15).
  _SnapHapus? _snapHapus;

  int? userId;

  /// true kalau sheet dalam mode edit.
  bool get modeEdit => baris != null;

  /// Dompet tujuan pemindahan transaksi waktu dompet lain dihapus.
  BarisDompet? get defaultDompet => ringkas.defaultDompet;

  @override
  Future<bool> ambilData() async {
    if (!Get.isRegistered<DbHelper>()) {
      throw StateError('DbHelper belum terdaftar');
    }
    final db = Get.find<DbHelper>();
    final user = await db.userDao.sesiAktif();
    if (user == null) return false;
    userId = user['id']! as int;

    // Selalu ada dompet default (DESIGN L14 state): seed "Dompet Utama" kalau
    // user belum punya dompet sama sekali.
    await db.dompetDao.pastikanDefault(userId!);

    final dompet = await db.dompetDao.byUser(userId!);
    final gerak = await db.transaksiDao.gerakPerDompet(userId!);

    // Jumlah transaksi per dompet buat pesan dialog hapus (butir 5).
    final jumlahTransaksi = <int, int>{};
    for (final d in dompet) {
      final id = d['id']! as int;
      jumlahTransaksi[id] = await db.transaksiDao.jumlahDiDompet(id);
    }

    ringkas = hitungDompet(
      dompet: dompet,
      gerak: gerak,
      jumlahTransaksi: jumlahTransaksi,
    );

    // Kartu ringkasan L13 (jumlah dompet + total saldo awal) & Beranda L08 ikut sinkron.
    if (Get.isRegistered<ProfilController>()) {
      await Get.find<ProfilController>().muatDompet();
    }
    if (Get.isRegistered<HomeController>()) {
      await Get.find<HomeController>().muat();
    }

    return ringkas.baris.isNotEmpty;
  }

  /// Buka sheet tambah ([barisDipilih] null) atau edit satu dompet.
  Future<void> bukaSheet({BarisDompet? barisDipilih}) async {
    baris = barisDipilih;
    pesanValidasi = null;
    await Get.bottomSheet<void>(
      DompetSheet(controller: this),
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    );
    baris = null;
    pesanValidasi = null;
  }

  /// Simpan dompet baru ([id] null) atau ubah dompet lama.
  /// Validasi nama wajib + maks 20 karakter, saldo tidak boleh minus.
  Future<bool> simpan({
    int? id,
    required String nama,
    required double saldoAwal,
    bool jadikanDefault = false,
  }) async {
    if (userId == null) return false;

    final errorNama = validasiNamaDompet(nama);
    if (errorNama != null) {
      pesanValidasi = errorNama;
      return false;
    }
    final errorSaldo = validasiSaldoAwal(saldoAwal);
    if (errorSaldo != null) {
      pesanValidasi = errorSaldo;
      return false;
    }

    final db = Get.find<DbHelper>();
    final bersih = nama.trim();

    if (id == null) {
      final baru = await db.dompetDao.insert({
        'user_id': userId,
        'nama': bersih,
        'saldo_awal': saldoAwal,
        'is_default': 0,
      });
      if (jadikanDefault) {
        await db.dompetDao.setDefault(userId: userId!, dompetId: baru);
      }
    } else {
      await db.dompetDao.update(id, {'nama': bersih, 'saldo_awal': saldoAwal});
      if (jadikanDefault) {
        await db.dompetDao.setDefault(userId: userId!, dompetId: id);
      }
    }

    pesanValidasi = null;
    await muat();
    return true;
  }

  /// Set satu dompet jadi default (tunggal, [DompetDao.setDefault]).
  Future<void> jadikanDefault(int dompetId) async {
    if (userId == null) return;
    await Get.find<DbHelper>().dompetDao.setDefault(
          userId: userId!,
          dompetId: dompetId,
        );
    await muat();
  }

  /// Hapus satu dompet (DESIGN L14 butir 5).
  /// - Total dompet cuma 1 -> ditolak ([bolehHapusDompet] false).
  /// - Punya transaksi -> transaksi dipindah ke dompet lain, TIDAK dihapus.
  /// - Sisa snapshot disimpan buat [undoHapus] (toast DESIGN 5.15).
  Future<bool> hapus(int dompetId) async {
    if (userId == null) return false;
    final dituju = _cari(dompetId);
    if (dituju == null) return false;
    if (!bolehHapusDompet(
      jumlahDompet: ringkas.jumlah,
      isDefault: dituju.isDefault,
    )) {
      return false;
    }

    final db = Get.find<DbHelper>();
    final row = await db.dompetDao.byId(dompetId);
    if (row == null) return false;

    // Snapshot buat undo: nama, saldo awal, status default, id transaksi.
    final transaksiIds = await db.transaksiDao.idDiDompet(dompetId);

    if (transaksiIds.isNotEmpty) {
      // Target: dompet default lain kalau ada, kalau tidak ambil dompet
      // pertama yang bukan dompet yang sedang dihapus.
      final defaultLama = ringkas.defaultDompet;
      final keDompet = defaultLama != null && defaultLama.id != dompetId
          ? defaultLama.id
          : ringkas.baris.firstWhere((b) => b.id != dompetId).id;

      await db.transaksiDao.pindahSemuaKeDompet(
        dariDompetId: dompetId,
        keDompetId: keDompet,
      );

      // Kalau dompet yang dihapus adalah default, ensure masih ada default.
      final defaultSekarang = await db.dompetDao.defaultUser(userId!);
      if (defaultSekarang == null || defaultSekarang['id'] == dompetId) {
        await db.dompetDao.setDefault(userId: userId!, dompetId: keDompet);
      }
    }

    _snapHapus = _SnapHapus(
      nama: (row['nama'] as String?) ?? '',
      saldoAwal: (row['saldo_awal'] as num?)?.toDouble() ?? 0,
      wasDefault: (row['is_default'] as num?) == 1,
      transaksiIds: transaksiIds,
    );

    await db.dompetDao.delete(dompetId);
    await muat();
    return true;
  }

  /// Batalkan hapus terakhir (aksi undo di toast, DESIGN 5.15).
  Future<bool> undoHapus() async {
    final snap = _snapHapus;
    if (snap == null || userId == null) return false;

    final db = Get.find<DbHelper>();
    final idBaru = await db.dompetDao.insert({
      'user_id': userId,
      'nama': snap.nama,
      'saldo_awal': snap.saldoAwal,
      'is_default': 0,
    });
    await db.transaksiDao.kembalikanKeDompet(
      transaksiIds: snap.transaksiIds,
      dompetId: idBaru,
    );
    if (snap.wasDefault) {
      await db.dompetDao.setDefault(userId: userId!, dompetId: idBaru);
    }

    _snapHapus = null;
    await muat();
    return true;
  }

  BarisDompet? _cari(int dompetId) {
    for (final b in ringkas.baris) {
      if (b.id == dompetId) return b;
    }
    return null;
  }
}

class _SnapHapus {
  const _SnapHapus({
    required this.nama,
    required this.saldoAwal,
    required this.wasDefault,
    required this.transaksiIds,
  });

  final String nama;
  final double saldoAwal;
  final bool wasDefault;
  final List<int> transaksiIds;
}
