// T18 - Notifikasi lokal anggaran (PRD bagian 8 + bagian 5 t_peringatan).
//
// Satu-satunya tempat yang bicara dengan plugin flutter_local_notifications.
// Controller fitur (L12 Anggaran) cuma bilang "kategori ini naik ke level X"
// lewat [kirim], tanpa tahu plugin, channel, izin, atau Android.
//
// Urutan di main.dart: init plugin -> buat channel -> minta izin Android 13+.
// Izin OS cuma diminta kalau t_user.izin_notifikasi != 0, jadi user yang
// matikan switch di L13 tidak pernah dikejut dialog sistem.
//
// Anti-spam (satu notifikasi per kategori per bulan per level) TIDAP di
// service ini, tapi di-feature: t_peringatan sudah satu baris per kategori per
// bulan dan level-nya cuma naik (lihat PeringatanDao.naikLevel), jadi
// "level benar-benar naik" = "level itu belum pernah tercatat".

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import 'notifikasi_spec.dart';

class NotifikasiService {
  static const String channelId = 'anggaran';
  static const String channelNama = 'Peringatan anggaran';
  static const String channelDeskripsi =
      'Kabaran waktu pengeluaranmu mendekati batas bulanan.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _siap = false;

  /// Hook tes: kalau diisi, [kirim] memakai fungsi ini dan tidak menyentuh
  /// plugin (pola sama dengan TambahTransaksiController.kategorikanUji).
  /// [terkirim] tetap mencatat semua panggilan supaya bisa dihitung.
  final terkirim = <NotifikasiAnggaran>[];
  Future<void> Function(NotifikasiAnggaran n)? kirimUji;

  bool get siap => _siap;

  /// [bolehMintaIzin] = nilai t_user.izin_notifikasi (default 1).
  Future<void> init({required bool bolehMintaIzin}) async {
    if (_siap) return;
    try {
      await _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: _tap,
      );

      final android = _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          channelId,
          channelNama,
          description: channelDeskripsi,
          importance: Importance.high,
        ),
      );

      // Android 13 (API 33)+ wajib izin runtime; di bawahnya no-op.
      if (bolehMintaIzin) {
        await android?.requestNotificationsPermission();
      }
      _siap = true;
    } catch (_) {
      // Plugin tidak tersedia (mis. test host / desktop) - notifikasi dilewati,
      // aplikasi tetap jalan normal.
      _siap = false;
    }
  }

  /// True kalau notifikasi sudah diizinkan di level OS.
  Future<bool> izinSistem() async {
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      return await android?.areNotificationsEnabled() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Kirim satu notifikasi anggaran. Id diturunkan dari (kategori, periode,
  /// level) supaya notifikasi yang sama menimpa dirinya sendiri, bukan
  /// menumpuk di panel.
  Future<void> kirim(NotifikasiAnggaran n) async {
    if (kirimUji != null) {
      terkirim.add(n);
      await kirimUji!(n);
      return;
    }
    if (!_siap) return;
    try {
      await _plugin.show(
        idNotifikasi(n.kategoriId, n.periode, n.level),
        n.judul,
        n.pesan,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelNama,
            channelDescription: channelDeskripsi,
            importance: Importance.high,
            priority: Priority.high,
            styleInformation: BigTextStyleInformation(n.pesan),
          ),
        ),
        payload: AppRoutes.peringatan,
      );
    } catch (_) {
      // Gagal kirim bukan kondisi fatal - data anggaran sudah tersimpan.
    }
  }

  void _tap(NotificationResponse respons) => bukaDariPayload(respons.payload);

  /// Tap notifikasi -> L15 Daftar Peringatan (isi notifikasi = daftar
  /// peringatan, jadi tujuan paling masuk akal).
  ///
  /// Aman dipanggil sebelum app siap: [Get.context] null -> lewati, user
  /// tetap bisa buka L15 lewat lonceng di header.
  void bukaDariPayload(String? payload) {
    if (payload != AppRoutes.peringatan) return;
    if (Get.context == null) return;
    Get.toNamed<dynamic>(AppRoutes.peringatan);
  }

  /// Id stabil per (kategori, bulan, level) - deterministik, bukan acak.
  @visibleForTesting
  static int idNotifikasi(int kategoriId, String periode, String level) {
    var h = kategoriId * 31 + peringkatNotifikasi(level);
    for (final kode in periode.codeUnits) {
      h = (h * 31 + kode) & 0x7fffffff;
    }
    return h;
  }

  /// 1 = waspada, 2 = bahaya, 3 = lewat (harus sama dengan PeringatanDao).
  static int peringkatNotifikasi(String level) => switch (level) {
        'lewat' => 3,
        'bahaya' => 2,
        'waspada' => 1,
        _ => 0,
      };
}