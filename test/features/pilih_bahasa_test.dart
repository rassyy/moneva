// T06 - L05 Pilih Tema + L06 Pilih Bahasa:
// tema/bahasa ter-apply lewat GetX, disimpan ke t_user.tema / t_user.bahasa,
// alur onboarding L05 -> L06 -> L07, plus 4 state tiap layar.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/connectivity/connectivity_controller.dart';
import 'package:moneva/core/locale/locale_controller.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/state/page_state_controller.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/theme/theme_controller.dart';
import 'package:moneva/core/widgets/app_button.dart';
import 'package:moneva/core/widgets/offline_strip.dart';
import 'package:moneva/core/widgets/skeleton.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/onboarding/pilih_tema_controller.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DbHelper helper;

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

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.build('teal'),
        initialRoute: AppRoutes.login,
        getPages: appPages,
        initialBinding: AppBinding(),
        defaultTransition: Transition.rightToLeft,
        transitionDuration: const Duration(milliseconds: 250),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> buka(WidgetTester tester, String rute,
      {Object? arguments}) async {
    Get.toNamed<dynamic>(rute, arguments: arguments);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('L05: pilih tema langsung ter-apply, simpan, lanjut ke L06',
      (tester) async {
    await pumpApp(tester);

    await buka(tester, AppRoutes.tema, arguments: {'onboarding': true});

    expect(find.text('Pilih tampilan favoritmu'), findsOneWidget);
    expect(find.byType(SkeletonBox), findsNothing);
    expect(find.text('Teal'), findsOneWidget);
    expect(find.text('Navy'), findsOneWidget);
    expect(find.text('Soft Pink'), findsOneWidget);

    expect(Get.find<ThemeController>().tema.value, 'teal');

    await tester.tap(find.text('Navy'));
    await tester.pump();

    // Ter-apply sebelum disimpan (GetX).
    expect(Get.find<ThemeController>().tema.value, 'navy');
    expect(
      Get.find<ThemeController>().themeData.colorScheme.primary,
      const Color(0xFF1E3A5F),
    );

    await tester.tap(find.widgetWithText(AppButton, 'Lanjut'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Bahasa tampilan'), findsOneWidget);
    final user = await helper.userDao.sesiAktif();
    expect(user?['tema'], 'navy');
  });

  testWidgets('L06: 3 opsi bahasa, ter-apply, simpan, lanjut ke L07',
      (tester) async {
    await pumpApp(tester);

    await buka(
      tester,
      AppRoutes.pilihBahasa,
      arguments: {'onboarding': true},
    );

    expect(find.text('Bahasa tampilan'), findsOneWidget);
    expect(find.text('Indonesia Formal'), findsOneWidget);
    expect(find.text('Indonesia Santai'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(
      find.text('Bisa diganti kapan aja di Profil.'),
      findsOneWidget,
    );

    await tester.tap(find.text('English'));
    await tester.pump();

    final locale = Get.find<LocaleController>();
    expect(locale.bahasa.value, 'en');
    expect(locale.tr('nav_home'), 'Home');
    expect(locale.tr('nav_riwayat'), 'History');

    // Tombol utama ikut bahasa.
    await tester.tap(find.widgetWithText(AppButton, 'Next'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('RENCANA KEUANGAN KAMU'), findsOneWidget);
    expect(find.text('Ini perkiraanmu bulan ini'), findsOneWidget);
    final user = await helper.userDao.sesiAktif();
    expect(user?['bahasa'], 'en');
  });

  testWidgets('L05: state loading skeleton + offline strip', (tester) async {
    await pumpApp(tester);
    await buka(tester, AppRoutes.tema, arguments: {'onboarding': true});

    expect(find.text('Pilih tampilan favoritmu'), findsOneWidget);

    // Loading = skeleton (DB lokal selesai secepat mikrotes, jadi status
    // dipaksa dulu buat memastikan view-nya punya state loading).
    final kontrol = Get.find<PilihTemaController>();
    kontrol.status.value = PageStatus.loading;
    await tester.pump();
    expect(find.byType(SkeletonBox), findsWidgets);

    kontrol.status.value = PageStatus.siap;
    await tester.pump();
    expect(find.byType(SkeletonBox), findsNothing);

    expect(find.byType(OfflineStrip, skipOffstage: false), findsNothing);
    Get.find<ConnectivityController>().offline.value = true;
    await tester.pump();
    // Route Login di belakang L05 juga punya strip, jadi cek keberadaannya.
    expect(find.byType(OfflineStrip, skipOffstage: false), findsWidgets);
  });

  testWidgets('L05 & L06: state kosong kalau tak ada sesi', (tester) async {
    await pumpApp(tester);
    await helper.db.delete('t_user');

    await buka(tester, AppRoutes.tema, arguments: {'onboarding': true});
    expect(find.text('Belum ada sesi pengguna'), findsOneWidget);

    await buka(tester, AppRoutes.pilihBahasa);
    expect(find.text('Belum ada sesi pengguna'), findsOneWidget);
    expect(find.byIcon(Icons.language), findsOneWidget);
  });

  testWidgets('L06: state error - DB tak terdaftar, tombol Coba lagi',
      (tester) async {
    await pumpApp(tester);
    Get.delete<DbHelper>();

    await buka(tester, AppRoutes.pilihBahasa);

    expect(find.text('Data belum bisa dimuat'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  test('LocaleController: kode "id" = id-santai, key asing fallback',
      () {
    final locale = LocaleController();
    expect(LocaleController.normalisasi(null), 'id-santai');
    expect(LocaleController.normalisasi('id'), 'id-santai');
    expect(LocaleController.normalisasi('en'), 'en');
    expect(LocaleController.normalisasi('fr'), 'id-santai');

    locale.terapkan('id-formal');
    expect(locale.bahasa.value, 'id-formal');
    expect(locale.tr('save'), 'Simpan');

    locale.terapkan('en');
    expect(locale.tr('retry'), 'Try again');
    // key belum ada di kamus -> fallback id-santai, bukan null/kunci mentah
    expect(locale.tr('belum_ada'), 'belum_ada');
  });
}
