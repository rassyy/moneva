import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../ai/ai_service.dart';
import '../../core/date/sekarang.dart';
import '../../core/routes/app_routes.dart';
import '../../core/state/page_state_controller.dart';
import '../../core/utils/formatter.dart';
import '../../core/utils/validasi.dart';
import '../../data/database/db_helper.dart';
import '../anggaran/anggaran_controller.dart';
import '../home/home_controller.dart';
import '../kategori/kategori_model.dart';
import '../riwayat/riwayat_controller.dart';
import 'detail_transaksi_controller.dart';

/// Batas panjang deskripsi transaksi (T19). Pendek biar kartu L08 "Terakhir"
/// tidak terpotong - DESIGN L08 butir 7 menampilkan deskripsi 9px satu baris.
const int kMaksDeskripsi = 60;

/// t_kategori.kata_kunci dipisah koma -> kategori_id -> daftar kata lowercase
/// (kontrak customKeywordMap AiService - PRD bagian 8).
///
/// Pemecahan koma + lowercase + rapikan spasi dipakai helper L18
/// ([pecahKataKunci]) supaya tempat simpan dan tempat baca konsisten.
Map<String, List<String>> petaKataKunci(List<Map<String, Object?>> kategori) {
  final peta = <String, List<String>>{};
  for (final k in kategori) {
    final kata = pecahKataKunci((k['kata_kunci'] as String?) ?? '');
    if (kata.isNotEmpty) peta['${k['id']}'] = kata;
  }
  return peta;
}

/// L09 Tambah Transaksi (DESIGN.md bagian 6 L09) + sambung AiService
/// (PRD bagian 8). Mode edit (T10): baris t_transaksi dilewatkan lewat
/// Get.arguments, lalu disimpan sebagai update - bukan insert baru.
class TambahTransaksiController extends PageStateController {
  final nominal = TextEditingController();
  final deskripsi = TextEditingController();

  final jenis = 'keluar'.obs; // 'keluar' | 'masuk'
  final tanggal = sekarang().obs;
  final kategoriId = RxnInt();
  final dompetId = RxnInt();

  final daftarKategori = <Map<String, Object?>>[].obs;
  final daftarDompet = <Map<String, Object?>>[].obs;

  /// Error inline (5.2) - ruang selalu dialokasikan, ga ngedorong layout.
  final errorNominal = RxnString();
  final errorDeskripsi = RxnString();
  final errorKategori = RxnString();
  final errorTanggal = RxnString();
  final errorSimpan = RxnString();

  /// Chip prediksi kategori AI (L09 butir 5).
  final aiMemuat = false.obs;
  final labelAi = RxnString();

  final menyimpan = false.obs;

  /// Isi t_transaksi.sumber_prediksi + confidence - wajib ikut tersimpan
  /// buat L17 (PRD bagian 8).
  int? editId;
  String sumberPrediksi = 'manual';
  double? confidence;

  /// Hook tes: ganti pemanggilan AiService.kategorikan tanpa muat model.
  HasilKategorisasi Function(String, Map<String, List<String>>)?
  kategorikanUji;

  Timer? _debounce;
  AiService? _ai;
  Map<String, List<String>> _petaKataKunci = const {};

  @override
  void onInit() {
    _bacaArgumen();
    super.onInit(); // langsung muat() - kategori + dompet dari DB lokal
  }

