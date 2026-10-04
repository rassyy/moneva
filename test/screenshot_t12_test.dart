// Screenshot L13 Profil Pengguna (DoD T12): profil tamu (Mode Tamu) dan
// profil akun email (Mahasiswa + ringkasan dompet).
// Refresh: flutter test --update-goldens test/screenshot_t12_test.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/utils/password_hash.dart';
import 'package:moneva/core/widgets/main_bottom_nav.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/profil/profil_controller.dart';
import 'package:moneva/features/profil/profil_view.dart';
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

Future<void> _bukaProfil(WidgetTester tester) async {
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

  testWidgets('L13 mode tamu', (tester) async {
    _abaikanMissingPlugin();
    final uid = (await helper.userDao.sesiAktif())!['id']! as int;
    await helper.dompetDao.insert({
      'user_id': uid,
      'nama': 'Dompet Utama',
      'saldo_awal': 500000,
      'is_default': 1,
    });

    await _pumpApp(tester);
    await _bukaProfil(tester);

    expect(Get.find<ProfilController>().nama.value, 'Mode Tamu');

    await expectLater(
      find.byType(ProfilView),
      matchesGoldenFile('goldens/t12_profil_tamu.png'),
    );
  });

  testWidgets('L13 akun email + status mahasiswa', (tester) async {
    _abaikanMissingPlugin();
    final uid = await helper.userDao.daftar(
      email: 'rasya@kampus.id',
      passwordHash: PasswordHash.hash('rahasia123'),
      nama: 'Rasya Akmal',
    );
    await helper.userDao.simpanStatus(uid, 'mahasiswa');
    await helper.userDao.simpanTema(uid, 'navy');
    await helper.userDao.simpanBahasa(uid, 'id-formal');
    await helper.dompetDao.insert({
      'user_id': uid,
      'nama': 'Dompet Utama',
      'saldo_awal': 1500000,
      'is_default': 1,
    });
    await helper.dompetDao.insert({
      'user_id': uid,
      'nama': 'GoPay',
      'saldo_awal': 250000,
      'is_default': 0,
    });

    await _pumpApp(tester);
    await _bukaProfil(tester);

    expect(Get.find<ProfilController>().nama.value, 'Rasya Akmal');
    expect(Get.find<ProfilController>().labelStatus, 'Mahasiswa');
    expect(Get.find<ProfilController>().jumlahDompet.value, 2);

    await expectLater(
      find.byType(ProfilView),
      matchesGoldenFile('goldens/t12_profil_akun.png'),
    );
  });
}