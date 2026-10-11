import 'package:get/get.dart';

import '../../core/state/badge_bell_controller.dart';
import '../../core/state/page_state_controller.dart';
import '../../data/database/db_helper.dart';
import '../anggaran/anggaran_controller.dart';
import '../home/ringkas_bulan.dart';
import '../shell/shell_controller.dart';
import 'peringatan_model.dart';

/// L15 Daftar Peringatan (DESIGN.md bagian 6 L15) - urutan butir 1..4:
/// 1. top bar "<- Peringatan" + Text "Tandai semua dibaca" `primary` 12 kanan
/// 2. daftar item (tinggi 76): ikon level 32 (latar `warning` 15% untuk
///    75-89%, `danger` 15% untuk >=90%) - judul "{Kategori} {persen}% terpakai"
///    14/600 - subteks "sisa Rp 36.000" 12 - waktu "2 jam lalu" 12 - titik
///    `info` 8 kalau belum dibaca. Tap item -> L12 (map ke kategori itu).
/// 3. tanpa bottom nav
/// 4. tombol per item opsional: "Abaikan" `text` 12
///
/// Urutan list: paling mendesak dulu (lewat > bahaya > waspada), lalu
/// terbaru - diurutkan di SQL ([PeringatanDao.urutDesakan]) dan dijaga lagi
/// di [urutkanPeringatan].
///
/// Tandai sudah dibaca: item yang dibuka (tap) langsung ditandai dibaca;
/// tombol "Tandai semua dibaca" untuk sisanya. Badge lonceng di header L08 +
/// L13 ikut jumlah belum dibaca (DESIGN 5.11) lewat
/// [BadgeBellController] - satu sumber supaya ketiganya sinkron.
class PeringatanController extends PageStateController {
  /// Baris siap render, sudah urut (lihat [urutkanPeringatan]).
  List<BarisPeringatan> daftar = const [];

  /// Jumlah item belum dibaca di daftar, ditulis ulang setiap [muat].
  /// Dipakai Obx di header (tombol "Tandai semua dibaca") - [daftar] sendiri
  /// bukan observable, jadi Obx tidak bisa Brown's Watching-nya langsung.
  final belumDibaca = 0.obs;

  @override
  void onClose() {
    badge.reset();
    super.onClose();
  }

  int? userId;

  BadgeBellController get badge => Get.find<BadgeBellController>();

  @override
  Future<bool> ambilData() async {
    if (!Get.isRegistered<DbHelper>()) {
      throw StateError('DbHelper belum terdaftar');
    }
    final db = Get.find<DbHelper>();
    final user = await db.userDao.sesiAktif();
    if (user == null) return false;
    userId = user['id']! as int;

    // Badge ikut ter-refresh setiap L15 dibuka (L08/L13 baca sumber yang sama).
    await badge.muatBadge();

    final rows = await db.peringatanDao.urutDesakan(userId!);

    // Nama kategori + sisa batas, biar tiap baris bisa render sendiri.
    final kategori = <Map<String, Object?>>[
      ...await db.kategoriDao.bawaan(),
      ...await db.kategoriDao.milikUser(userId!),
    ];
    final periode = PeriodeBulan.dari(DateTime.now());
    final anggaran = await db.anggaranDao.periode(userId!, periode.kunci);
    final transaksi = await db.transaksiDao.rentangTanggal(
      userId!,
      periode.mulai,
      periode.sampai,
    );
    final ringkas = RingkasBulan.hitung(transaksi: transaksi, kategori: kategori);

    daftar = urutkanPeringatan([
      for (final r in rows) _keBaris(r, kategori, anggaran, ringkas),
    ]);
    belumDibaca.value = daftar.where((b) => !b.sudahDibaca).length;

    return daftar.isNotEmpty;
  }

