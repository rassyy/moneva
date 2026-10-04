// Screenshot L09 Tambah Transaksi (DoD T09): render form berisi data contoh
// di layar 500x900 -> PNG di test/goldens. Refresh: flutter test
// --update-goldens test/screenshot_t09_test.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/ai/ai_service.dart';
import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/transaksi/tambah_transaksi_controller.dart';
import 'package:moneva/features/transaksi/tambah_transaksi_view.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late DbHelper helper;

Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(500, 900);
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

  testWidgets('L09 tambah transaksi terisi + prediksi AI', (tester) async {
    // Plugin connectivity_plus ga ada di test host - error channel-nya ga
    // usah ngegagalin capture golden.
    final handlerAsli = FlutterError.onError;
    FlutterError.onError = (detail) {
      if (detail.exception is MissingPluginException) return;
      handlerAsli?.call(detail);
    };
    addTearDown(() => FlutterError.onError = handlerAsli);

    final uid = (await helper.userDao.sesiAktif())!['id']! as int;
    await helper.dompetDao.insert({
      'user_id': uid,
      'nama': 'Dompet Utama',
      'saldo_awal': 500000,
      'is_default': 1,
    });

    await _pumpApp(tester);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final c = Get.find<TambahTransaksiController>();
    c.kategorikanUji = (teks, peta) => const HasilKategorisasi(
      kategoriLabel: 'Makanan & Minuman',
      confidence: 0.92,
      sumber: 'model',
    );

    await tester.enterText(
      find.byKey(const Key('field-deskripsi')),
      'nasi padang',
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();

    await tester.enterText(find.byKey(const Key('field-nominal')), '45000');
    await tester.pump();

    expect(find.byType(TambahTransaksiView), findsOneWidget);

    await expectLater(
      find.byType(TambahTransaksiView),
      matchesGoldenFile('goldens/t09_tambah_transaksi.png'),
    );
  });
}
