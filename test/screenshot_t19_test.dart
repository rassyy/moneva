// T19 - Screenshot validasi form (DoD T19): bukti pesan error tampil INLINE
// di bawah field, bukan cuma snackbar.
//
// Dua layar yang di-screen: L18 Kelola Kategori (nama kepanjangan + kata
// kunci dobel) dan L12 Anggaran (batas 0 dan batas lewat 2 miliar).
// Refresh: flutter test --update-goldens test/screenshot_t19_test.dart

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
import 'package:moneva/features/anggaran/anggaran_view.dart';
import 'package:moneva/features/kategori/kategori_view.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late DbHelper helper;

Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(500, 1400);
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

  testWidgets('L18 nama kepanjangan + kata kunci dobel -> pesan inline', (
    tester,
  ) async {
    _abaikanMissingPlugin();

    await _pumpApp(tester);
    await _tungguMuat(tester);
    Get.toNamed<void>(AppRoutes.kelolaKategori);
    await tester.pump();
    await _tungguMuat(tester);
    expect(find.byType(KategoriView), findsOneWidget);

    await tester.tap(find.byKey(const Key('tombol-tambah-kategori')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Satu kata kunci yang valid dulu - tombol Simpan nonaktif selama belum
    // ada kata kunci (DESIGN L18 butir 4).
    await tester.enterText(
      find.byKey(const Key('field-kata-kunci')),
      'sate',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('tombol-tambah-kata')));
    await tester.pump();
    expect(find.text('sate'), findsOneWidget, reason: 'kata kunci masuk chip');

    // Nama 27 karakter = jauh di atas batas 20. Field tidak dipotong diam-diam
    // (T19), jadi pesan inline punya alasan untuk muncul.
    await tester.enterText(
      find.byKey(const Key('field-nama-kategori')),
      'Jajan Malam Terlalu Panjang',
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('tombol-simpan-kategori')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Nama kategori maksimal 20 karakter'), findsOneWidget);
    expect(find.text('Simpan Kategori'), findsOneWidget,
        reason: 'sheet tetap terbuka, error inline');

    await expectLater(
      find.byType(GetMaterialApp),
      matchesGoldenFile('goldens/t19_form_kategori_error.png'),
    );
  });

  testWidgets('L12 batas 0 lalu batas > 2 miliar -> pesan inline', (
    tester,
  ) async {
    _abaikanMissingPlugin();

    final userId = (await helper.userDao.sesiAktif())!['id']! as int;
    await helper.anggaranDao.simpanBatas(
      userId: userId,
      kategoriId: 1,
      periodeBulan: '2026-10',
      batasNominal: 450000,
    );
    await helper.transaksiDao.insert({
      'user_id': userId,
      'kategori_id': 1,
      'dompet_id': null,
      'jenis': 'keluar',
      'nominal': 180000,
      'deskripsi': 'nasi padang',
      'tanggal': '2026-10-03T10:00:00',
      'sumber_prediksi': 'manual',
      'confidence': null,
    });

    await _pumpApp(tester);
    await _tungguMuat(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(MonevaBottomNav),
        matching: find.text('Anggaran'),
      ),
    );
    await tester.pump();
    await _tungguMuat(tester);
    expect(find.byType(AnggaranView), findsOneWidget);

    await tester.tap(find.text('Ubah batas'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Batas 0 -> pesan "harus lebih dari 0".
    await tester.enterText(find.byKey(const Key('field-batas')), '0');
    await tester.pump();
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    expect(find.text('Batas harus lebih dari 0'), findsOneWidget);

    // Di atas 2 miliar -> pesan batas atas.
    await tester.enterText(find.byKey(const Key('field-batas')), '2000000001');
    await tester.pump();
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Batas maksimal Rp 2 miliar'), findsOneWidget);

    await expectLater(
      find.byType(GetMaterialApp),
      matchesGoldenFile('goldens/t19_batas_anggaran_error.png'),
    );
  });
}