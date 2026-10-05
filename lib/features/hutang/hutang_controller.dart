import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/state/page_state_controller.dart';
import '../../data/database/db_helper.dart';
import '../home/home_controller.dart';
import 'hutang_model.dart';
import 'hutang_sheet.dart';

/// L16 Hutang Piutang (DESIGN.md bagian 6 L16) - urutan butir 1..5:
/// 1. top bar "<- Hutang Piutang" + ikon + di kanan (tambah)
/// 2. segmented control 2: **Harus Terima** | Harus Bayar (default Terima)
/// 3. kartu ringkasan: "Total Rp 130.000" (20/700) + "{n} belum lunas" 12
/// 4. daftar baris 76: nama 14/600 - catatan 12 - nominal 14/700 kanan atas -
///    chip jatuh tempo kanan bawah (normal / <=3 hari `warning` / lewat
///    `danger`) - aksi "Tandai lunas" 12 `success` -> dialog -> item hilang
///    dari daftar berjalan + toast + chip muncul di kartu riwayat
/// 5. sheet tambah/ubah: segmen Jenis (Piutang/Hutang) - Nama orang -
///    Nominal - Tanggal - Tanggal jatuh tempo - Catatan - Primary "Simpan"
///
/// Lazy (kartu task T15): kartu hutang di L08 (dari T08) tetap sinkron -
/// setiap mutasi memanggil [_sinkronBeranda] yang refresh HomeController kalau
/// dia terdaftar, jadi angka "Harus terima / Harus bayar" di L08 dan L16
/// tidak pernah beda.
///
/// Catatan desain: DESIGN L16 butir 5 bilang tanggal jatuh tempo OPSIONAL
/// ("Kosongkan kalau ga ada batas"), tapi kartu task T15 bilang "jatuh tempo
/// wajib". Kartu task menang (lebih baru + eksplisit), jadi chip "Tanpa batas
/// waktu" masih ada di [BarisHutang.chipJatuhTempo] untuk data lawas / baris
/// yang dibuat sebelum aturan ini, tapi form tidak lagi menerima kosong.
class HutangController extends PageStateController {
  /// Tab aktif: 'piutang' (Harus Terima, default) | 'hutang' (Harus Bayar).
  String arahAktif = arahPiutang;

  /// Baris tab aktif, sudah diurut (lihat [urutBaris]).
  List<BarisHutang> daftar = const [];

  /// Baris status 'lunas' di tab aktif - buat chip riwayat di kartu ringkasan.
  List<BarisHutang> riwayatLunas = const [];

  /// Ringkasan tab aktif (L16 butir 3).
  RingkasHutang ringkas = RingkasHutang.nol;

  /// Baris yang lagi diedit di sheet (null = tambah baru).
  BarisHutang? baris;

  /// Error inline terakhir dari sheet.
  String? pesanValidasi;

  int? userId;

  bool get modeEdit => baris != null;

  /// Tab "Harus Terima" = piutang, "Harus Bayar" = hutang.
  bool get tabTerima => arahAktif == arahPiutang;

  String get labelTabAktif => tabTerima ? 'Harus Terima' : 'Harus Bayar';

  @override
  Future<bool> ambilData() async {
    if (!Get.isRegistered<DbHelper>()) {
      throw StateError('DbHelper belum terdaftar');
    }
    final db = Get.find<DbHelper>();
    final user = await db.userDao.sesiAktif();
    if (user == null) return false;
    userId = user['id']! as int;

    final semua = await db.hutangPiutangDao.byUser(userId!);
    final milikTab =
        semua.where((r) => r['arah'] == arahAktif).toList();
    final berjalan =
        milikTab.where((r) => r['status'] == statusBerjalan).toList();
    final lunas = milikTab.where((r) => r['status'] == statusLunas).toList();

    daftar = urutBaris(berjalan.map(_keBaris).toList());
    riwayatLunas = urutBaris(lunas.map(_keBaris).toList());
    ringkas = hitungHutang(berjalan: berjalan, lunas: lunas);

    return milikTab.isNotEmpty;
  }