  /// Satu baris t_peringatan -> [BarisPeringatan] dengan nama kategori +
  /// sisa batas (kalau t_anggaran-nya masih ada di periode berjalan).
  BarisPeringatan _keBaris(
    Map<String, Object?> r,
    List<Map<String, Object?>> kategori,
    List<Map<String, Object?>> anggaran,
    RingkasBulan ringkas,
  ) {
    final kategoriId = (r['kategori_id'] as num?)?.toInt();

    var namaKategori = 'Anggaran';
    for (final k in kategori) {
      if ((k['id'] as num?)?.toInt() == kategoriId) {
        namaKategori = (k['nama'] as String?) ?? namaKategori;
        break;
      }
    }

    double? sisa;
    for (final a in anggaran) {
      if ((a['kategori_id'] as num?)?.toInt() != kategoriId) continue;
      final batas = ((a['batas_nominal'] as num?) ?? 0).toDouble();
      var keluar = 0.0;
      for (final b in ringkas.perKategori) {
        if (b.kategoriId == kategoriId) keluar = b.nilai;
      }
      sisa = batas - keluar;
      break;
    }

    return BarisPeringatan(
      id: r['id']! as int,
      anggaranId: (r['anggaran_id'] as num?)?.toInt(),
      kategoriId: kategoriId,
      level: (r['level'] as String?) ?? levelWaspada,
      persen: ((r['persen_pemakaian'] as num?) ?? 0).toInt(),
      sudahDibaca: (r['sudah_dibaca'] as num?) == 1,
      dibuatPada: (r['dibuat_pada'] as String?) ?? '',
      namaKategori: namaKategori,
      sisaAnggaran: sisa,
    );
  }

  /// Tap item -> tandai dibaca + buka L12 pada kategori itu (DESIGN L15
  /// butir 2: "Tap item -> L12 (map ke kategori itu)").
  ///
  /// L15 adalah stack route di atas shell (dibuka Get.toNamed dari L08/L13/
  /// notifikasi), jadi pindah tab saja tidak menutupnya: sesudah pindah(2)
  /// L15 di-pop kalau ada route sebelumnya (guard
  /// `Get.key.currentState?.canPop()`, pola kuis_controller). Kalau L15
  /// route pertama (tanpa shell di bawahnya), tetap di L15 - tidak ada yang
  /// bisa di-pop. Kategorinya ditandai lewat
  /// [AnggaranController.fokusKategoriId] biar barisnya tersorot di L12.
  Future<void> bukaItem(BarisPeringatan baris) async {
    await tandaiDibaca(baris);

    if (Get.isRegistered<ShellController>()) {
      Get.find<ShellController>().pindah(2);
    }

    if (Get.isRegistered<AnggaranController>()) {
      Get.find<AnggaranController>().fokusKategoriId.value = baris.kategoriId;
    }

    if (Get.key.currentState?.canPop() ?? false) {
      Get.back();
    }
  }

  /// Tandai satu item sudah dibaca (DESIGN L15: ditandai saat dibuka).
  Future<void> tandaiDibaca(BarisPeringatan baris) async {
    if (userId == null || baris.sudahDibaca) return;
    await Get.find<DbHelper>().peringatanDao.tandaiDibaca(baris.id);
    await muat();
    await _tulisBadge();
  }

  /// Tombol header "Tandai semua dibaca" (DESIGN L15 butir 1).
  /// Return jumlah item yang ikut ditandai (0 kalau tidak ada).
  Future<int> tandaiSemuaDibaca() async {
    if (userId == null) return 0;
    final jumlah = belumDibaca.value;
    if (jumlah == 0) return 0;

    await Get.find<DbHelper>().peringatanDao.tandaiSemuaDibaca(userId!);
    await muat();
    await _tulisBadge();
    return jumlah;
  }

  /// "Abaikan" per item (DESIGN L15 butir 4) - sama dengan tandai dibaca:
  /// item ini dianggap sudah dilihat, jadi tidak lagi dihitung belum dibaca.
  Future<void> abaikan(BarisPeringatan baris) => tandaiDibaca(baris);

  /// Ada item yang belum dibaca? Tombol "Tandai semua dibaca" disembunyikan kalau
  /// tidak ada - DESIGN mewajibkan tombolnya ada, tapi tombol mati kalau
  /// tidak ada yang bisa ditandai lebih jujur daripada tombol yang ga ngefek.
  bool adaBelumDibaca() => belumDibaca.value > 0;

  /// Badge ditulis ulang setelah muat daftar (sumber tunggal L08/L13).
  Future<void> _tulisBadge() => badge.muatBadge();
}