  /// Mode edit: isi form dari baris t_transaksi yang dikirim L11.
  void _bacaArgumen() {
    final arg = Get.arguments;
    if (arg is! Map<String, Object?>) return;

    editId = (arg['id'] as num?)?.toInt();
    nominal.text = formatRibuan(((arg['nominal'] as num?) ?? 0).toInt());
    deskripsi.text = (arg['deskripsi'] as String?) ?? '';
    jenis.value = (arg['jenis'] as String?) ?? 'keluar';
    kategoriId.value = (arg['kategori_id'] as num?)?.toInt();
    dompetId.value = (arg['dompet_id'] as num?)?.toInt();
    sumberPrediksi = (arg['sumber_prediksi'] as String?) ?? 'manual';
    confidence = (arg['confidence'] as num?)?.toDouble();
    final t = DateTime.tryParse((arg['tanggal'] as String?) ?? '');
    if (t != null) tanggal.value = t;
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

    final kategori = <Map<String, Object?>>[
      ...await db.kategoriDao.bawaan(),
      ...await db.kategoriDao.milikUser(userId),
    ];
    var dompet = await db.dompetDao.byUser(userId);
    final adaIsi = kategori.isNotEmpty || dompet.isNotEmpty;

    // DESIGN L14: selalu ada "Dompet Utama". Di instal baru barisnya belum
    // ada sampai L14 dibuka, padahal L09 langsung dipakai buat catat
    // transaksi pertama - pemilih DOMPET jadi kosong (T21 alur 1). Tidak
    // ditanam kalau layar memang kosong total, biar state kosong L09
    // ("Kategori & dompet belum ada") tetap berarti belum ada apa-apa.
    if (adaIsi && dompet.isEmpty) {
      await db.dompetDao.pastikanDefault(userId);
      dompet = await db.dompetDao.byUser(userId);
    }

    daftarKategori.assignAll(kategori);
    daftarDompet.assignAll(dompet);
    _petaKataKunci = petaKataKunci(kategori);

    // Dompet default: t_dompet.is_default = 1, kalau ga ada pakai yang pertama.
    if (dompetId.value == null && dompet.isNotEmpty) {
      Map<String, Object?> aktif = dompet.first;
      for (final d in dompet) {
        if ((d['is_default'] as num?) == 1) {
          aktif = d;
          break;
        }
      }
      dompetId.value = (aktif['id'] as num?)?.toInt();
    }

    if (editId != null && sumberPrediksi != 'manual' && kategoriId.value != null) {
      labelAi.value = _teksLabel(
        namaKategori(kategoriId.value),
        confidence ?? 0,
      );
    }
    return adaIsi;
  }

  String namaKategori(int? id) {
    for (final k in daftarKategori) {
      if ((k['id'] as num?)?.toInt() == id) return k['nama']! as String;
    }
    return '';
  }

  String _teksLabel(String nama, double conf) =>
      'AI: $nama (${(conf * 100).round()}%)';

  void ubahJenis(String nilai) {
    if (jenis.value == nilai) return;
    jenis.value = nilai;
  }

  /// Field nominal: buang semua yang bukan angka lalu pasang titik ribuan
  /// (live - DESIGN L09 butir 3).
  void ubahNominal(String teks) {
    final angka = bacaNominal(teks);
    nominal.text = formatRibuan(angka);
    nominal.selection = TextSelection.collapsed(offset: nominal.text.length);
    if (angka > 0) errorNominal.value = null;
  }

