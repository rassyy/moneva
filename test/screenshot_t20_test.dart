// Screenshot L13b Cadangan Data (DoD T20): layar ekspor + peringatan isi
// file, pratinjau isi file sebelum pilih mode, dan dialog konfirmasi mode
// Ganti yang menyebut jumlah data yang akan hilang.
// Refresh: flutter test --update-goldens test/screenshot_t20_test.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/core/backup/cadangan_berkas.dart';
import 'package:moneva/core/backup/cadangan_service.dart';
import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/utils/password_hash.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/profil/cadangan_controller.dart';
import 'package:moneva/features/profil/cadangan_view.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late DbHelper helper;
late String fileCadangan;

class BerkasPalsu implements LayananBerkasCadangan {
  BerkasPalsu(this.isi);

  final String isi;

  @override
  Future<String?> simpan({required String isi, required String namaFile}) =>
      Future.value(namaFile);

  @override
  Future<String?> pilih() async => isi;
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

Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(500, 1100);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    GetMaterialApp(
      theme: AppTheme.build('teal'),
      initialRoute: AppRoutes.cadangan,
      getPages: appPages,
      initialBinding: AppBinding(),
      defaultTransition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 250),
    ),
  );
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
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

    final uid = await helper.userDao.daftar(
      email: 'rani@kampus.id',
      passwordHash: PasswordHash.hash('rahasia123'),
      nama: 'Rani',
    );
    await helper.userDao.simpanStatus(uid, 'mahasiswa');
    await helper.dompetDao.pastikanDefault(uid, saldoAwal: 1500000);
    await helper.transaksiDao.insert({
      'user_id': uid,
      'kategori_id': 1,
      'dompet_id': 1,
      'jenis': 'keluar',
      'nominal': 25000,
      'deskripsi': 'kopi susu',
      'tanggal': '2026-10-03T09:00:00',
      'sumber_prediksi': 'keyword',
      'confidence': 0.9,
    });
    await helper.transaksiDao.insert({
      'user_id': uid,
      'kategori_id': 2,
      'dompet_id': 1,
      'jenis': 'keluar',
      'nominal': 12000,
      'deskripsi': 'angkot kampus',
      'tanggal': '2026-10-04T08:00:00',
      'sumber_prediksi': 'model',
      'confidence': 0.8,
    });

    fileCadangan = await CadanganService(helper).ekspor(uid);
    Get.put(CadanganController(berkas: BerkasPalsu(fileCadangan)));
  });

  tearDown(() async {
    await helper.close();
    Get.reset();
  });

  testWidgets('T20 layar cadangan + peringatan isi file', (tester) async {
    _abaikanMissingPlugin();
    await _pumpApp(tester);

    expect(find.byType(CadanganView), findsOneWidget);

    await expectLater(
      find.byType(GetMaterialApp),
      matchesGoldenFile('goldens/t20_layar_cadangan.png'),
    );
  });

  testWidgets('T20 pratinjau isi file', (tester) async {
    _abaikanMissingPlugin();
    await _pumpApp(tester);

    await _tap(tester, find.byKey(const Key('tombol-impor-cadangan')));

    expect(find.text('Isi file cadangan'), findsOneWidget);

    await expectLater(
      find.byType(GetMaterialApp),
      matchesGoldenFile('goldens/t20_pratinjau.png'),
    );
  });

  testWidgets('T20 konfirmasi mode Ganti', (tester) async {
    _abaikanMissingPlugin();
    await _pumpApp(tester);

    await _tap(tester, find.byKey(const Key('tombol-impor-cadangan')));
    await _tap(tester, find.byKey(const Key('tombol-mode-ganti')));

    expect(find.text('Ganti semua data di HP?'), findsOneWidget);

    await expectLater(
      find.byType(GetMaterialApp),
      matchesGoldenFile('goldens/t20_konfirmasi_ganti.png'),
    );
  });
}
