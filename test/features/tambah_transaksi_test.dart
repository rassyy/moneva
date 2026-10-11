// T09 - L09 Tambah Transaksi:
// validasi nominal/kategori (error inline), format rupiah live, tanggal +
// dompet default is_default=1, toggle Keluar/Masuk, debounce 500ms ->
// AiService.kategorikan + label "AI: {kategori} ({confidence}%)",
// sumber_prediksi + confidence ikut ke t_transaksi, 4 state, simpan ->
// balik ke L08 + refresh.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/ai/ai_service.dart';
import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/connectivity/connectivity_controller.dart';
import 'package:moneva/core/date/sekarang.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/state/page_state_controller.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/utils/formatter.dart';
import 'package:moneva/core/widgets/app_chip.dart';
import 'package:moneva/core/widgets/offline_strip.dart';
import 'package:moneva/core/widgets/skeleton.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/transaksi/tambah_transaksi_controller.dart';
import 'package:moneva/features/transaksi/tambah_transaksi_view.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late DbHelper helper;

/// Layar ukuran HP (500x900) - konten form L09 muat tanpa scroll, sama
/// seperti tampilan di emulator. (Font tes memakai metrik 1em/karakter,
/// jadi lebarnya dikasih margin biar ga overflow palsu.)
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

/// Tutup toast "Tersimpan" sebelum tes berakhir (biar ticker overlay beres).
/// GetX antriin snackbar + animasi masuk/keluar, jadi di-pump sampai 5 detik.
Future<void> _tutupToast(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
  await tester.pump();
  await tester.pump();
  expect(Get.isSnackbarOpen, isFalse);
}

Future<int> _userIdSesi() async =>
    (await helper.userDao.sesiAktif())!['id']! as int;

/// Buka L09 lewat FAB L08 (alur asli user).
Future<void> _bukaL09(WidgetTester tester) async {
  await tester.tap(find.byType(FloatingActionButton));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  expect(find.byType(TambahTransaksiView), findsOneWidget);
}

