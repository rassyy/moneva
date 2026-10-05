// Screenshot L18 Kelola Kategori (DoD T16): daftar dua grup (9 kategori bawaan
// + kategori custom) dan sheet form kategori custom.
// Refresh: flutter test --update-goldens test/screenshot_t16_test.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/data/database/db_helper.dart';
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

/// Plugin connectivity_plus ga ada di test host - biar capture ga digagalin.
void _abaikanMissingPlugin() {
  final handlerAsli = FlutterError.onError;
  FlutterError.onError = (detail) {
    if (detail.exception is MissingPluginException) return;
    handlerAsli?.call(detail);
  };
  addTearDown(() => FlutterError.onError = handlerAsli);
}

Future<void> _bukaKategori(WidgetTester tester) async {
  Get.toNamed<void>(AppRoutes.kelolaKategori);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump();
}

/// 3 kategori custom: satu disembunyikan dari picker, dua tampil dengan chip
/// kata kunci.
Future<void> _isiDataContoh() async {
  final userId = (await helper.userDao.sesiAktif())!['id']! as int;

  Future<int> kategori({
    required String nama,
    required String warna,
    required String iconKey,
    required String kataKunci,
    bool isHidden = false,
  }) =>
      helper.kategoriDao.insert({
        'user_id': userId,
        'nama': nama,
        'warna': warna,
        'icon_key': iconKey,
        'kata_kunci': kataKunci,
        'is_bawaan': 0,
        'is_hidden': isHidden ? 1 : 0,
      });

  await kategori(
    nama: 'Kopi',
    warna: '#F59E0B',
    iconKey: 'kopi',
    kataKunci: 'kopi,coffee,espresso',
  );
  final skincare = await kategori(
    nama: 'Skincare',
    warna: '#EC4899',
    iconKey: 'kosmetik',
    kataKunci: 'serum,toner,sunscreen',
  );
  await kategori(
    nama: 'Kos Kosan',
    warna: '#14B8A6',
    iconKey: 'tag',
    kataKunci: 'sewa,kos',
    isHidden: true,
  );

  await helper.transaksiDao.insert({
    'user_id': userId,
    'kategori_id': skincare,
    'dompet_id': null,
    'jenis': 'keluar',
    'nominal': 185000,
    'deskripsi': 'beli serum',
    'tanggal': '2026-10-03T10:00:00',
    'sumber_prediksi': 'keyword',
    'confidence': 1.0,
  });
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

  testWidgets('L18 daftar kategori', (tester) async {
    _abaikanMissingPlugin();
    await _isiDataContoh();

    await _pumpApp(tester);
    await _bukaKategori(tester);

    expect(find.byType(KategoriView), findsOneWidget);
    expect(find.text('Kategori bawaan'), findsOneWidget);
    expect(find.text('3 dari 20 kategori kustom'), findsOneWidget);

    await expectLater(
      find.byType(GetMaterialApp),
      matchesGoldenFile('goldens/t16_daftar_kategori.png'),
    );
  });

  testWidgets('L18 sheet form kategori custom', (tester) async {
    _abaikanMissingPlugin();
    await _isiDataContoh();

    await _pumpApp(tester);
    await _bukaKategori(tester);

    await tester.tap(find.byKey(const Key('tombol-tambah-kategori')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Isi sebagian supaya ikon terpilih + kata kunci kelihatan di screenshot.
    await tester.enterText(
      find.byKey(const Key('field-nama-kategori')),
      'Jajan',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('ikon-kopi')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('warna-#F97316')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('field-kata-kunci')),
      'Sj crea',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('tombol-tambah-kata')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('field-kata-kunci')),
      'sate ayam',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('tombol-tambah-kata')));
    await tester.pump();

    expect(find.text('sj crea'), findsOneWidget);
    expect(find.text('sate ayam'), findsOneWidget);

    await expectLater(
      find.byType(GetMaterialApp),
      matchesGoldenFile('goldens/t16_form_kategori.png'),
    );
  });
}