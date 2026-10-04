import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/connectivity/connectivity_controller.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/theme/theme_controller.dart';
import 'package:moneva/core/widgets/main_bottom_nav.dart';
import 'package:moneva/core/widgets/offline_strip.dart';
import 'package:moneva/core/widgets/skeleton.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// T06: L05 pilih tema butuh sesi di t_user, jadi tes ini bawa DB in-memory.
late DbHelper helper;

Future<void> _pumpApp(WidgetTester tester) async {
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

Future<void> _tungguMuat(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump();
}

void main() {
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

  testWidgets('shell punya bottom nav 4 tab, loading lalu kosong',
      (tester) async {
    await _pumpApp(tester);

    expect(find.byType(MonevaBottomNav), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Anggaran'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
    expect(find.byType(SkeletonBox), findsWidgets);

    await _tungguMuat(tester);

    expect(find.byType(SkeletonBox), findsNothing);
    expect(
      find.text('Belum ada transaksi. Mulai catat yang pertama.'),
      findsOneWidget,
    );
  });

  testWidgets('ganti tab pindahkan konten', (tester) async {
    await _pumpApp(tester);
    await _tungguMuat(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(MonevaBottomNav),
        matching: find.text('Riwayat'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Belum ada transaksi'), findsOneWidget);
    expect(
      find.text('Belum ada transaksi. Mulai catat yang pertama.'),
      findsNothing,
    );
  });

  testWidgets('buka pilih tema dari Profil, ganti tema, back jalan',
      (tester) async {
    await _pumpApp(tester);
    await _tungguMuat(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(MonevaBottomNav),
        matching: find.text('Profil'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Tema Warna'), findsOneWidget);

    await tester.tap(find.text('Tema Warna'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Pilih tampilan favoritmu'), findsOneWidget);

    final themeController = Get.find<ThemeController>();
    expect(themeController.tema.value, 'teal');

    await tester.tap(find.text('Navy'));
    await tester.pump();

    expect(themeController.tema.value, 'navy');
    expect(
      themeController.themeData.colorScheme.primary,
      const Color(0xFF1E3A5F),
    );

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Pilih tampilan favoritmu'), findsNothing);
    expect(find.text('Tema Warna'), findsOneWidget);
  });

  testWidgets('strip offline muncul di bawah header semua tab',
      (tester) async {
    await _pumpApp(tester);
    await _tungguMuat(tester);

    expect(find.byType(OfflineStrip, skipOffstage: false), findsNothing);

    Get.find<ConnectivityController>().offline.value = true;
    await tester.pump();

    expect(find.byType(OfflineStrip, skipOffstage: false), findsNWidgets(4));

    Get.find<ConnectivityController>().offline.value = false;
    await tester.pump();

    expect(find.byType(OfflineStrip, skipOffstage: false), findsNothing);
  });
}
