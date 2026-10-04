import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/state/page_state_controller.dart';
import '../../core/utils/formatter.dart';
import '../../data/database/db_helper.dart';
import 'kuis_pertanyaan.dart';

/// L04 Kuis Onboarding (DESIGN.md bagian 6 L4):
/// 1 layar 1 soal, progres nomor/12, jawaban disimpan bertahap ke
/// t_jawaban_kuis (upsert per kode Q1..Q12) setiap kali pindah soal.
class KuisController extends PageStateController {
  final nominalCtrl = TextEditingController();
  final fokusNominal = FocusNode();
  final pilihan = RxnString();
  final multi = <String>[].obs;
  final menyimpan = false.obs;

  /// Penanda isi field nominal berubah - Obx di tombol Lanjut baca ini
  /// (teks TextEditingController bukan Rx).
  final nominalBaru = 0.obs;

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
    // Nominal diformat titik ribuan saat blur (DESIGN L4 validasi).
    fokusNominal.addListener(_formatSaatBlur);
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

  void ubahNominal(String _) {
    nominalBaru.refresh();
    errorIsi.value = null;
  }

  String? get kodeAktif => kode.value;

  KuisPertanyaan? get aktif =>
      kode.value == null ? null : pertanyaanDari(kode.value!);

  List<KuisPertanyaan> get tampil => kuisTampil(jawaban);

  int get nomor => aktif?.nomor ?? 12;

  /// Bar progres: lebar = nomor / 12 (DESIGN L4 butir 2).
  double get progres => (nomor / 12).clamp(0.0, 1.0);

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
    jawaban = _dariBaris(rows);
    kode.value = _cariBelumTerjawab() ?? tampil.lastOrNull?.kode;
    if (kode.value != null) _isiInputDariSimpanan();
    return true;
  }

  @override
  Future<void> muat() async {
    errorIsi.value = null;
    await super.muat();
  }

  JawabanKuis _dariBaris(List<Map<String, Object?>> rows) {
    final nominal = <String, double>{};
    final pilihanMap = <String, String>{};
    for (final r in rows) {
      final kode = r['kode_pertanyaan'] as String?;
      if (kode == null) continue;
      final n = r['jawaban_nominal'] as num?;
      if (n != null) nominal[kode] = n.toDouble();
      final p = r['jawaban_pilihan'] as String?;
      if (p != null) pilihanMap[kode] = p;
    }
    return JawabanKuis(nominal: nominal, pilihan: pilihanMap);
  }

  String? _cariBelumTerjawab() {
    for (final p in tampil) {
      if (!_sudahJawab(p)) return p.kode;
    }
    return null;
  }

  bool _sudahJawab(KuisPertanyaan p) => p.tipe == KuisTipe.nominal
      ? jawaban.nominal.containsKey(p.kode)
      : jawaban.pilihan.containsKey(p.kode);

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
    }
  }

  double get nilaiNominal => bacaNominal(nominalCtrl.text).toDouble();

  /// Pesan di bawah field nominal (kosong kalau belum diketik apa pun).
  String? get errorNominal {
    nominalBaru.value; // dependensi Obx
    final teks = nominalCtrl.text.trim();
    if (teks.isEmpty || aktif == null) return null;
    if (nilaiNominal <= 0 && !aktif!.bolehNol) return 'Minimal Rp 1';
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
      },
    );
    if (ok) await _majuDari(p.kode);
  }

  /// Link "Lewati (opsional)" - jawaban dikosongkan lalu lanjut.
  Future<void> lewati() async {
    final p = aktif;
    if (p == null || menyimpan.value) return;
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

  Future<void> _majuDari(String kodeAsal) async {
    final list = tampil;
    var i = list.indexWhere((p) => p.kode == kodeAsal);
    if (i < 0) i = 0;
    if (i + 1 < list.length) {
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
    kode.value = list[i - 1].kode;
    _isiInputDariSimpanan();
  }

  @override
  void onClose() {
    nominalCtrl.dispose();
    fokusNominal.dispose();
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
