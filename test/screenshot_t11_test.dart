// Screenshot L12 Anggaran (DoD T11): tiga state - kosong (belum ada
// anggaran), ada anggaran, dan peringatan (kategori lewat batas).
// Refresh: flutter test --update-goldens test/screenshot_t11_test.dart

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
import 'package:moneva/features/home/ringkas_bulan.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late DbHelper helper;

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

/// Plugin connectivity_plus ga ada di test host - biar capture ga digagalin.
void _abaikanMissingPlugin() {
  final handlerAsli = FlutterError.onError;
  FlutterError.onError = (detail) {
    if (detail.exception is MissingPluginException) return;
    handlerAsli?.call(detail);
  };
  addTearDown(() => FlutterError.onError = handlerAsli);
}

String _dua(int n) => n.toString().padLeft(2, '0');

Future<int> _userIdSesi() async =>
    (await helper.userDao.sesiAktif())!['id']! as int;

Future<void> _isiData({required bool lengkap}) async {
  if (!lengkap) return;
  final uid = await _userIdSesi();
  final p = PeriodeBulan.dari(DateTime.now());

  Future<void> batas(int kategoriId, double nominal) =>
      helper.anggaranDao.simpanBatas(
        userId: uid,
        kategoriId: kategoriId,
        periodeBulan: p.kunci,
        batasNominal: nominal,
      );

  Future<void> catat(int kategoriId, double nominal, int hari) =>
      helper.transaksiDao.insert({
        'user_id': uid,
        'kategori_id': kategoriId,
        'dompet_id': null,
        'jenis': 'keluar',
        'nominal': nominal,
        'deskripsi': 'transaksi',
        'tanggal': '${p.kunci}-${_dua(hari)}T10:00:00',
        'sumber_prediksi': 'manual',
        'confidence': null,
      });

  await batas(1, 500000);
  await batas(2, 150000);
  await batas(3, 200000);
  await batas(7, 250000);
  await helper.profilKeuanganDao.simpan(
    userId: uid,
    hasilKmeans: 'seimbang',
    skorSensitivitas: 0.75,
    batasAmanPerBulan: 500000,
    targetNabung: 300000,
  );

  await catat(1, 340000, 2);
  await catat(2, 60000, 3);
  await catat(3, 130000, 4);
  await catat(7, 60000, 5);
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

  testWidgets('L12 kosong - belum ada anggaran', (tester) async {
    _abaikanMissingPlugin();
    await _isiData(lengkap: false);
    await _pumpApp(tester);
    await _bukaAnggaran(tester);

    expect(Get.find<AnggaranController>().status.value.name, 'kosong');

    await expectLater(
      find.byType(AnggaranView),
      matchesGoldenFile('goldens/t11_anggaran_kosong.png'),
    );
  });

  testWidgets('L12 ada anggaran + progress per kategori', (tester) async {
    _abaikanMissingPlugin();
    await _isiData(lengkap: true);
    await _pumpApp(tester);
    await _bukaAnggaran(tester);

    // Baris tanpa peringatan: semua di bawah ambang 75%.
    expect(Get.find<AnggaranController>().ringkas.baris, hasLength(4));
    expect(await helper.peringatanDao.byUser(await _userIdSesi()), isEmpty);

    await expectLater(
      find.byType(AnggaranView),
      matchesGoldenFile('goldens/t11_anggaran_ada.png'),
    );
  });

  testWidgets('L12 peringatan - Transportation & Tagihan lewat 90%', (
    tester,
  ) async {
    _abaikanMissingPlugin();
    await _isiData(lengkap: true);
    final uid = await _userIdSesi();
    final p = PeriodeBulan.dari(DateTime.now());

    // Tambah pengeluaran biar ada yang lewat batas (level bahaya/lewat):
    // Makanan 340rb + 130rb = 470rb dari 500rb (94% bahaya),
    // Transportasi 60rb + 120rb = 180rb dari 150rb (120% lewat),
    // Tagihan 60rb + 200rb = 260rb dari 250rb (104% lewat).
    for (final tambahan in <(int, double, int)>[
      (1, 130000, 6),
      (2, 120000, 7),
      (7, 200000, 8),
    ]) {
      await helper.transaksiDao.insert({
        'user_id': uid,
        'kategori_id': tambahan.$1,
        'dompet_id': null,
        'jenis': 'keluar',
        'nominal': tambahan.$2,
        'deskripsi': 'transaksi',
        'tanggal': '${p.kunci}-${_dua(tambahan.$3)}T10:00:00',
        'sumber_prediksi': 'manual',
        'confidence': null,
      });
    }

    await _pumpApp(tester);
    await _bukaAnggaran(tester);

    final peringatan = await helper.peringatanDao.byUser(uid);
    expect(peringatan, hasLength(3), reason: '3 kategori lewat ambang');
    expect(
      peringatan.map((p) => p['level']).toSet(),
      containsAll(<String>['bahaya', 'lewat']),
    );

    await expectLater(
      find.byType(AnggaranView),
      matchesGoldenFile('goldens/t11_anggaran_peringatan.png'),
    );
  });
}
