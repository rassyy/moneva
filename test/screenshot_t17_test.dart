// Screenshot L17 Cara Kerja AI (DoD T17): naskah 7 blok (pembuka, 3 langkah,
// kategori custom, angka resmi, fitur on-device, batas kejujuran, privasi).
// Refresh: flutter test --update-goldens test/screenshot_t17_test.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/ai_ui/cara_kerja_ai_teks.dart';
import 'package:moneva/features/ai_ui/cara_kerja_ai_view.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late DbHelper helper;

Future<void> _pumpApp(WidgetTester tester) async {
  // Layar tinggi supaya 7 blok naskah fit semua dalam satu capture.
  tester.view.physicalSize = const Size(500, 2600);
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

  testWidgets('L17 cara kerja AI - naskah penuh', (tester) async {
    _abaikanMissingPlugin();

    await _pumpApp(tester);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();

    Get.toNamed<void>(AppRoutes.caraKerjaAi);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();

    expect(find.byType(CaraKerjaAiView), findsOneWidget);
    expect(find.text(blokPembuka), findsOneWidget);
    expect(find.byKey(const Key('kartu-privasi')), findsOneWidget);
    expect(find.text('Lihat kelola kategori'), findsOneWidget);

    await expectLater(
      find.byType(GetMaterialApp),
      matchesGoldenFile('goldens/t17_cara_kerja_ai.png'),
    );
  });
}