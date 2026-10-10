// Screenshot L10 Riwayat + L11 Detail Transaksi (DoD T10): render layar
// berisi data contoh di 500x900 -> PNG di test/goldens.
// Refresh: flutter test --update-goldens test/screenshot_t10_test.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/date/sekarang.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/widgets/app_button.dart';
import 'package:moneva/core/widgets/main_bottom_nav.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/shell/shell_view.dart';
import 'package:moneva/features/transaksi/detail_transaksi_view.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Tanggal tetap buat golden L10/L11 (10 Okt 2026, 14.00 - semua contoh
/// transaksi sudah lewat jam itu). Dulu test ini jalan dengan jam sistem:
/// tanggal absolut di layar ikut hari laptop -> gagal tiap ganti hari,
/// dan dua golden t10 sempat tersimpan dengan epoch beda hari. Pola sama
/// dengan kunci di screenshot_t14_test.dart.
final DateTime _tanggalTetap = DateTime(2026, 10, 10, 14);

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

/// Plugin connectivity_plus ga ada di test host - biar capture ga digagalin.
void _abaikanMissingPlugin() {
  final handlerAsli = FlutterError.onError;
  FlutterError.onError = (detail) {
    if (detail.exception is MissingPluginException) return;
    handlerAsli?.call(detail);
  };
  addTearDown(() => FlutterError.onError = handlerAsli);
}

String _dua(int n) => n.toString().padLeft(2, '0');

String _tanggal(int hari, String jam) {
  final t = sekarang().subtract(Duration(days: hari));
  return '${t.year}-${_dua(t.month)}-${_dua(t.day)}T$jam';
}

Future<void> _isiData() async {
  final uid = (await helper.userDao.sesiAktif())!['id']! as int;
  await helper.dompetDao.insert({
    'user_id': uid,
    'nama': 'Dompet Utama',
    'saldo_awal': 500000,
    'is_default': 1,
  });
  final dompet = (await helper.dompetDao.byUser(uid)).first['id']! as int;

  Future<void> catat({
    required int? kategoriId,
    required String jenis,
    required double nominal,
    required String tanggal,
    required String deskripsi,
    String sumber = 'manual',
    double? confidence,
  }) async {
    await helper.transaksiDao.insert({
      'user_id': uid,
      'kategori_id': kategoriId,
      'dompet_id': dompet,
      'jenis': jenis,
      'nominal': nominal,
      'deskripsi': deskripsi,
      'tanggal': tanggal,
      'sumber_prediksi': sumber,
      'confidence': confidence,
    });
  }

  await catat(
    kategoriId: 1,
    jenis: 'keluar',
    nominal: 45000,
    tanggal: _tanggal(0, '12:30:00'),
    deskripsi: 'nasi padang komplit',
    sumber: 'model',
    confidence: 0.92,
  );
  await catat(
    kategoriId: null,
    jenis: 'masuk',
    nominal: 500000,
    tanggal: _tanggal(0, '09:00:00'),
    deskripsi: 'kiriman bulanan',
  );
  await catat(
    kategoriId: 2,
    jenis: 'keluar',
    nominal: 15000,
    tanggal: _tanggal(1, '08:15:00'),
    deskripsi: 'gojek ke kampus',
    sumber: 'keyword',
    confidence: 1,
  );
  await catat(
    kategoriId: 3,
    jenis: 'keluar',
    nominal: 50000,
    tanggal: _tanggal(3, '19:45:00'),
    deskripsi: 'nonton bioskop',
  );
}

Future<void> _bukaRiwayat(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(MonevaBottomNav),
      matching: find.text('Riwayat'),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    // Kunci jam dulu: data contoh + tanggal di layar harus tetap di 9 Okt
    // 2026 biar golden ga berubah tiap ganti hari (lihat _tanggalTetap).
    kunciTanggal(_tanggalTetap);
    addTearDown(lepasKunciTanggal);
    helper = await DbHelper.open(path: inMemoryDatabasePath);
    Get.put<DbHelper>(helper);
    await helper.userDao.tamu();
  });

  tearDown(() async {
    await helper.close();
    Get.reset();
  });

  testWidgets('L10 riwayat berisi data', (tester) async {
    _abaikanMissingPlugin();
    await _isiData();
    await _pumpApp(tester);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    await _bukaRiwayat(tester);

    expect(find.text('nasi padang komplit'), findsOneWidget);

    await expectLater(
      find.byType(ShellView),
      matchesGoldenFile('goldens/t10_riwayat.png'),
    );
  });

  testWidgets('L11 detail transaksi', (tester) async {
    _abaikanMissingPlugin();
    await _isiData();
    await _pumpApp(tester);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    await _bukaRiwayat(tester);

    await tester.tap(find.text('nasi padang komplit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(DetailTransaksiView), findsOneWidget);

    await expectLater(
      find.byType(DetailTransaksiView),
      matchesGoldenFile('goldens/t11_detail_transaksi.png'),
    );
  });

  testWidgets('L11 dialog konfirmasi hapus', (tester) async {
    _abaikanMissingPlugin();
    await _isiData();
    await _pumpApp(tester);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    await _bukaRiwayat(tester);

    await tester.tap(find.text('nasi padang komplit'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.widgetWithText(AppButton, 'Hapus'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Hapus transaksi ini?'), findsOneWidget);

    await expectLater(
      find.byType(Dialog),
      matchesGoldenFile('goldens/t11_dialog_hapus.png'),
    );
  });
}
