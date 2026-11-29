import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/state/page_state_controller.dart';
import '../../core/utils/formatter.dart';
import '../../core/utils/validasi.dart';
import '../../data/database/db_helper.dart';
import 'kuis_pertanyaan.dart';

/// L04 Kuis Onboarding (DESIGN.md bagian 6 L4):
/// 1 layar 1 soal, progres nomor/13, jawaban disimpan bertahap ke
/// t_jawaban_kuis (upsert per kode Q0..Q12) setiap kali pindah soal.
/// Q0 (nama) juga menulis t_user.nama biar sapaan L08 ikut nama asli.
class KuisController extends PageStateController {
  final nominalCtrl = TextEditingController();
  final fokusNominal = FocusNode();

  /// Field nama (Q0) - teks biasa, bukan angka.
  final teksCtrl = TextEditingController();
  final fokusTeks = FocusNode();

  /// State fokus reaktif untuk highlight kartu input saat aktif.
  final isNominalFokus = false.obs;
  final isTeksFokus = false.obs;

  /// Arah transisi AnimatedSwitcher: true = maju (slide dari kanan),
  /// false = mundur (slide dari kiri).
  bool arahMaju = true;

  final pilihan = RxnString();
  final multi = <String>[].obs;
  final menyimpan = false.obs;

  /// Penanda isi field nominal berubah - Obx di tombol Lanjut baca ini
  /// (teks TextEditingController bukan Rx).
  final nominalBaru = 0.obs;

  /// Penanda isi field nama (Q0) berubah - pola sama dengan [nominalBaru].
  final teksBaru = 0.obs;

  /// Error simpan / nilai nominal tak valid (state error inline).
  final errorIsi = RxnString();

  JawabanKuis jawaban = JawabanKuis.kosong;
  String statusUser = 'mahasiswa';
  int? userId;

  /// Kode soal yang sedang tampil (Rx - progres & isi layar ikut reaktif).
  final kode = RxnString();

  @override
  void onInit() {
    super.onInit();
    // Nominal diformat titik ribuan live saat ketik; blur tetap jaring
    // pengaman format (DESIGN L4 validasi).
    fokusNominal.addListener(_onFokusNominal);
    fokusTeks.addListener(_onFokusTeks);
  }

  void _onFokusNominal() {
    isNominalFokus.value = fokusNominal.hasFocus;
    _formatSaatBlur();
  }

  void _onFokusTeks() {
    isTeksFokus.value = fokusTeks.hasFocus;
  }

  void _formatSaatBlur() {
    if (fokusNominal.hasFocus) return;
    final teks = nominalCtrl.text.trim();
    if (teks.isNotEmpty) {
      final baru = formatRibuan(bacaNominal(teks));
      if (baru != teks) nominalCtrl.text = baru;
    }
    nominalBaru.refresh();
  }

  /// Field nominal: buang semua yang bukan angka lalu pasang titik ribuan
  /// (live - sama pola dengan field nominal L09). [_formatSaatBlur] tetap
  /// jalan sebagai jaring pengaman saat blur.
  void ubahNominal(String teks) {
    final angka = bacaNominal(teks);
    nominalCtrl.text = formatRibuan(angka);
    nominalCtrl.selection = TextSelection.collapsed(
      offset: nominalCtrl.text.length,
    );
    nominalBaru.refresh();
    errorIsi.value = null;
  }

  /// Quick-fill nominal dari chip preset: langsung isi + format titik ribuan.
  void pilihPresetNominal(int nilai) {
    ubahNominal(nilai.toString());
  }

  /// Field nama (Q0): beri tanda berubah + bersihkan error simpan.
  void ubahTeks(String _) {
    teksBaru.refresh();
    errorIsi.value = null;
  }

  String? get kodeAktif => kode.value;

  KuisPertanyaan? get aktif =>
      kode.value == null ? null : pertanyaanDari(kode.value!);

  List<KuisPertanyaan> get tampil => kuisTampil(jawaban);

  /// Nomor soal di daftar yang tampil (1-based) - Q0 = nomor 1.
  int get nomor {
    final i = tampil.indexWhere((p) => p.kode == kode.value);
    return i < 0 ? 1 : i + 1;
  }

  /// Bar progres: lebar = nomor / jumlah soal (DESIGN L4 butir 2).
  double get progres => (nomor / kuisSemua.length).clamp(0.0, 1.0);

  /// Lewati (opsional) cuma buat Q5 dan Q12.
  bool get bolehLewati => aktif?.bisaLewati ?? false;

