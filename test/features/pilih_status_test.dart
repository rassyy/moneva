// T04 - L03 Pilih Status: loading -> siap, pilih -> simpan t_user.status,
// navigasi ke L04, plus state kosong/error/offline.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/connectivity/connectivity_controller.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/widgets/app_button.dart';
import 'package:moneva/core/widgets/offline_strip.dart';
import 'package:moneva/core/widgets/skeleton.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DbHelper helper;

  setUpAll(() {
    sqfliteFfiInit();
    // NoIsolate: operasi db wajib selesai tanpa isolate - testWidgets jalan
    // di fake async zone, message antar isolate bikin pump macet.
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

  Future<void> pumpStatus(WidgetTester tester) async {
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.build('teal'),
        initialRoute: AppRoutes.pilihStatus,
        getPages: appPages,
        initialBinding: AppBinding(),
        defaultTransition: Transition.rightToLeft,
        transitionDuration: const Duration(milliseconds: 250),
      ),
    );
  }

  testWidgets('loading skeleton lalu 2 kartu, pilih -> Lanjut -> L04',
      (tester) async {
    final userId = await helper.userDao.tamu();

    await pumpStatus(tester);
    expect(find.byType(SkeletonBox), findsWidgets);

    await tester.pump();
    await tester.pump();

    expect(find.text('Kamu sekarang?'), findsOneWidget);
    expect(find.text('Saya Mahasiswa'), findsOneWidget);
    expect(find.text('Saya Umum'), findsOneWidget);

    final lanjut = find.widgetWithText(AppButton, 'Lanjut');
    final tombol = tester.widget<AppButton>(lanjut);
    expect(tombol.onPressed, isNull, reason: 'disabled sebelum pilih');

    await tester.tap(find.text('Saya Umum'));
    await tester.pump();

    expect(tester.widget<AppButton>(lanjut).onPressed, isNotNull);

    await tester.tap(find.text('Lanjut'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final user = await helper.userDao.byId(userId);
    expect(user?['status'], 'umum');
    expect(find.text('Kuis Keuangan'), findsOneWidget);
  });

  testWidgets('state kosong: belum ada sesi, aksi balik ke Login',
      (tester) async {
    await pumpStatus(tester);
    await tester.pump();
    await tester.pump();

    expect(find.text('Belum ada sesi pengguna'), findsOneWidget);
    expect(find.byIcon(Icons.person_outline), findsOneWidget);

    await tester.tap(find.text('Ke Login'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Masuk ke MONEVA'), findsOneWidget);
  });

  testWidgets('state error: DB tak terdaftar, tombol Coba lagi jalan',
      (tester) async {
    Get.delete<DbHelper>();

    await pumpStatus(tester);
    await tester.pump();
    await tester.pump();

    expect(find.text('Data belum bisa dimuat'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('state offline: strip tampil di bawah top bar', (tester) async {
    await helper.userDao.tamu();

    await pumpStatus(tester);
    await tester.pump();
    await tester.pump();

    expect(find.byType(OfflineStrip, skipOffstage: false), findsNothing);

    Get.find<ConnectivityController>().offline.value = true;
    await tester.pump();

    expect(find.byType(OfflineStrip, skipOffstage: false), findsOneWidget);
  });
}
