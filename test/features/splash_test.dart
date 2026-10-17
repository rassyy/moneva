// Fix Tahap 3 - Splash L01: sesi + status ada tapi kuis L04 belum
// lengkap -> splash MELEMPAR KE KUIS (resume soal belum terjawab sudah
// ditangani KuisController), bukan Beranda. Bug lama: force-stop di
// tengah kuis -> buka app -> Beranda, jawaban tersimpan tapi kuis
// mangkrak.
//
// "Lengkap" = semua soal yang tampil untuk kombinasi jawaban user
// (ikut conditional Q3/Q6/Q9) punya baris di t_jawaban_kuis - jawaban
// yang dilewati tetap tersimpan dan dihitung terjawab
// (lihat KuisController.lewati).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/onboarding/kuis_controller.dart';
import 'package:moneva/features/onboarding/kuis_pertanyaan.dart';
import 'package:moneva/features/onboarding/kuis_view.dart';
import 'package:moneva/features/shell/shell_view.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late DbHelper helper;

Future<void> _pumpSplash(WidgetTester tester) async {
  tester.view.physicalSize = const Size(500, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    GetMaterialApp(
      theme: AppTheme.build('teal'),
      initialRoute: AppRoutes.splash,
      getPages: appPages,
      initialBinding: AppBinding(),
      defaultTransition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 250),
    ),
  );
}

/// Tahan 1.5 detik splash -> pindah rute (250ms) -> muat data rute tujuan.
Future<void> _lewatiSplash(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 1600));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump();
}

Future<int> _akunStatusMahasiswa() async {
  final uid = await helper.userDao.tamu();
  await helper.userDao.simpanStatus(uid, 'mahasiswa');
  return uid;
}

/// Q0 (nama) + Q1..Q5 terjawab (6 soal pertama) - sisanya menyusul setelah
/// resume.
Future<void> _jawabEnam(int uid) async {
  await helper.jawabanKuisDao.simpan(uid, 'Q0', pilihan: 'Budi');
  await helper.jawabanKuisDao.simpan(uid, 'Q1', nominal: 1500000);
  await helper.jawabanKuisDao.simpan(uid, 'Q2', pilihan: 'Udah, gua yang bayar');
  await helper.jawabanKuisDao.simpan(uid, 'Q3', nominal: 600000);
  await helper.jawabanKuisDao.simpan(uid, 'Q4', nominal: 50000);
  await helper.jawabanKuisDao.simpan(uid, 'Q5', pilihan: 'Streaming');
}

/// Jawab semua kode soal (termasuk Q0 nama dan conditional Q3/Q6/Q9) biar
/// pasti lengkap untuk status mahasiswa maupun umum.
Future<void> _jawabPenuh(int uid) async {
  for (final p in kuisSemua) {
    await helper.jawabanKuisDao.simpan(
      uid,
      p.kode,
      nominal: p.tipe == KuisTipe.nominal ? 10000 : null,
      pilihan: p.tipe == KuisTipe.nominal
          ? null
          : p.tipe == KuisTipe.teks
              ? 'Budi'
              : p.opsi.first,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    helper = await DbHelper.open(path: inMemoryDatabasePath);
    Get.put<DbHelper>(helper);
  });

  tearDown(() async {
    await helper.close();
    Get.reset();
  });

  testWidgets('Q0 + 5 jawaban tersimpan: splash -> kuis lanjut di Q6', (
    tester,
  ) async {
    final uid = await _akunStatusMahasiswa();
    await _jawabEnam(uid);

    await _pumpSplash(tester);
    await _lewatiSplash(tester);

    expect(find.byType(KuisView), findsOneWidget, reason: 'kuis dilanjut');
    expect(find.byType(ShellView), findsNothing);
    expect(Get.find<KuisController>().kodeAktif, 'Q6');
  });

  testWidgets('kuis lengkap: splash -> Beranda (perilaku lama utuh)', (
    tester,
  ) async {
    final uid = await _akunStatusMahasiswa();
    await _jawabPenuh(uid);

    await _pumpSplash(tester);
    await _lewatiSplash(tester);

    expect(find.byType(ShellView), findsOneWidget);
    expect(find.byType(KuisView), findsNothing);
  });

  testWidgets('tanpa sesi: splash -> Login (regresi)', (tester) async {
    await _pumpSplash(tester);
    await _lewatiSplash(tester);

    expect(Get.currentRoute, AppRoutes.login);
    expect(find.text('Masuk ke MONEVA'), findsOneWidget);
    expect(find.byType(KuisView), findsNothing);
  });

  testWidgets('sesi ada tapi status kosong: splash -> Pilih Status', (
    tester,
  ) async {
    await helper.userDao.tamu(); // sesi ada, L03 belum jalan

    await _pumpSplash(tester);
    await _lewatiSplash(tester);

    expect(Get.currentRoute, AppRoutes.pilihStatus);
    expect(find.byType(KuisView), findsNothing);
    expect(find.byType(ShellView), findsNothing);
  });
}
