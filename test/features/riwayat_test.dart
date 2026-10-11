// T10 - L10 Riwayat + L11 Detail/Edit/Hapus:
// daftar per hari (label grup + total net), filter chip jenis/kategori,
// search deskripsi, 4 state, tap baris -> L11, Edit -> L09 mode update,
// Hapus -> konfirmasi dialog -> balik L10 (+ Undo), kalkulasi filter/grup.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/connectivity/connectivity_controller.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/state/page_state_controller.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/utils/formatter.dart';
import 'package:moneva/core/widgets/app_button.dart';
import 'package:moneva/core/widgets/main_bottom_nav.dart';
import 'package:moneva/core/widgets/offline_strip.dart';
import 'package:moneva/core/widgets/skeleton.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/riwayat/riwayat_controller.dart';
import 'package:moneva/features/riwayat/riwayat_filter.dart';
import 'package:moneva/features/riwayat/riwayat_view.dart';
import 'package:moneva/features/transaksi/detail_transaksi_controller.dart';
import 'package:moneva/features/transaksi/detail_transaksi_view.dart';
import 'package:moneva/features/transaksi/tambah_transaksi_view.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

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

Future<void> _tungguMuat(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump();
}

/// Tunggu snackbar tampil (antrian GetX) lalu nutup sendiri - biar ticker
/// overlay beres sebelum tes berakhir.
Future<void> _tutupToast(WidgetTester tester) async {
  for (var i = 0; i < 10 && !Get.isSnackbarOpen; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
  for (var i = 0; i < 40 && Get.isSnackbarOpen; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
  await tester.pump();
  expect(Get.isSnackbarOpen, isFalse);
}

Future<int> _userIdSesi() async =>
    (await helper.userDao.sesiAktif())!['id']! as int;

String _dua(int n) => n.toString().padLeft(2, '0');

/// ISO 'YYYY-MM-DDTHH:mm:ss' untuk [hari] dari hari ini (negatif = ke belakang).
String _tanggal(int hari, String jam) {
  final t = DateTime.now().subtract(Duration(days: hari));
  return '${t.year}-${_dua(t.month)}-${_dua(t.day)}T$jam';
}

Future<void> _catat({
  required int? kategoriId,
  required String jenis,
  required double nominal,
  required String tanggal,
  required String deskripsi,
  String sumber = 'manual',
  double? confidence,
  int? dompetId,
}) async {
  await helper.transaksiDao.insert({
    'user_id': await _userIdSesi(),
    'kategori_id': kategoriId,
    'dompet_id': dompetId,
    'jenis': jenis,
    'nominal': nominal,
    'deskripsi': deskripsi,
    'tanggal': tanggal,
    'sumber_prediksi': sumber,
    'confidence': confidence,
  });
}

/// Data contoh: 2 baris hari ini (masuk 500.000 + keluar 25.000), 1 kemarin,
/// 1 tiga hari lalu. Dompet 'Tunai' jadi default.
Future<void> _isiData() async {
  final uid = await _userIdSesi();
  await helper.dompetDao.insert({
    'user_id': uid,
    'nama': 'Tunai',
    'saldo_awal': 0,
    'is_default': 1,
  });
  final dompet = (await helper.dompetDao.byUser(uid)).first['id']! as int;

  await _catat(
    kategoriId: 1,
    jenis: 'keluar',
    nominal: 25000,
    tanggal: _tanggal(0, '10:30:00'),
    deskripsi: 'nasi padang',
    sumber: 'model',
    confidence: 0.92,
    dompetId: dompet,
  );
  await _catat(
    kategoriId: null,
    jenis: 'masuk',
    nominal: 500000,
    tanggal: _tanggal(0, '09:00:00'),
    deskripsi: 'kiriman bulanan',
    dompetId: dompet,
  );
  await _catat(
    kategoriId: 2,
    jenis: 'keluar',
    nominal: 15000,
    tanggal: _tanggal(1, '08:15:00'),
    deskripsi: 'gojek kampus',
    sumber: 'keyword',
    confidence: 1,
    dompetId: dompet,
  );
  await _catat(
    kategoriId: 3,
    jenis: 'keluar',
    nominal: 50000,
    tanggal: _tanggal(3, '19:45:00'),
    deskripsi: 'nonton bioskop',
    dompetId: dompet,
  );
}

/// Buka tab Riwayat lewat bottom nav (alur asli user).
Future<void> _bukaRiwayat(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(MonevaBottomNav),
      matching: find.text('Riwayat'),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  expect(find.byType(RiwayatView), findsOneWidget);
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

  group('kalkulasi filter + grup harian', () {
    final baris = <Map<String, Object?>>[
      {
        'id': 1,
        'jenis': 'keluar',
        'nominal': 25000,
        'deskripsi': 'nasi padang',
        'kategori_id': 1,
        'kategori_nama': 'Makanan & Minuman',
        'tanggal': _tanggal(0, '10:30:00'),
      },
      {
        'id': 2,
        'jenis': 'masuk',
        'nominal': 500000,
        'deskripsi': 'kiriman bulanan',
        'kategori_id': null,
        'kategori_nama': null,
        'tanggal': _tanggal(0, '09:00:00'),
      },
      {
        'id': 3,
        'jenis': 'keluar',
        'nominal': 15000,
        'deskripsi': 'gojek kampus',
        'kategori_id': 2,
        'kategori_nama': 'Transportasi',
        'tanggal': _tanggal(1, '08:15:00'),
      },
    ];

    test('filter jenis, kategori, dan search deskripsi/nama kategori', () {
      expect(terapkanFilter(baris, const FilterRiwayat()), hasLength(3));

      expect(
        terapkanFilter(baris, const FilterRiwayat(jenis: 'masuk'))
            .map((b) => b['id']),
        [2],
      );
      expect(
        terapkanFilter(baris, const FilterRiwayat(jenis: 'keluar'))
            .map((b) => b['id']),
        [1, 3],
      );
      expect(
        terapkanFilter(baris, const FilterRiwayat(kategoriId: 2))
            .map((b) => b['id']),
        [3],
      );
      expect(
        terapkanFilter(baris, const FilterRiwayat(kata: 'GOJEK'))
            .map((b) => b['id']),
        [3],
        reason: 'search case-insensitive di deskripsi',
      );
      expect(
        terapkanFilter(baris, const FilterRiwayat(kata: 'transportasi'))
            .map((b) => b['id']),
        [3],
        reason: 'search juga di nama kategori',
      );
      expect(terapkanFilter(baris, const FilterRiwayat(kata: 'zzz')), isEmpty);
      expect(const FilterRiwayat(kata: 'x').aktif, isTrue);
      expect(const FilterRiwayat().aktif, isFalse);
    });

    test('filter hari ini: hanya baris hari kalender ini, gabung jenis', () {
      expect(
        terapkanFilter(baris, const FilterRiwayat(hariIni: true))
            .map((b) => b['id']),
        [1, 2],
        reason: 'baris kemarin (id 3) dikeluarkan',
      );
      expect(const FilterRiwayat(hariIni: true).aktif, isTrue);
      expect(
        terapkanFilter(
          baris,
          const FilterRiwayat(hariIni: true, jenis: 'masuk'),
        ).map((b) => b['id']),
        [2],
        reason: 'filter hari ini + jenis berlaku bersamaan',
      );
    });

    test('filter dompet: hanya baris dompet terpilih, gabung hari ini', () {
      final denganDompet = <Map<String, Object?>>[
        for (final b in baris) {...b, 'dompet_id': 1},
        {
          'id': 4,
          'jenis': 'keluar',
          'nominal': 10000,
          'deskripsi': 'parkir',
          'kategori_id': 2,
          'kategori_nama': 'Transportasi',
          'tanggal': _tanggal(0, '11:00:00'),
          'dompet_id': 2,
        },
      ];

      expect(
        terapkanFilter(denganDompet, const FilterRiwayat(dompetId: 1))
            .map((b) => b['id']),
        [1, 2, 3],
      );
      expect(
        terapkanFilter(denganDompet, const FilterRiwayat(dompetId: 2))
            .map((b) => b['id']),
        [4],
      );
      expect(
        terapkanFilter(
          denganDompet,
          const FilterRiwayat(dompetId: 2, hariIni: true),
        ).map((b) => b['id']),
        [4],
        reason: 'dompet + hari ini digabung',
      );
      expect(const FilterRiwayat(dompetId: 2).aktif, isTrue);
    });

    test('kelompokPerHari: label hari + total net per grup', () {
      final grup = kelompokPerHari(baris);

      expect(grup, hasLength(2));
      expect(grup.first.label, 'Hari Ini');
      expect(grup.first.baris.map((b) => b['id']), [1, 2]);
      expect(grup.first.total, 475000, reason: '500.000 masuk - 25.000');
      expect(grup.last.label, 'Kemarin');
      expect(grup.last.total, -15000);
    });

    test('labelGrupTanggal: Hari Ini / Kemarin / tanggal panjang', () {
      expect(labelGrupTanggal(_tanggal(0, '10:00:00')), 'Hari Ini');
      expect(labelGrupTanggal(_tanggal(1, '10:00:00')), 'Kemarin');
      expect(labelGrupTanggal('2025-10-12T10:00:00'), '12 Oktober 2025');
      expect(labelGrupTanggal('bukan-tanggal'), '');
    });
  });

  group('state L10', () {
    testWidgets('loading: skeleton 6 baris, lalu daftar siap', (tester) async {
      await _isiData();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaRiwayat(tester);

      // DB in-memory langsung selesai - status dimanual biar skeleton
      // barisnya kebukti (DESIGN L10 butir state loading).
      final c = Get.find<RiwayatController>();
      c.status.value = PageStatus.loading;
      await tester.pump();

      final skeleton = find.descendant(
        of: find.byType(RiwayatView),
        matching: find.byType(SkeletonRow),
      );
      expect(skeleton, findsNWidgets(6));
      expect(find.text('nasi padang'), findsNothing);

      c.status.value = PageStatus.siap;
      await tester.pump();
      expect(find.text('nasi padang'), findsOneWidget);
    });

    testWidgets('kosong: belum ada transaksi + aksi Tambah -> L09', (
      tester,
    ) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaRiwayat(tester);

      expect(find.text('Belum ada transaksi'), findsOneWidget);

      await tester.tap(find.text('Tambah'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(TambahTransaksiView), findsOneWidget);
    });

    testWidgets('error: DB tak terdaftar + Coba lagi', (tester) async {
      Get.delete<DbHelper>();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaRiwayat(tester);

      expect(find.text('Data belum bisa dimuat'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
    });

    testWidgets('offline: strip di bawah header', (tester) async {
      await _isiData();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaRiwayat(tester);

      final strip = find.descendant(
        of: find.byType(RiwayatView),
        matching: find.byType(OfflineStrip),
      );
      expect(strip, findsNothing);

      Get.find<ConnectivityController>().offline.value = true;
      await tester.pump();

      expect(strip, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(RiwayatView),
          matching: find.text('Lagi offline, data nyusul.'),
        ),
        findsOneWidget,
      );
    });
  });

  group('daftar + filter L10', () {
    testWidgets('daftar per hari: label grup, total net, baris urut', (
      tester,
    ) async {
      await _isiData();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaRiwayat(tester);

      expect(find.text('Hari Ini'), findsOneWidget);
      expect(find.text('Kemarin'), findsOneWidget);
      expect(
        find.text(tanggalPanjang(_tanggal(3, '19:45:00'))),
        findsOneWidget,
      );

      expect(find.text('nasi padang'), findsOneWidget);
      expect(find.text('kiriman bulanan'), findsOneWidget);
      expect(find.text('gojek kampus'), findsOneWidget);
      expect(find.text('nonton bioskop'), findsOneWidget);

      expect(
        find.text('+Rp 475.000'),
        findsOneWidget,
        reason: 'total net hari ini (L10 butir 6)',
      );
      expect(
        find.text('-Rp 15.000'),
        findsNWidgets(2),
        reason: 'total grup Kemarin + nominal baris gojek kampus',
      );
      expect(find.text('Tunai'), findsWidgets, reason: 'chip nama dompet');
    });

    testWidgets('chip jenis Semua/Masuk/Keluar ngefilter daftar', (
      tester,
    ) async {
      await _isiData();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaRiwayat(tester);

      await tester.tap(find.text('Masuk'));
      await tester.pump();

      expect(find.text('kiriman bulanan'), findsOneWidget);
      expect(find.text('nasi padang'), findsNothing);
      expect(find.text('gojek kampus'), findsNothing);

      await tester.tap(find.text('Keluar'));
      await tester.pump();

      expect(find.text('kiriman bulanan'), findsNothing);
      expect(find.text('nasi padang'), findsOneWidget);
      expect(find.text('gojek kampus'), findsOneWidget);
      expect(find.text('nonton bioskop'), findsOneWidget);

      await tester.tap(find.text('Semua'));
      await tester.pump();
      expect(find.text('kiriman bulanan'), findsOneWidget);
    });

    testWidgets('chip Hari ini: hanya transaksi hari ini, tap lagi lepas', (
      tester,
    ) async {
      await _isiData();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaRiwayat(tester);

      await tester.tap(find.text('Hari ini'));
      await tester.pump();

      expect(find.text('nasi padang'), findsOneWidget);
      expect(find.text('kiriman bulanan'), findsOneWidget);
      expect(find.text('gojek kampus'), findsNothing);
      expect(find.text('nonton bioskop'), findsNothing);
      expect(find.text('Kemarin'), findsNothing, reason: 'grup kemarin hilang');

      await tester.tap(find.text('Hari ini'));
      await tester.pump();
      expect(find.text('gojek kampus'), findsOneWidget, reason: 'lepas filter');
    });

    testWidgets('chip Semua dompet: sheet dompet ngefilter + kombinasi', (
      tester,
    ) async {
      await _isiData();
      final uid = await _userIdSesi();
      final duitElektronik = await helper.dompetDao.insert({
        'user_id': uid,
        'nama': 'Duit Elektronik',
        'saldo_awal': 0,
        'is_default': 0,
      });
      await _catat(
        kategoriId: 1,
        jenis: 'keluar',
        nominal: 10000,
        tanggal: _tanggal(0, '11:00:00'),
        deskripsi: 'parkir motor',
        dompetId: duitElektronik,
      );

      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaRiwayat(tester);

      expect(find.text('parkir motor'), findsOneWidget);

      Future<void> pilihDompet(String nama) async {
        final baris = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text(nama),
        );
        await tester.tap(find.byKey(const Key('chip-dompet')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Filter Dompet'), findsOneWidget);
        await tester.tap(baris);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
      }

      await pilihDompet('Duit Elektronik');

      expect(find.text('parkir motor'), findsOneWidget);
      expect(find.text('nasi padang'), findsNothing);
      expect(find.text('kiriman bulanan'), findsNothing);

      // Kombinasi filter: chip "Hari ini" menyaring bersama dompet.
      await tester.tap(find.text('Hari ini'));
      await tester.pump();
      expect(find.text('parkir motor'), findsOneWidget);

      // Lepas dompet lewat sheet; filter hari ini tetap aktif.
      await pilihDompet('Semua dompet');
      expect(find.text('nasi padang'), findsOneWidget);
      expect(find.text('parkir motor'), findsOneWidget);
      expect(
        find.text('gojek kampus'),
        findsNothing,
        reason: 'filter hari ini masih aktif setelah dompet dilepas',
      );
    });

    testWidgets('filter kategori lewat ikon filter + chip reset', (
      tester,
    ) async {
      await _isiData();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaRiwayat(tester);

      await tester.tap(find.byTooltip('Filter kategori'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Filter Kategori'), findsOneWidget);
      await tester.tap(find.text('Transportasi'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('gojek kampus'), findsOneWidget);
      expect(find.text('nasi padang'), findsNothing);
      expect(find.text('Transportasi'), findsWidgets, reason: 'chip aktif');

      // Chip kategori aktif -> ketuk buat lepas filter.
      await tester.tap(find.text('Transportasi').last);
      await tester.pump();

      expect(find.text('nasi padang'), findsOneWidget);
      expect(find.text('gojek kampus'), findsOneWidget);
    });

    testWidgets('search deskripsi + empty kalau filter ga cocok', (
      tester,
    ) async {
      await _isiData();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaRiwayat(tester);

      await tester.enterText(find.byKey(const Key('field-cari')), 'gojek');
      await tester.pump();

      expect(find.text('gojek kampus'), findsOneWidget);
      expect(find.text('nasi padang'), findsNothing);

      await tester.enterText(find.byKey(const Key('field-cari')), 'zzz');
      await tester.pump();

      expect(find.text('Tidak ada transaksi yang cocok'), findsOneWidget);
      expect(find.text('Hapus filter'), findsOneWidget);

      await tester.tap(find.text('Hapus filter'));
      await tester.pump();

      expect(find.text('nasi padang'), findsOneWidget);
      expect(find.text('gojek kampus'), findsOneWidget);
      expect(find.text('Belum ada transaksi'), findsNothing);
    });
  });

  group('L11 detail / edit / hapus', () {
    testWidgets('tap baris -> L11 lengkap (kategori, prediksi, dompet)', (
      tester,
    ) async {
      await _isiData();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaRiwayat(tester);

      await tester.tap(find.text('nasi padang'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(DetailTransaksiView), findsOneWidget);
      expect(find.text('Detail Transaksi'), findsOneWidget);
      expect(find.text('Keluar'), findsOneWidget);
      expect(find.text('Rp 25.000'), findsOneWidget);
      expect(find.text('Makanan & Minuman'), findsOneWidget);
      expect(
        find.text('dianalisis otomatis (92%)'),
        findsOneWidget,
        reason: 'sumber_prediksi model ikut ditulis di L11',
      );
      expect(find.text('nasi padang'), findsOneWidget, reason: 'deskripsi');
      expect(find.text(tanggalPendek(_tanggal(0, '10:30:00'))), findsOneWidget);
      expect(find.text('Tunai'), findsOneWidget, reason: 'dompet');
      expect(find.text('Edit Transaksi'), findsOneWidget);
      expect(find.text('Hapus'), findsOneWidget);
    });

    testWidgets('Edit -> L09 mode update, simpan balik ke L11 + ke-refresh', (
      tester,
    ) async {
      await _isiData();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaRiwayat(tester);

      await tester.tap(find.text('nasi padang'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('Edit Transaksi'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(TambahTransaksiView), findsOneWidget);
      expect(
        find.text('25.000'),
        findsOneWidget,
        reason: 'form keisi dari baris (mode update)',
      );
      expect(find.text('nasi padang'), findsOneWidget, reason: 'deskripsi');

      await tester.enterText(find.byKey(const Key('field-nominal')), '30000');
      await tester.pump();
      await tester.tap(find.text('Simpan'));
      await tester.pump();
      await _tungguMuat(tester);
      await _tutupToast(tester);

      expect(find.byType(TambahTransaksiView), findsNothing);
      expect(find.byType(DetailTransaksiView), findsOneWidget);
      expect(find.text('Rp 30.000'), findsOneWidget, reason: 'L11 ke-refresh');
      expect(find.text('dianalisis otomatis (92%)'), findsOneWidget);

      final rows = await helper.transaksiDao.byUser(await _userIdSesi());
      expect(rows, hasLength(4), reason: 'update, bukan insert baru');
      expect(rows.firstWhere((r) => r['id'] == 1)['nominal'], 30000);
      expect(
        rows.firstWhere((r) => r['id'] == 1)['sumber_prediksi'],
        'model',
        reason: 'sumber_prediksi ikut ke-update',
      );
    });

    testWidgets('Hapus: konfirmasi dialog -> balik L10, baris hilang, Undo', (
      tester,
    ) async {
      await _isiData();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaRiwayat(tester);

      await tester.tap(find.text('gojek kampus'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(DetailTransaksiView), findsOneWidget);

      await tester.tap(find.widgetWithText(AppButton, 'Hapus'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Dialog, bukan snackbar langsung (kartu task T10).
      expect(find.text('Hapus transaksi ini?'), findsOneWidget);
      expect(find.text('Tindakan tidak bisa dibatalkan.'), findsOneWidget);

      // Batal -> batalin hapus.
      await tester.tap(find.widgetWithText(TextButton, 'Batal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(DetailTransaksiView), findsOneWidget);
      expect(await helper.transaksiDao.count(), 4);

      // Konfirmasi Hapus.
      await tester.tap(find.widgetWithText(AppButton, 'Hapus'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.widgetWithText(TextButton, 'Hapus'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(DetailTransaksiView), findsNothing, reason: 'balik L10');
      expect(find.byType(RiwayatView), findsOneWidget);
      expect(find.text('gojek kampus'), findsNothing);
      expect(await helper.transaksiDao.count(), 3);

      // Toast hapus + aksi Undo (5.15).
      expect(Get.isSnackbarOpen, isTrue);
      expect(find.text('Transaksi dihapus'), findsOneWidget);
      expect(find.text('Urungkan'), findsOneWidget);

      await tester.tap(find.text('Urungkan'));
      await tester.pump();
      await _tungguMuat(tester);
      await _tutupToast(tester);

      expect(await helper.transaksiDao.count(), 4, reason: 'undo balikin baris');
      expect(find.text('gojek kampus'), findsOneWidget);
    });

    testWidgets('state L11: loading skeleton, kosong, error, offline', (
      tester,
    ) async {
      await _isiData();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaRiwayat(tester);

      await tester.tap(find.text('nasi padang'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final c = Get.find<DetailController>();
      c.status.value = PageStatus.loading;
      await tester.pump();
      expect(
        find.descendant(
          of: find.byType(DetailTransaksiView),
          matching: find.byType(SkeletonRow),
        ),
        findsNWidgets(2),
      );
      expect(find.text('Rp 25.000'), findsNothing);

      final strip = find.descendant(
        of: find.byType(DetailTransaksiView),
        matching: find.byType(OfflineStrip),
      );
      Get.find<ConnectivityController>().offline.value = true;
      await tester.pump();
      expect(strip, findsOneWidget);
      Get.find<ConnectivityController>().offline.value = false;
      await tester.pump();

      // Kosong: id ga ada.
      c.status.value = PageStatus.kosong;
      await tester.pump();
      expect(find.text('Transaksi tidak ditemukan'), findsOneWidget);
      expect(find.text('Kembali'), findsOneWidget);

      await tester.tap(find.text('Kembali'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(DetailTransaksiView), findsNothing);
    });
  });
}
