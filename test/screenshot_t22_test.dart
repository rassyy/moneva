// Screenshot T22 - rekomendasi anggaran dari hasil kuis: state kosong L12
// dengan dua aksi setelah kuis, sheet dengan pill "Saran kuis", dan L12
// setelah tombol "Pakai rencana kuis".
// Refresh: flutter test --update-goldens test/screenshot_t22_test.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/widgets/main_bottom_nav.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/anggaran/anggaran_controller.dart';
import 'package:moneva/features/anggaran/anggaran_view.dart';
import 'package:moneva/features/anggaran/progress_anggaran.dart';
import 'package:moneva/features/home/ringkas_bulan.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late DbHelper helper;

/// Plugin connectivity_plus ga ada di test host - biar capture ga digagalin.
void _abaikanMissingPlugin() {
  final handlerAsli = FlutterError.onError;
  FlutterError.onError = (detail) {
    if (detail.exception is MissingPluginException) return;
    handlerAsli?.call(detail);
  };
  addTearDown(() => FlutterError.onError = handlerAsli);
}

Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(500, 1100);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    GetMaterialApp(
      theme: AppTheme.build('teal'),
      initialRoute: AppRoutes.shell,
      getPages: appPages,
      initialBinding: AppBinding(),
      defaultTransition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 250),
    ),
  );
}

Future<int> _userIdSesi() async =>
    (await helper.userDao.sesiAktif())!['id']! as int;

/// Jawaban kuis + profil (alokasi 5 kategori: sisa 1.200.000 dibagi
/// proporsional bobot 1.830.000, rumus T07) tanpa satu pun baris batas.
Future<void> _isiKuisDanProfil() async {
  final uid = await _userIdSesi();

  Future<void> nominal(String kode, double n) =>
      helper.jawabanKuisDao.simpan(uid, kode, nominal: n);

  await nominal('Q1', 1500000);
  await nominal('Q3', 600000);
  await nominal('Q4', 50000);
  await nominal('Q6', 100000);
  await nominal('Q7', 25000);
  await nominal('Q9', 30000);
  await nominal('Q11', 300000);
  await helper.jawabanKuisDao.simpan(
    uid,
    'Q8',
    pilihan: 'Kadang (1-2x seminggu)',
  );
  await helper.profilKeuanganDao.simpan(
    userId: uid,
    hasilKmeans: 'seimbang',
    skorSensitivitas: 0.75,
    batasAmanPerBulan: 500000,
    targetNabung: 300000,
  );
}

Future<void> _bukaAnggaran(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump();
  await tester.tap(
    find.descendant(
      of: find.byType(MonevaBottomNav),
      matching: find.text('Anggaran'),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Tutup toast biar ga ikut masuk golden.
Future<void> _tutupToast(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
  // pumpAndSettle biar animasi reverse snackbar yang baru mulai tetap
  // selesai - ticker aktif sisa bikin test gagal pas finalisasi tree.
  await tester.pumpAndSettle();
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
    await helper.userDao.tamu();
  });

  tearDown(() async {
    await helper.close();
    Get.reset();
  });

  testWidgets('L12 kosong - dua aksi setelah kuis', (tester) async {
    _abaikanMissingPlugin();
    await _isiKuisDanProfil();
    await _pumpApp(tester);
    await _bukaAnggaran(tester);

    expect(Get.find<AnggaranController>().status.value.name, 'kosong');
    expect(find.text('Pakai rencana kuis'), findsOneWidget);
    expect(find.text('Tambah Batas'), findsOneWidget);
    expect(find.text('Ikuti kuis'), findsNothing);

    await expectLater(
      find.byType(AnggaranView),
      matchesGoldenFile('goldens/t22_l12_kosong_dua_aksi.png'),
    );
  });

  testWidgets('Sheet tambah batas - pill Saran kuis', (tester) async {
    _abaikanMissingPlugin();
    await _isiKuisDanProfil();
    await _pumpApp(tester);
    await _bukaAnggaran(tester);

    await tester.tap(find.text('Tambah Batas'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // Pratinjau saran di L12 juga punya "Makanan & Minuman" - pakai yang
    // terakhir di tree (opsi di dalam sheet), biar ga ambigu.
    await tester.tap(find.text('Makanan & Minuman').last);
    await tester.pump();

    expect(find.text('Saran kuis: Rp 491.803 / bulan'), findsOneWidget);

    await expectLater(
      find.byType(GetMaterialApp),
      matchesGoldenFile('goldens/t22_sheet_saran_kuis.png'),
    );
  });

  testWidgets('L12 setelah Pakai rencana kuis', (tester) async {
    _abaikanMissingPlugin();
    await _isiKuisDanProfil();
    await _pumpApp(tester);
    await _bukaAnggaran(tester);

    await tester.tap(find.text('Pakai rencana kuis'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();

    expect(
      await helper.anggaranDao.periode(
        await _userIdSesi(),
        PeriodeBulan.dari(DateTime.now()).kunci,
      ),
      hasLength(5),
    );

    await _tutupToast(tester);

    // Regresi track bar: 5 baris kartu wajib punya progress bar terpakai,
    // lebar penuh slot (bukan 0 piksel - bug FractionallySizedBox loose).
    expect(find.byType(ProgressAnggaran), findsNWidgets(5));
    expect(
      tester.getSize(find.byType(ProgressAnggaran).first).width,
      greaterThan(0),
    );

    await expectLater(
      find.byType(AnggaranView),
      matchesGoldenFile('goldens/t22_setelah_pakai_rencana.png'),
    );
  });
}