  BarisHutang _keBaris(Map<String, Object?> r) => BarisHutang(
        id: r['id']! as int,
        arah: (r['arah'] as String?) ?? arahPiutang,
        namaPihak: (r['nama_pihak'] as String?) ?? '',
        nominal: ((r['nominal'] as num?) ?? 0).toDouble(),
        dibayar: ((r['dibayar'] as num?) ?? 0).toDouble(),
        tanggalJatuhTempo: r['tanggal_jatuh_tempo'] as String?,
        status: (r['status'] as String?) ?? statusBerjalan,
      );

  /// Pindah tab segmented (L16 butir 2).
  Future<void> pilihArah(String arah) async {
    if (arah == arahAktif) return;
    arahAktif = arah;
    await muat();
  }

  /// Buka sheet tambah ([barisDipilih] null) atau edit satu baris.
  Future<void> bukaSheet({BarisHutang? barisDipilih}) async {
    baris = barisDipilih;
    pesanValidasi = null;
    await Get.bottomSheet<void>(
      HutangSheet(controller: this),
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    );
    baris = null;
    pesanValidasi = null;
  }

  /// Simpan baris baru ([id] null) atau ubarinya.
  /// Validasi: nama pihak wajib, nominal > 0, jatuh tempo wajib (kartu T15).
  Future<bool> simpan({
    int? id,
    required String arah,
    required String nama,
    required double nominal,
    required DateTime? jatuhTempo,
    String? catatan,
  }) async {
    if (userId == null) return false;

    final error = validasiHutang(nama: nama, nominal: nominal, jatuhTempo: jatuhTempo);
    if (error != null) {
      pesanValidasi = error;
      return false;
    }

    final db = Get.find<DbHelper>();
    final kolom = {
      'arah': arah,
      'nama_pihak': nama.trim(),
      'nominal': nominal,
      'tanggal_jatuh_tempo': _tanggalSaja(jatuhTempo!),
    };

    if (id == null) {
      await db.hutangPiutangDao.insert({
        'user_id': userId,
        ...kolom,
        'dibayar': 0,
        'status': statusBerjalan,
      });
    } else {
      await db.hutangPiutangDao.update(id, kolom);
    }

    // Edit boleh ganti arah, jadi pindah tab ke arah baris itu biar user
    // langsung lihat hasilnya.
    if (arah != arahAktif) arahAktif = arah;

    pesanValidasi = null;
    await muat();
    await _sinkronBeranda();
    return true;
  }

  /// Tandai lunas (DESIGN L16 butir 4): dialog dulu (dipanggil sheet/row),
  /// lalu status jadi 'lunas' dan item pindah ke riwayat lunas.
  Future<bool> tandaiLunas(int id) async {
    if (userId == null) return false;
    final db = Get.find<DbHelper>();
    final ok = await db.hutangPiutangDao.tandaiLunas(id);
    if (!ok) return false;

    await muat();
    await _sinkronBeranda();
    return true;
  }

  /// Batal tandai lunas (buka lagi) - dipanggil dari chip riwayat lunas.
  Future<bool> bukaLagi(int id) async {
    if (userId == null) return false;
    await Get.find<DbHelper>().hutangPiutangDao.bukaLagi(id);
    await muat();
    await _sinkronBeranda();
    return true;
  }

  /// Hapus baris (dialog konfirmasi dari UI, hapus sebenarnya di sini).
  Future<bool> hapus(int id) async {
    if (userId == null) return false;
    await Get.find<DbHelper>().hutangPiutangDao.delete(id);
    await muat();
    await _sinkronBeranda();
    return true;
  }

  /// Kartu hutang L08 (T08) ikut ter-refresh. Kalau user membuka L16 dari
  /// kartu itu, HomeController sudah ada; kalau tidak, dilewati diam-diam.
  Future<void> _sinkronBeranda() async {
    if (Get.isRegistered<HomeController>()) {
      await Get.find<HomeController>().muat();
    }
  }

  /// Kolom tanggal disimpan sebagai 'YYYY-MM-DD' (tanpa jam) - kolom ini cuma
  /// tanggal, bukan waktu transaksi.
  static String _tanggalSaja(DateTime t) =>
      '${t.year}-${t.month.toString().padLeft(2, '0')}-'
      '${t.day.toString().padLeft(2, '0')}';
}
