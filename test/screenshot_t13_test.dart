// Screenshot L14 Kelola Dompet (DoD T13): daftar dompet dengan beberapa dompet,
// dan sheet tambah dompet (state kedua layar).
// Refresh: flutter test --update-goldens test/screenshot_t13_test.dart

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
import 'package:moneva/features/dompet/dompet_view.dart';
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

Future<void> _bukaDompet(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump();
  await tester.tap(
    find.descendant(
      of: find.byType(MonevaBottomNav),
      matching: find.byIcon(Icons.person_outline),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.tap(find.text('Kelola Dompet'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump();
}

/// Data contoh: Dompet Utama (default) + GoPay + BCA, transaksi di tiap dompet.
Future<void> _isiDataContoh() async {
  final userId = (await helper.userDao.sesiAktif())!['id']! as int;

  Future<int> dompet(String nama, double saldo, {bool isDefault = false}) =>
      helper.dompetDao.insert({
        'user_id': userId,
        'nama': nama,
        'saldo_awal': saldo,
        'is_default': isDefault ? 1 : 0,
      });

  Future<void> transaksi(int dompetId, String jenis, double nominal) =>
      helper.transaksiDao.insert({
        'user_id': userId,
        'kategori_id': null,
        'dompet_id': dompetId,
        'jenis': jenis,
        'nominal': nominal,
        'deskripsi': 'catatan',
        'tanggal': '2026-10-03T10:00:00',
        'sumber_prediksi': 'manual',
        'confidence': null,
      });

  final utama = await dompet('Dompet Utama', 1500000, isDefault: true);
  final gopay = await dompet('GoPay', 250000);
  final bca = await dompet('BCA', 750000);

  await transaksi(utama, 'keluar', 400000);
  await transaksi(utama, 'masuk', 300000);
  await transaksi(gopay, 'keluar', 75000);
  await transaksi(bca, 'keluar', 120000);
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

  testWidgets('L14 daftar dompet', (tester) async {
    _abaikanMissingPlugin();
    await _isiDataContoh();

    await _pumpApp(tester);
    await _bukaDompet(tester);

    expect(find.byType(DompetView), findsOneWidget);

    await expectLater(
      find.byType(GetMaterialApp),
      matchesGoldenFile('goldens/t13_daftar_dompet.png'),
    );
  });

  testWidgets('L14 sheet tambah dompet', (tester) async {
    _abaikanMissingPlugin();
    await _isiDataContoh();

    await _pumpApp(tester);
    await _bukaDompet(tester);

    await tester.tap(find.byKey(const Key('tombol-tambah-dompet')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Tambah Dompet'), findsWidgets);

    await expectLater(
      find.byType(GetMaterialApp),
      matchesGoldenFile('goldens/t13_sheet_tambah.png'),
    );
  });
}