  /// Deskripsi -> debounce 500ms -> AiService.kategorikan (PRD bagian 8).
  void ubahDeskripsi(String teks) {
    if (teks.trim().isNotEmpty) errorDeskripsi.value = null;
    _debounce?.cancel();
    final bersih = teks.trim();
    if (bersih.length < 2) {
      aiMemuat.value = false;
      labelAi.value = null;
      return;
    }
    aiMemuat.value = true;
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _prediksi(bersih);
    });
  }

  Future<void> _prediksi(String teks) async {
    try {
      final hasil = kategorikanUji != null
          ? kategorikanUji!(teks, _petaKataKunci)
          : (await _muatAi()).kategorikan(teks, _petaKataKunci);
      if (deskripsi.text.trim() != teks) return; // udah diketik lagi
      _terapkanHasil(hasil);
    } catch (e) {
      // Model AI ga termuat (mis. di test host) -> biarkan pilih manual.
      // Dicatat, bukan ditelan diam-diam (bug Tahap 3: error TFLite hilang).
      debugPrint('Moneva: prediksi AI gagal untuk "$teks" ($e); pilih manual.');
      if (deskripsi.text.trim() == teks) {
        aiMemuat.value = false;
        labelAi.value = null;
      }
    }
  }

  Future<AiService> _muatAi() async => _ai ??= await AiService.load();

  void _terapkanHasil(HasilKategorisasi hasil) {
    aiMemuat.value = false;
    labelAi.value = null;

    // sumber 'manual' -> user pilih sendiri, tanpa label (PRD bagian 8).
    if (!hasil.otomatis) return;

    int? id = int.tryParse(hasil.kategoriId ?? '');
    if (id == null && hasil.kategoriLabel != null) {
      for (final k in daftarKategori) {
        if (k['nama'] == hasil.kategoriLabel) {
          id = (k['id'] as num?)?.toInt();
          break;
        }
      }
    }
    if (id == null) return;

    kategoriId.value = id;
    errorKategori.value = null;
    sumberPrediksi = hasil.sumber;
    confidence = hasil.confidence;
    labelAi.value = _teksLabel(namaKategori(id), hasil.confidence);
  }

  /// Info kecil di bawah label "AI: {kategori}" -> L17 Cara Kerja AI (T17).
  void keCaraKerjaAi() => Get.toNamed<dynamic>(AppRoutes.caraKerjaAi);

  /// Pilihan chip manual: buang prediksi AI, sumber balik ke 'manual'.
  void pilihKategori(int id) {
    kategoriId.value = id;
    errorKategori.value = null;
    labelAi.value = null;
    sumberPrediksi = 'manual';
    confidence = null;
  }

  /// Validasi form (T19 - semua aturan dari core/utils/validasi.dart).
  /// Tiap pesan tampil INLINE di bawah field, bukan snackbar (DESIGN 5.2).
  bool validasi() {
    errorNominal.value = null;
    errorDeskripsi.value = null;
    errorKategori.value = null;
    errorTanggal.value = null;
    errorSimpan.value = null;

    var lolos = true;

    final eNominal = validasiNominal(bacaNominal(nominal.text).toDouble());
    if (eNominal != null) {
      errorNominal.value = eNominal;
      lolos = false;
    }

    final eDeskripsi = validasiNama(
      deskripsi.text,
      maks: kMaksDeskripsi,
      noun: 'Deskripsi',
    );
    if (eDeskripsi != null) {
      errorDeskripsi.value = eDeskripsi;
      lolos = false;
    }

    if (kategoriId.value == null) {
      errorKategori.value = 'Kategori wajib dipilih';
      lolos = false;
    }

    // Transaksi adalah kejadian yang sudah terjadi - tanggal besok tidak masuk
    // akal (T19).
    final eTanggal = validasiTanggal(
      tanggal.value,
      wajib: true,
      sekarang: sekarang(),
    );
    if (eTanggal != null) {
      errorTanggal.value = eTanggal;
      lolos = false;
    }

    return lolos;
  }

  Future<void> simpan() async {
    if (menyimpan.value) return;
    if (!validasi()) return;

    menyimpan.value = true;
    try {
      final db = Get.find<DbHelper>();
      final user = await db.userDao.sesiAktif();
      if (user == null) throw StateError('Sesi user habis');

      final baris = <String, Object?>{
        'user_id': user['id'],
        'kategori_id': kategoriId.value,
        'dompet_id': dompetId.value,
        'jenis': jenis.value,
        'nominal': bacaNominal(nominal.text).toDouble(),
        'deskripsi': deskripsi.text.trim(),
        'tanggal': isoTanpaZona(tanggal.value),
        'sumber_prediksi': sumberPrediksi,
        'confidence': confidence,
      };

      if (editId == null) {
        await db.transaksiDao.insert(baris);
      } else {
        await db.transaksiDao.update(editId!, baris);
      }

      final modeEdit = editId != null;
      Get.back();
      Get.snackbar(
        'Tersimpan',
        modeEdit ? 'Perubahan transaksi udah disimpan.' : 'Transaksi udah dicatat.',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(milliseconds: 2500),
      );
      _segarkanLayar();
    } catch (_) {
      errorSimpan.value = 'Belum bisa menyimpan, coba lagi';
    } finally {
      menyimpan.value = false;
    }
  }

  /// Balik ke layar asal (L08/L10/L11) + refresh lewat Obx/GetX.
  /// Anggaran dijalankan lebih dulu (await) supaya t_peringatan terbarui
  /// sebelum HomeController membaca strip peringatan, badge lonceng, dan
  /// status profil dinamis di Beranda.
  Future<void> _segarkanLayar() async {
    if (Get.isRegistered<RiwayatController>()) {
      Get.find<RiwayatController>().muat();
    }
    if (Get.isRegistered<DetailController>()) {
      Get.find<DetailController>().muat();
    }
    if (Get.isRegistered<AnggaranController>()) {
      await Get.find<AnggaranController>().muat();
    }
    if (Get.isRegistered<HomeController>()) {
      await Get.find<HomeController>().muat();
    }
  }

  @override
  void onClose() {
    _debounce?.cancel();
    nominal.dispose();
    deskripsi.dispose();
    super.onClose();
  }
}

class TambahTransaksiBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(TambahTransaksiController());
  }
}
