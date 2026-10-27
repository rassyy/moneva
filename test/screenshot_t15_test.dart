// Screenshot L16 Hutang Piutang (DoD T15): tab Harus Terima dengan chip
// jatuh tempo varied, dan tab Harus Bayar dengan riwayat lunas.
// Refresh: flutter test --update-goldens test/screenshot_t15_test.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/hutang/hutang_model.dart';
import 'package:moneva/features/hutang/hutang_view.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late DbHelper helper;

String dua(int n) => n.toString().padLeft(2, '0');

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

void _abaikanMissingPlugin() {
  final handlerAsli = FlutterError.onError;
  FlutterError.onError = (detail) {
    if (detail.exception is MissingPluginException) return;
    handlerAsli?.call(detail);
  };
  addTearDown(() => FlutterError.onError = handlerAsli);
}

String tgl(int hariDariSekarang) {
  final t = DateTime.now().add(Duration(days: hariDariSekarang));
  return '${t.year}-${dua(t.month)}-${dua(t.day)}';
}

/// Data contoh: piutang telat //normal/dekat jatuh tempo + hutang (satu
/// lunas) supaya kedua tab punya isi berbeda.
Future<void> _isiDataContoh() async {
  final userId = (await helper.userDao.sesiAktif())!['id']! as int;

  await helper.transaksiDao.insert({
    'user_id': userId,
    'kategori_id': 1,
    'dompet_id': null,
    'jenis': 'masuk',
    'nominal': 1500000,
    'deskripsi': 'kiriman bulanan',
    'tanggal': '${tgl(0)}T08:00:00',
    'sumber_prediksi': 'manual',
    'confidence': null,
  });

  Future<void> buat({
    required String arah,
    required String nama,
    required double nominal,
    required int hari,
    double dibayar = 0,
    String status = statusBerjalan,
  }) =>
      helper.hutangPiutangDao.insert({
        'user_id': userId,
        'arah': arah,
        'nama_pihak': nama,
        'nominal': nominal,
        'dibayar': dibayar,
        'tanggal_jatuh_tempo': tgl(hari),
        'status': status,
      });

  await buat(arah: arahPiutang, nama: 'Rani', nominal: 500000, hari: -2);
  await buat(arah: arahPiutang, nama: 'Salsa', nominal: 75000, hari: 2);
  await buat(arah: arahPiutang, nama: 'Dimas', nominal: 250000, hari: 10);
  await buat(arah: arahHutang, nama: 'Bram', nominal: 300000, hari: 7);
  await buat(
    arah: arahHutang,
    nama: 'Tika',
    nominal: 100000,
    hari: -30,
    dibayar: 100000,
    status: statusLunas,
  );
}

Future<void> _bukaLangsung(WidgetTester tester) async {
  Get.toNamed<void>(AppRoutes.hutang);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump();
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

  testWidgets('L16 tab Harus Terima', (tester) async {
    _abaikanMissingPlugin();
    await _isiDataContoh();

    await _pumpApp(tester);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    await _bukaLangsung(tester);

    expect(find.byType(HutangView), findsOneWidget);
    expect(find.text('Rani'), findsOneWidget);

    await expectLater(
      find.byType(GetMaterialApp),
      matchesGoldenFile('goldens/t15_harus_terima.png'),
    );
  });

  testWidgets('L16 tab Harus Bayar + riwayat lunas', (tester) async {
    _abaikanMissingPlugin();
    await _isiDataContoh();

    await _pumpApp(tester);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    await _bukaLangsung(tester);

    await tester.tap(find.text('Harus Bayar'));
    await tester.pump();
    // Tunggu sampai konten muncul atau 5 detik habis.
    var muat = true;
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 500));
      if (tester.any(find.text('Bram'))) {
        muat = false;
        break;
      }
    }
    expect(muat, isFalse, reason: 'Bram tak muncul setelah tap tab');

    expect(find.text('Bram'), findsOneWidget);
    expect(find.text('Tika'), findsOneWidget);

    await expectLater(
      find.byType(GetMaterialApp),
      matchesGoldenFile('goldens/t15_harus_bayar.png'),
    );
  });
}