Future<List<Map<String, Object?>>> _semuaTransaksi() async =>
    helper.transaksiDao.byUser(await _userIdSesi());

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

  group('validasi + kalkulasi kolom', () {
    test('nominal <= 0, deskripsi & kategori kosong -> error inline', () {
      final c = TambahTransaksiController();

      expect(c.validasi(), isFalse);
      expect(c.errorNominal.value, 'Nominal harus lebih dari 0');
      expect(c.errorDeskripsi.value, 'Deskripsi wajib diisi');
      expect(c.errorKategori.value, 'Kategori wajib dipilih');

      c.ubahNominal('15000');
      expect(c.nominal.text, '15.000', reason: 'format titik ribuan live');
      expect(c.validasi(), isFalse, reason: 'deskripsi + kategori masih kosong');
      expect(c.errorNominal.value, isNull);
      expect(c.errorDeskripsi.value, 'Deskripsi wajib diisi');

      c.deskripsi.text = 'nasi padang';
      c.pilihKategori(1);
      expect(c.validasi(), isTrue);
      expect(c.errorDeskripsi.value, isNull);
      expect(c.errorKategori.value, isNull);

      c.ubahNominal('0');
      expect(c.nominal.text, '0');
      expect(c.validasi(), isFalse);
      expect(c.errorNominal.value, 'Nominal harus lebih dari 0');

      c.onClose();
    });

    test('T19: batas atas nominal 2 miliar diteolak inline', () {
      final c = TambahTransaksiController();
      c.deskripsi.text = 'nasi padang';
      c.pilihKategori(1);

      c.ubahNominal('2000000000');
      expect(c.validasi(), isTrue, reason: 'tepat 2 miliar sah');

      c.ubahNominal('2000000001');
      expect(c.validasi(), isFalse);
      expect(c.errorNominal.value, 'Nominal maksimal Rp 2 miliar');

      c.ubahNominal('99999999999');
      expect(c.validasi(), isFalse, reason: 'jauh di atas batas tetap ditolak');
      expect(c.errorNominal.value, 'Nominal maksimal Rp 2 miliar');

      c.onClose();
    });

    test('T19: deskripsi terlalu panjang ditolak (batas 60)', () {
      final c = TambahTransaksiController();
      c.ubahNominal('15000');
      c.pilihKategori(1);

      c.deskripsi.text = 'a' * 60;
      expect(c.validasi(), isTrue, reason: 'tepat 60 karakter sah');

      c.deskripsi.text = 'a' * 61;
      expect(c.validasi(), isFalse);
      expect(c.errorDeskripsi.value, 'Deskripsi maksimal 60 karakter');

      c.onClose();
    });

    test('T19: tanggal masa depan ditolak, hari ini sah', () {
      kunciTanggal(DateTime(2026, 10, 5, 14, 0));
      addTearDown(lepasKunciTanggal);

      final c = TambahTransaksiController();
      c.ubahNominal('15000');
      c.deskripsi.text = 'nasi padang';
      c.pilihKategori(1);

      c.tanggal.value = DateTime(2026, 10, 5, 23, 0);
      expect(c.validasi(), isTrue, reason: 'nanti malam ini masih hari ini');

      c.tanggal.value = DateTime(2026, 10, 6);
      expect(c.validasi(), isFalse);
      expect(c.errorTanggal.value, 'Tanggal tidak boleh di masa depan');

      c.tanggal.value = DateTime(2026, 10, 4);
      expect(c.validasi(), isTrue, reason: 'kemarin sah');

      c.onClose();
    });

    test('kata_kunci t_kategori dipisah koma -> lowercase per kategori', () {
      final peta = petaKataKunci([
        {'id': 1, 'kata_kunci': ' Grab,  gopay ,GOJEK'},
        {'id': 2, 'kata_kunci': ''},
        {'id': 3, 'kata_kunci': null},
        {'id': 4, 'kata_kunci': 'kos, indekos,'},
      ]);

      expect(peta.keys, ['1', '4']);
      expect(peta['1'], ['grab', 'gopay', 'gojek']);
      expect(peta['4'], ['kos', 'indekos']);
    });

    test('pilihan manual buang label AI + sumber balik ke manual', () {
      final c = TambahTransaksiController();
      c.labelAi.value = 'AI: Makanan & Minuman (92%)';
      c.sumberPrediksi = 'model';
      c.confidence = 0.92;

      c.pilihKategori(3);

      expect(c.kategoriId.value, 3);
      expect(c.labelAi.value, isNull);
      expect(c.sumberPrediksi, 'manual');
      expect(c.confidence, isNull);

      c.onClose();
    });
  });

  group('state L09', () {
    testWidgets('loading: skeleton form, lalu form siap', (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaL09(tester);

      // DB in-memory langsung selesai, jadi status dimanual biar render
      // skeleton-nya kebukti (DESIGN 5.14).
      final c = Get.find<TambahTransaksiController>();
      c.status.value = PageStatus.loading;
      await tester.pump();
      expect(
        find.descendant(
          of: find.byType(TambahTransaksiView),
          matching: find.byType(SkeletonBox),
        ),
        findsWidgets,
      );
      expect(find.text('Simpan'), findsNothing);

      c.status.value = PageStatus.siap;
      await tester.pump();

      expect(find.text('Keluar'), findsOneWidget);
      expect(find.text('Masuk'), findsOneWidget);
      expect(find.text('Makanan & Minuman'), findsOneWidget);
      expect(find.text('Simpan'), findsOneWidget);
    });

    testWidgets('kosong: kategori & dompet belum ada + aksi Coba lagi', (
      tester,
    ) async {
      await helper.db.delete('t_kategori');
      // Seed "Dompet Utama" kini jalan otomatis waktu shell/L13 load
      // (ProfilController.ambilData, fix B1) - wipe biar tes ini tetap
      // menguji state kosong L09: DB benar-benar tanpa kategori + dompet.
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await helper.db.delete('t_dompet');
      await _bukaL09(tester);
      expect(find.text('Kategori & dompet belum ada'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(find.text('Simpan'), findsNothing);

    });

    // T21 regresi alur 1: di instal baru belum ada baris t_dompet, padahal
    // L09 dipakai duluan buat catat transaksi pertama - pemilih DOMPET tampil
    // "Pilih dompet" tanpa isi dan transaksi tersimpan tanpa dompet. Kini seed
    // jalan dari ProfilController.ambilData (fix B1); keduanya tetap wajib.
    testWidgets('app fresh: L09 langsung punya dompet default', (
      tester,
    ) async {
      expect(await helper.dompetDao.byUser(await _userIdSesi()), isEmpty);

      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaL09(tester);

      expect(find.text('Pilih dompet'), findsNothing);
      expect(
        Get.find<TambahTransaksiController>().dompetId.value,
        isNotNull,
        reason: 'dompet default otomatis terpilih',
      );

      final dompet = await helper.dompetDao.byUser(await _userIdSesi());
      expect(dompet, hasLength(1));
      expect(dompet.first['nama'], 'Dompet Utama');
      expect(dompet.first['is_default'], 1);
    });

    testWidgets('error: DB tak terdaftar + Coba lagi', (tester) async {
      Get.delete<DbHelper>();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaL09(tester);

      expect(find.text('Data belum bisa dimuat'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(find.text('Simpan'), findsNothing);
    });

    testWidgets('offline: strip di bawah top bar L09', (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaL09(tester);

      final strip = find.descendant(
        of: find.byType(TambahTransaksiView),
        matching: find.byType(OfflineStrip),
      );
      expect(strip, findsNothing);

      Get.find<ConnectivityController>().offline.value = true;
      await tester.pump();

      expect(strip, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(TambahTransaksiView),
          matching: find.text('Lagi offline, data nyusul.'),
        ),
        findsOneWidget,
      );
    });
  });

  group('form + simpan', () {
    testWidgets('simpan kosong -> error inline, tetap di L09, DB kosong', (
      tester,
    ) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaL09(tester);

      await tester.tap(find.text('Simpan'));
      await tester.pump();

      expect(find.text('Nominal harus lebih dari 0'), findsOneWidget);
      expect(find.text('Deskripsi wajib diisi'), findsOneWidget);
      expect(find.text('Kategori wajib dipilih'), findsOneWidget);
      expect(find.byType(TambahTransaksiView), findsOneWidget);
      expect(await _semuaTransaksi(), isEmpty);
    });

    testWidgets('dompet default is_default=1, tanggal hari ini, jenis toggle', (
      tester,
    ) async {
      final uid = await _userIdSesi();
      await helper.dompetDao.insert({
        'user_id': uid,
        'nama': 'Dompet Biasa',
        'saldo_awal': 0,
        'is_default': 0,
      });
      await helper.dompetDao.insert({
        'user_id': uid,
        'nama': 'Dompet Utama',
        'saldo_awal': 500000,
        'is_default': 1,
      });

      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaL09(tester);

      expect(find.text('Dompet Utama'), findsOneWidget, reason: 'is_default=1');
      expect(
        find.text('Hari ini, ${tanggalPendek(isoTanpaZona(DateTime.now()))}'),
        findsOneWidget,
        reason: 'tanggal default hari ini',
      );

      final nominal = tester.widget<TextField>(
        find.byKey(const Key('field-nominal')),
      );
      expect(nominal.keyboardType, TextInputType.number);

      await tester.enterText(find.byKey(const Key('field-nominal')), '25000');
      await tester.pump();
      expect(find.text('25.000'), findsOneWidget, reason: 'format live');

      await tester.tap(find.text('Masuk'));
      await tester.pump();
      await tester.tap(find.text('Kuliah'));
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('field-deskripsi')),
        'kiriman bulanan',
      );
      await tester.pump();

      await tester.tap(find.text('Simpan'));
      await tester.pump();
      await _tungguMuat(tester);
      await _tutupToast(tester);

      final rows = await _semuaTransaksi();
      expect(rows, hasLength(1));
      expect(rows.first['jenis'], 'masuk');
      expect(rows.first['nominal'], 25000);
      expect(rows.first['kategori_id'], 5, reason: 'Kuliah');
      expect(rows.first['sumber_prediksi'], 'manual');
      expect(rows.first['confidence'], isNull);
      expect(rows.first['deskripsi'], 'kiriman bulanan');
      expect(
        rows.first['tanggal'],
        startsWith(isoTanpaZona(DateTime.now()).substring(0, 10)),
      );
    });

    testWidgets(
      'debounce 500ms -> chip AI terpilih + label confidence, simpan '
      'sumber_prediksi=model, balik L08 + refresh',
      (tester) async {
        final uid = await _userIdSesi();
        await helper.dompetDao.insert({
          'user_id': uid,
          'nama': 'Tunai',
          'saldo_awal': 0,
          'is_default': 1,
        });

        await _pumpApp(tester);
        await _tungguMuat(tester);
        await _bukaL09(tester);

        final c = Get.find<TambahTransaksiController>();
        var dipanggil = 0;
        c.kategorikanUji = (teks, peta) {
          dipanggil++;
          return const HasilKategorisasi(
            kategoriLabel: 'Makanan & Minuman',
            confidence: 0.92,
            sumber: 'model',
          );
        };

        await tester.enterText(
          find.byKey(const Key('field-deskripsi')),
          'nasi padang',
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(dipanggil, 0, reason: 'belum 500ms');
        expect(find.text('Menganalisis...'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();

        expect(dipanggil, 1);
        expect(find.text('Menganalisis...'), findsNothing);
        expect(
          find.text('AI: Makanan & Minuman (92%)'),
          findsOneWidget,
          reason: 'label prediksi (DESIGN L09 butir 5)',
        );

        final chip = tester
            .widgetList<AppChip>(find.byType(AppChip))
            .firstWhere((e) => e.label == 'Makanan & Minuman');
        expect(chip.variant, AppChipVariant.selected);

        await tester.enterText(find.byKey(const Key('field-nominal')), '45000');
        await tester.pump();

        await tester.tap(find.text('Simpan'));
        await tester.pump();
        await _tungguMuat(tester);
        await _tutupToast(tester);

        final rows = await _semuaTransaksi();
        expect(rows, hasLength(1));
        expect(rows.first['nominal'], 45000);
        expect(rows.first['kategori_id'], 1);
        expect(rows.first['sumber_prediksi'], 'model', reason: 'wajib L17');
        expect(rows.first['confidence'], closeTo(0.92, 0.0001));
        expect(rows.first['dompet_id'], isNotNull, reason: 'dompet default');

        expect(find.byType(TambahTransaksiView), findsNothing);
        expect(find.text('Sisa saldo'), findsOneWidget, reason: 'balik L08');
        expect(
          find.text('nasi padang'),
          findsWidgets,
          reason: 'Beranda ikut ke-refresh',
        );
      },
    );

    testWidgets('prediksi sumber manual -> tanpa label AI', (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaL09(tester);

      final c = Get.find<TambahTransaksiController>();
      c.kategorikanUji = (teks, peta) =>
          const HasilKategorisasi(confidence: 0, sumber: 'manual');

      await tester.enterText(
        find.byKey(const Key('field-deskripsi')),
        'jajan bebas',
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();

      expect(find.textContaining('AI:'), findsNothing);
      expect(c.kategoriId.value, isNull, reason: 'biarkan user pilih manual');

      await tester.tap(find.text('Lainnya'));
      await tester.pump();
      await tester.enterText(find.byKey(const Key('field-nominal')), '10000');
      await tester.pump();

      await tester.tap(find.text('Simpan'));
      await tester.pump();
      await _tungguMuat(tester);
      await _tutupToast(tester);

      final rows = await _semuaTransaksi();
      expect(rows, hasLength(1));
      expect(rows.first['sumber_prediksi'], 'manual');
      expect(rows.first['confidence'], isNull);
      expect(rows.first['kategori_id'], 9, reason: 'Lainnya');
    });

    testWidgets('tanggal bisa diganti sebelum simpan', (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaL09(tester);

      final c = Get.find<TambahTransaksiController>();
      c.tanggal.value = DateTime(2026, 10, 1, 9, 30);
      await tester.pump();

      expect(find.text('1 Okt 2026'), findsOneWidget);

      await tester.tap(find.text('Hiburan'));
      await tester.pump();
      await tester.enterText(find.byKey(const Key('field-nominal')), '20000');
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('field-deskripsi')),
        'nonton bioskop',
      );
      await tester.pump();
      await tester.tap(find.text('Simpan'));
      await tester.pump();
      await _tungguMuat(tester);
      await _tutupToast(tester);

      final rows = await _semuaTransaksi();
      expect(rows, hasLength(1));
      expect(rows.first['tanggal'], '2026-10-01T09:30:00');
    });
  });
}
