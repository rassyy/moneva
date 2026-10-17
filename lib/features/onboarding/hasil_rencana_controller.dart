import 'dart:async';

import 'package:get/get.dart';

import '../../ai/ai_service.dart';
import '../../core/routes/app_routes.dart';
import '../../core/state/page_state_controller.dart';
import '../../data/database/db_helper.dart';
import '../../data/rencana_anggaran.dart';
import '../home/ringkas_bulan.dart';
import 'kuis_fitur.dart';
import 'kuis_pertanyaan.dart';
import 'rencana_alokasi.dart';

/// L07 Hasil Rencana Keuangan (DESIGN.md bagian 6 L07):
/// baca jawaban kuis dari t_jawaban_kuis lalu hitung alokasi bulanan
/// (lihat rencana_alokasi.dart). Dua pilihan keluar L07 (T24-2):
/// "Pakai rekomendasi anggaran" pasang saran kuis ke t_anggaran bulan
/// berjalan lalu ke L08, atau "Atur sendiri nanti" langsung L08 tanpa
/// menulis t_anggaran.
///
/// T18: setelah alokasi dihitung, jawaban kuis yang sama dikirim ke
/// AiService.profilDariJawaban() (K-Means on-device). Yang disimpan ke
/// t_profil_keuangan cuma dua hal: skor_sensitivitas (0.65-0.85, jadi ambang
/// strip L12 ikut berubah) dan tone (nada tips). Label klaster TIDAK disimpan
/// dan tidak ditampilkan - itu kontrak L17 (DESIGN keputusan 1).
class HasilRencanaController extends PageStateController {
  JawabanKuis jawaban = JawabanKuis.kosong;
  String statusUser = 'mahasiswa';
  RencanaAlokasi? rencana;

  /// Hasil K-Means tersimpan (T18). null = model belum termuat, L12 pakai
  /// ambang bawaan 0.75.
  double? skorSensitivitas;
  String? tone;

  /// id user sesi aktif (diisi [ambilData]) - dipakai aksi pilihan L07.
  int? userId;

  /// Hook tes: ganti pemanggilan K-Means tanpa muat model TFLite
  /// (pola sama dengan TambahTransaksiController.kategorikanUji).
  ProfilCluster Function(List<double> fitur)? profilUji;

  AiService? _ai;

  /// Label chip profil di L07 (DESIGN L07 butir 3).
  ///
  /// Teks tetap, bukan label klaster K-Means - kontrak L17 melarang
  /// menampilkan label klaster ke user (DESIGN keputusan 1). Sensitivitas
  /// hasil K-Means mengalir lewat DB, bukan lewat teks chip ini.
  static const namaProfil = 'Seimbang';


  /// Ambang default (DESIGN L12) + tone netral - dipakai saat K-Means
  /// gagal supaya profil TETAP tersimpan (fix Tahap 3, lihat
  /// [_profilDenganKMeans]).
  static const double skorSensitivitasBawaan = 0.75;
  static const String toneBawaan = 'menengah';
  @override
  Future<bool> ambilData() async {
    if (!Get.isRegistered<DbHelper>()) {
      throw StateError('DbHelper belum terdaftar');
    }
    final db = Get.find<DbHelper>();
    final user = await db.userDao.sesiAktif();
    if (user == null) return false;
    userId = user['id']! as int;

    statusUser = (user['status'] as String?) ?? 'mahasiswa';
    final rows = await db.jawabanKuisDao.byUser(userId!);
    jawaban = JawabanKuis.dariBaris(rows);
    rencana = hitungRencana(jawaban, kategoriSeed: DbHelper.kategoriBawaanSeed);

    if (profilUji != null) {
      // Jalur hook tes: deterministik, muat selesai sebelum status siap.
      await _profilDenganKMeans(db, userId!);
    } else {
      // Model K-Means itu OPSIONAL buat L07 (hasilnya cuma skor
      // sensitivitas buat ambang L12, teks L07 pun tidak menampilkannya).
      // Jangan ditunggu: TFLite yang lambat/gagal bikin L07 gantung di
      // skeleton dan onboarding kejeduk (bug alur 1/2 T21). Kalau gagal,
      // L12 otomatis pakai ambang bawaan 0.75.
      unawaited(_profilDenganKMeans(db, userId!));
    }
    return true;
  }