  @override
  Future<bool> ambilData() async {
    final db = Get.find<DbHelper>();
    final user = await db.userDao.sesiAktif();
    if (user == null) return false;

    userId = user['id'] as int?;
    statusUser = (user['status'] as String?) ?? 'mahasiswa';

    final rows = await db.jawabanKuisDao.byUser(userId!);
    jawaban = JawabanKuis.dariBaris(rows);
    kode.value = _cariBelumTerjawab() ?? tampil.lastOrNull?.kode;
    if (kode.value != null) _isiInputDariSimpanan();
    return true;
  }

  @override
  Future<void> muat() async {
    errorIsi.value = null;
    await super.muat();
  }

  String? _cariBelumTerjawab() {
    for (final p in tampil) {
      if (!_sudahJawab(p)) return p.kode;
    }
    return null;
  }

  bool _sudahJawab(KuisPertanyaan p) => sudahDijawab(p, jawaban);

  void _isiInputDariSimpanan() {
    final p = aktif;
    if (p == null) return;
    errorIsi.value = null;
    switch (p.tipe) {
      case KuisTipe.nominal:
        final v = jawaban.nominalDari(p.kode);
        nominalCtrl.text = v == null ? '' : formatRibuan(v);
      case KuisTipe.pilihan:
        pilihan.value = jawaban.pilihanDari(p.kode);
      case KuisTipe.multi:
        multi
          ..clear()
          ..addAll(jawaban.multiDari(p.kode));
      case KuisTipe.teks:
        teksCtrl.text = jawaban.pilihanDari(p.kode) ?? '';
    }
  }

  double get nilaiNominal => bacaNominal(nominalCtrl.text).toDouble();

  /// Pesan di bawah field nominal (kosong kalau belum diketik apa pun).
  ///
  /// T19: batas atas 2 miliar juga berlaku di sini - t_jawaban_kuis
  /// .jawaban_nominal kolom REAL dan nilainya jadi dasar hitungan alokasi L07,
  /// jadi angka kelewat besar di tahap awal akan merusak seluruh rencana.
  /// Pesan "Minimal Rp 1" tetap dipakai untuk kasus <= 0 karena itu kalimat
  /// yang dikunci DESIGN L04.
  String? get errorNominal {
    nominalBaru.value; // dependensi Obx
    final teks = nominalCtrl.text.trim();
    if (teks.isEmpty || aktif == null) return null;

    final nilai = nilaiNominal;
    if (!aktif!.bolehNol && nilai <= 0) return 'Minimal Rp 1';

    return validasiNominal(
      nilai,
      wajib: false,
      bolehNol: aktif!.bolehNol,
    );
  }

  /// Pesan di bawah field nama (Q0) - kosong kalau belum diketik apa pun.
  /// Wajib isi diatur [bisaLanjut] (tombol Lanjut mati), pesan ini cuma
  /// untuk panjang karakter di luar batas 2..30.
  String? get errorTeks {
    teksBaru.value; // dependensi Obx
    final teks = teksCtrl.text.trim();
    if (teks.isEmpty || aktif?.tipe != KuisTipe.teks) return null;
    if (teks.length < 2) return 'Minimal 2 karakter';
    if (teks.length > 30) return 'Maksimal 30 karakter';
    return null;
  }

  bool get bisaLanjut {
    nominalBaru.value; // dependensi Obx
    final p = aktif;
    if (p == null || menyimpan.value) return false;
    switch (p.tipe) {
      case KuisTipe.nominal:
        if (nominalCtrl.text.trim().isEmpty) return false;
        if (errorNominal != null) return false;
        return true;
      case KuisTipe.pilihan:
        return pilihan.value != null;
      case KuisTipe.multi:
        return multi.isNotEmpty;
      case KuisTipe.teks:
        teksBaru.value; // dependensi Obx - tombol Lanjut Q0 wajib refresh
        if (teksCtrl.text.trim().isEmpty) return false;
        return errorTeks == null;
    }
  }

  void pilihPilihan(String? nilai) {
    pilihan.value = nilai;
    errorIsi.value = null;
  }

  void toggleMulti(String nilai) {
    if (nilai == 'Ga ada') {
      // "Ga ada" melepas semua pilihan lain.
      multi
        ..clear()
        ..add(nilai);
    } else {
      multi.remove('Ga ada');
      if (multi.contains(nilai)) {
        multi.remove(nilai);
      } else {
        multi.add(nilai);
      }
    }
    multi.refresh();
    errorIsi.value = null;
  }

