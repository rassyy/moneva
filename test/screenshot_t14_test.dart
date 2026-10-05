// Screenshot L15 Daftar Peringatan (DoD T14): daftar dengan tiga level
// (lewat / bahaya /ywaspada) dan badge lonceng di header L08.
// Refresh: flutter test --update-goldens test/screenshot_t14_test.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/widgets/bell_badge_button.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/home/home_controller.dart';
import 'package:moneva/features/peringatan/peringatan_model.dart';
import 'package:moneva/features/peringatan/peringatan_view.dart';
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

void _abaikanMissingPlugin() {
  final handlerAsli = FlutterError.onError;
  FlutterError.onError = (detail) {
    if (detail.exception is MissingPluginException) return;
    handlerAsli?.call(detail);
  };
  addTearDown(() => FlutterError.onError = handlerAsli);
}

Future<void> _tungguMuat(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump();
}

/// Tiga peringatan: lewat / bahaya / waspada, dengan waktu berbeda supaya
/// label waktu relatif kelihatan beda.
Future<void> _isiTigaPeringatan() async {
  final userId = (await helper.userDao.sesiAktif())!['id']! as int;

  Future<void> warning({
    required int kategoriId,
    required double persen,
    required String level,
    required int jamLalu,
  }) =>
      helper.peringatanDao.insert({
        'user_id': userId,
        'anggaran_id': kategoriId,
        'kategori_id': kategoriId,
        'level': level,
        'persen_pemakaian': persen,
        'sudah_dibaca': 0,
        'dibuat_pada': DateTime.now()
            .subtract(Duration(hours: jamLalu))
            .toIso8601String(),
      });

  await warning(kategoriId: 3, persen: 105, level: levelLewat, jamLalu: 50);
  await warning(kategoriId: 7, persen: 95, level: levelBahaya, jamLalu: 26);
  await warning(kategoriId: 1, persen: 80, level: levelWaspada, jamLalu: 2);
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

  testWidgets('L15 daftar peringatan', (tester) async {
    _abaikanMissingPlugin();
    await _isiTigaPeringatan();

    await _pumpApp(tester);
    await _tungguMuat(tester);
    await tester.tap(find.byType(BellBadgeButton).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();

    expect(find.byType(PeringatanView), findsOneWidget);

    await expectLater(
      find.byType(GetMaterialApp),
      matchesGoldenFile('goldens/t14_daftar_peringatan.png'),
    );
  });

  testWidgets('L08 badge lonceng', (tester) async {
    _abaikanMissingPlugin();
    await _isiTigaPeringatan();

    await _pumpApp(tester);
    await _tungguMuat(tester);

    // Sapaan + tanggal L08 dihitung dari jam nyata (HomeController
    // _siapkanWaktu), jadi dipatok di sini biar golden stabil kapan pun tes
    // dijalankan.
    final home = Get.find<HomeController>();
    home.sapaan.value = 'Pagi';
    home.tanggal.value = 'Senin, 5 Oktober';
    await tester.pump();

    expect(find.byKey(const Key('badge-lonceng')), findsOneWidget);

    await expectLater(
      find.byType(GetMaterialApp),
      matchesGoldenFile('goldens/t14_badge_lonceng_l08.png'),
    );
  });
}