  /// Hitung profil K-Means lalu simpan ke t_profil_keuangan (T18).
  ///
  /// Gagal (K-Means tak termuat / kegagalan tak terduga) BUKAN alasan
  /// melewatkan simpan (fix Tahap 3 - bug: AI gagal -> t_profil_keuangan
  /// 0 baris -> gerbang L12 tak tercapai, "Pakai rencana kuis" + pill
  /// saran tak bisa dipakai). Kalau K-Means gagal, profil tetap
  /// disimpan dengan ambang bawaan + tone default, supaya L12 bisa
  /// membedakan "profil ada tapi default" vs "profil belum ada".
  Future<void> _profilDenganKMeans(DbHelper db, int userId) async {
    double skor;
    String nada;
    try {
      final fitur = fiturKmeans(jawaban);
      final profil = profilUji != null
          ? profilUji!(fitur)
          : (await _muatAi()).profilDariJawaban(fitur);
      skor = profil.sensitivity;
      nada = profil.tone;
    } catch (_) {
      skor = skorSensitivitasBawaan;
      nada = toneBawaan;
    }

    skorSensitivitas = skor;
    tone = nada;

    try {
      // hasil_kmeans = tone saja. Label klaster tidak pernah masuk DB.
      await db.profilKeuanganDao.simpan(
        userId: userId,
        hasilKmeans: nada,
        skorSensitivitas: skor,
        batasAmanPerBulan: rencana?.sisaDialokasikan ?? 0,
        targetNabung: rencana?.targetNabung ?? 0,
      );
    } catch (_) {
      // Kegagalan DB tetap bukan fatal buat L07: L12 jatuh ke ambang
      // bawaan seperti perilaku lama.
    }
  }

  Future<AiService> _muatAi() async => _ai ??= await AiService.load();

  /// Dua pilihan keluar L07 (T24-2):
  /// - "Pakai rekomendasi anggaran": hitung saran dari jawaban kuis
  ///   lewat helper T1 (hitungSaranKuis + pasangRencana di
  ///   rencana_anggaran.dart, loop insert tidak diduplikasi), kasih
  ///   toast hasilnya, lalu ke L08.
  /// - "Atur sendiri nanti": langsung ke L08, t_anggaran tidak disentuh.
  Future<void> pakaiRekomendasiAnggaran() async {
    if (userId == null) {
      Get.offAllNamed<dynamic>(AppRoutes.shell);
      return;
    }
    final db = Get.find<DbHelper>();
    final kategoriOpsi = <Map<String, Object?>>[
      ...await db.kategoriDao.bawaan(),
      ...await db.kategoriDao.milikUser(userId!),
    ];
    final saran = await hitungSaranKuis(db, userId!, kategoriOpsi);
    final periode = PeriodeBulan.dari(DateTime.now());
    final terisi = await pasangRencana(db, userId!, periode.kunci, saran);
    Get.snackbar(
      'Rencana kuis',
      terisi > 0
          ? 'Anggaran dari rencana kuis sudah dipasang'
          : 'Belum ada alokasi dari kuis yang bisa dipasang',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(milliseconds: 2500),
    );
    Get.offAllNamed<dynamic>(AppRoutes.shell);
  }

  /// "Atur sendiri nanti" -> L08, onboarding ditutup (stack bersih).
  void aturSendiriNanti() => Get.offAllNamed<dynamic>(AppRoutes.shell);

  @override
  void onClose() {
    _ai?.close();
    super.onClose();
  }
}

class HasilRencanaBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(HasilRencanaController());
  }
}