  Future<void> lanjut() async {
    if (!bisaLanjut) return;
    final p = aktif!;
    if (p.tipe == KuisTipe.multi && multi.contains('Ga ada')) {
      multi
        ..clear()
        ..add('Ga ada');
    }
    final ok = await _simpanPertanyaan(
      p,
      nominal: p.tipe == KuisTipe.nominal ? nilaiNominal : null,
      pilihanTeks: switch (p.tipe) {
        KuisTipe.nominal => null,
        KuisTipe.pilihan => pilihan.value,
        KuisTipe.multi => multi.join(', '),
        KuisTipe.teks => teksCtrl.text.trim(),
      },
    );
    if (!ok) return;
    // Q0 (nama): jawaban juga langsung ditulis ke t_user.nama - sapaan L08
    // dan profil L13 langsung pakai nama asli, bukan nama default.
    if (p.tipe == KuisTipe.teks && !await _simpanNama(teksCtrl.text.trim())) {
      return;
    }
    await _majuDari(p.kode);
  }

  /// Link "Lewati (opsional)" - jawaban dikosongkan lalu lanjut.
  Future<void> lewati() async {
    final p = aktif;
    // Q0 (nama) wajib diisi - tak ada link Lewati; jaga-jaga kalau dipanggil
    // langsung dari luar layar.
    if (p == null || p.tipe == KuisTipe.teks || menyimpan.value) return;
    final ok = await _simpanPertanyaan(p, nominal: null, pilihanTeks: '');
    if (ok) await _majuDari(p.kode);
  }

  Future<bool> _simpanPertanyaan(
    KuisPertanyaan p, {
    double? nominal,
    String? pilihanTeks,
  }) async {
    menyimpan.value = true;
    errorIsi.value = null;
    try {
      final dao = Get.find<DbHelper>().jawabanKuisDao;
      if (nominal == null && pilihanTeks == null) {
        await dao.hapus(userId!, p.kode);
        jawaban = JawabanKuis(
          nominal: Map.of(jawaban.nominal)..remove(p.kode),
          pilihan: Map.of(jawaban.pilihan)..remove(p.kode),
        );
      } else {
        await dao.simpan(
          userId!,
          p.kode,
          nominal: nominal,
          pilihan: pilihanTeks,
        );
        final disimpanNominal = Map<String, double>.of(jawaban.nominal);
        if (nominal != null) disimpanNominal[p.kode] = nominal;
        final disimpanPilihan = Map<String, String>.of(jawaban.pilihan);
        if (pilihanTeks != null) disimpanPilihan[p.kode] = pilihanTeks;
        jawaban = JawabanKuis(
          nominal: disimpanNominal,
          pilihan: disimpanPilihan,
        );
      }
      return true;
    } catch (_) {
      errorIsi.value = 'Belum tersimpan, coba lagi';
      return false;
    } finally {
      menyimpan.value = false;
    }
  }

  /// Q0: tulis jawaban nama ke t_user.nama. Kalau gagal, pesan error simpan
  /// muncul dan soal tidak dimajukan (jawaban Q0 sudah tersimpan, bisa
  /// ditekan Lanjut lagi).
  Future<bool> _simpanNama(String nama) async {
    try {
      await Get.find<DbHelper>().userDao.update(userId!, {'nama': nama});
      return true;
    } catch (_) {
      errorIsi.value = 'Belum tersimpan, coba lagi';
      return false;
    }
  }

  Future<void> _majuDari(String kodeAsal) async {
    final list = tampil;
    var i = list.indexWhere((p) => p.kode == kodeAsal);
    if (i < 0) i = 0;
    if (i + 1 < list.length) {
      arahMaju = true;
      kode.value = list[i + 1].kode;
      _isiInputDariSimpanan();
      return;
    }
    // Soal terakhir selesai -> L05 pilih tema (mode onboarding).
    if (Get.key.currentState != null) {
      await Get.toNamed<dynamic>(
        AppRoutes.tema,
        arguments: {'onboarding': true},
      );
    }
  }

  /// Tombol ← / geser ke kanan: mundur 1 soal (jawaban tetap tersimpan).
  void mundur() {
    final list = tampil;
    final i = list.indexWhere((p) => p.kode == kode.value);
    if (i <= 0) {
      if (Get.key.currentState?.canPop() ?? false) {
        Get.back();
      } else {
        Get.offAllNamed(AppRoutes.pilihStatus);
      }
      return;
    }
    arahMaju = false;
    kode.value = list[i - 1].kode;
    _isiInputDariSimpanan();
  }

  @override
  void onClose() {
    fokusNominal.removeListener(_onFokusNominal);
    fokusTeks.removeListener(_onFokusTeks);
    nominalCtrl.dispose();
    fokusNominal.dispose();
    teksCtrl.dispose();
    fokusTeks.dispose();
    super.onClose();
  }
}

extension _LastOrNull<T> on List<T> {
  T? get lastOrNull => isEmpty ? null : last;
}

class KuisBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(KuisController());
  }
}
