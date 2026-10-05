// T19 - Validasi input semua form (kartu task T19).
//
// Menguji satu sumber validasi: lib/core/utils/validasi.dart
//   - nominal: > 0, maks 2 miliar, maks 2 desimal (termasuk batas atas)
//   - email format, sandi min 6, nama wajib + maks 20
//   - tanggal tidak boleh di masa depan
//   - nominal REAL sqflite aman sampai 2 miliar (tanpa overflow / pembulatan)
//
// Form yang memakai aturan ini: L02, L09/L11, L12, L14, L16, L18.

// Form yang memakai aturan ini: L02, L09/L11, L12, L14, L16, L18.
//
// Setengahnya test murni (fungsi validasi), setengahnya uji form nyata
// supaya pesan benar-benar tampil inline di bawah field - bukan cuma snackbar.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/theme/app_colors.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/utils/validasi.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/onboarding/login_controller.dart';
import 'package:moneva/features/onboarding/login_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('validasiNominal', () {
    test('nol dan negatif ditolak', () {
      expect(validasiNominal(0), 'Nominal harus lebih dari 0');
      expect(validasiNominal(-1), 'Nominal harus lebih dari 0');
      expect(validasiNominal(-0.01), 'Nominal harus lebih dari 0');
    });

    test('bolehNol: 0 sah, minus tetap ditolak', () {
      expect(validasiNominal(0, bolehNol: true), isNull);
      expect(validasiNominal(0, label: 'Saldo awal', bolehNol: true), isNull);
      expect(
        validasiNominal(-1, label: 'Saldo awal', bolehNol: true),
        'Saldo awal tidak boleh minus',
        reason: 'field opsional perlu kalimat "minus" yang lebih jujur',
      );
      expect(
        validasiNominal(-1),
        'Nominal harus lebih dari 0',
        reason: 'field wajib pakai kalimat yang dikunci DESIGN',
      );
    });

    test('wajib=false: 0 sah, negatif tetap ditolak', () {
      expect(validasiNominal(0, wajib: false), isNull);
      expect(validasiNominal(-1, wajib: false), 'Nominal harus lebih dari 0');
    });

    test('nilai wajar lolos: 1, 25000, 1.5 juta', () {
      expect(validasiNominal(1), isNull);
      expect(validasiNominal(25000), isNull);
      expect(validasiNominal(1500000), isNull);
    });

    test('BATAS ATAS: tepat 2 miliar lolos, 1 rupiah di atas ditolak', () {
      expect(
        validasiNominal(kMaksNominal),
        isNull,
        reason: 'tepat di batas harus diterima (boundary inklusif)',
      );
      expect(
        validasiNominal(kMaksNominal + 1),
        'Nominal maksimal Rp 2 miliar',
      );
    });

    test('BATAS ATAS desimal: 2 desimal lolos, 3 desimal ditolak', () {
      expect(validasiNominal(1500.25), isNull, reason: '2 desimal');
      expect(validasiNominal(1500.5), isNull, reason: '1 desimal');
      expect(validasiNominal(1500.25 + 0.001), contains('2 angka'));
    });

    test('BATAS ATAS desimal tepat di batas tetap lolos', () {
      expect(validasiNominal(1000.99), isNull);
      expect(validasiNominal(1000.999), isNotNull);
    });

    test('NaN dan Infinity ditolak', () {
      expect(validasiNominal(double.nan), 'Nominal tidak valid');
      expect(validasiNominal(double.infinity), 'Nominal tidak valid');
      expect(validasiNominal(double.negativeInfinity), isNotNull);
    });

    test('label bisa diganti (Batas di L12, Saldo di L14)', () {
      expect(validasiNominal(0, label: 'Batas'), 'Batas harus lebih dari 0');
      expect(
        validasiNominal(kMaksNominal + 1, label: 'Batas'),
        'Batas maksimal Rp 2 miliar',
      );
    });
  });

  group('validasiEmail', () {
    test('format benar lolos', () {
      expect(validasiEmail('moneva@student.ac.id', wajib: true), isNull);
      expect(validasiEmail('rasya+tag@mail.co', wajib: true), isNull);
    });

    test('BATAS ATAS-ish: format salah ditolak', () {
      expect(
        validasiEmail('bukanemail', wajib: true),
        'Format email belum benar',
      );
      expect(validasiEmail('a@b', wajib: true), 'Format email belum benar');
      expect(
        validasiEmail('a b@c.id', wajib: true),
        'Format email belum benar',
      );
      expect(
        validasiEmail('@nodomain.id', wajib: true),
        'Format email belum benar',
      );
    });

    test('kosong: wajib vs opsional', () {
      expect(validasiEmail('', wajib: true), 'Email wajib diisi');
      expect(validasiEmail('   ', wajib: true), 'Email wajib diisi');
      expect(validasiEmail('', wajib: false), isNull);
    });
  });

  group('validasiSandi', () {
    test('BATAS ATAS bawah: 5 karakter ditolak, 6 lolos', () {
      expect(validasiSandi('abcde', wajib: true), 'Minimal 6 karakter');
      expect(validasiSandi('abcdef', wajib: true), isNull);
    });

    test('kosong wajib vs opsional', () {
      expect(validasiSandi('', wajib: true), 'Kata sandi wajib diisi');
      expect(validasiSandi('', wajib: false), isNull);
    });

    test('panjang panjang tetap lolos (tidak ada batas atas sandi)', () {
      expect(validasiSandi('a' * 64, wajib: true), isNull);
    });
  });

  group('validasiNama', () {
    test('wajib diisi, spasi doang dianggap kosong', () {
      expect(validasiNama(''), 'Nama wajib diisi');
      expect(validasiNama('    '), 'Nama wajib diisi');
    });

    test('BATAS ATAS: 20 karakter lolos, 21 ditolak', () {
      expect(validasiNama('a' * 20), isNull);
      expect(validasiNama('a' * 21), 'Nama maksimal 20 karakter');
    });

    test('batas bisa dikustom (kalau layar punya aturan sendiri)', () {
      expect(validasiNama('a' * 30, maks: 30), isNull);
      expect(validasiNama('a' * 31, maks: 30), 'Nama maksimal 30 karakter');
    });

    test('noun customizing: tiap layar punya kalimat sendiri', () {
      expect(validasiNama('', noun: 'Nama pihak'), 'Nama pihak wajib diisi');
      expect(validasiNama('', noun: 'Deskripsi'), 'Deskripsi wajib diisi');
      expect(
        validasiNama('a' * 21, maks: 20, noun: 'Nama pihak'),
        'Nama pihak maksimal 20 karakter',
      );
    });
  });

  group('tanggal', () {
    final now = DateTime(2026, 10, 5, 14, 30);

    test('tanggal lampau dan hari ini lolos', () {
      expect(tanggalDiMasaDepan(DateTime(2026, 10, 4), sekarang: now), isFalse);
      expect(tanggalDiMasaDepan(DateTime(2026, 10, 5), sekarang: now), isFalse,
          reason: 'hari ini yang sama bukan masa depan');
      expect(tanggalDiMasaDepan(DateTime(2020, 1, 1), sekarang: now), isFalse);
    });

    test('BATAS ATAS: besok ditolak', () {
      expect(tanggalDiMasaDepan(DateTime(2026, 10, 6), sekarang: now), isTrue);
      expect(
        validasiTanggal(DateTime(2026, 10, 6), wajib: true, sekarang: now),
        'Tanggal tidak boleh di masa depan',
      );
    });

    test('granularitas hari: nanti malam ini tetap sah', () {
      expect(
        tanggalDiMasaDepan(DateTime(2026, 10, 5, 23, 59), sekarang: now),
        isFalse,
        reason: 'sama hari = bukan masa depan',
      );
    });

    test('null: wajib vs opsional', () {
      expect(validasiTanggal(null, wajib: true), 'Tanggal wajib diisi');
      expect(validasiTanggal(null, wajib: false), isNull);
      expect(validasiTanggal(null, wajib: false) == null, isTrue);
    });

    test('bolehMasaDepan dipakai untuk jatuh tempo (DESIGN L16)', () {
      final besok = DateTime(2026, 10, 6);
      expect(
        validasiTanggal(
          besok,
          wajib: true,
          bolehMasaDepan: true,
          sekarang: now,
        ),
        isNull,
      );
    });
  });

  group('validasiJatuhTempo', () {
    test('wajib diisi (DESIGN L16 butir 5)', () {
      expect(validasiJatuhTempo(null), 'Tanggal jatuh tempo wajib diisi');
      expect(validasiJatuhTempo(DateTime(2026, 12, 1)), isNull);
    });
  });

  group('nominal REAL sqflite sampai 2 miliar', () {
    late DbHelper helper;

    setUpAll(() {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfiNoIsolate;
    });

    setUp(() async {
      helper = await DbHelper.open(path: inMemoryDatabasePath);
    });

    tearDown(() async => helper.close());

    test('BATAS ATAS: 2 miliar bolak-balik utuh, tidak overflow', () async {
      final userId = await helper.userDao.tamu();
      final kategori = (await helper.kategoriDao.bawaan()).first;

      await helper.transaksiDao.insert({
        'user_id': userId,
        'kategori_id': kategori['id'],
        'dompet_id': null,
        'jenis': 'keluar',
        'nominal': kMaksNominal,
        'deskripsi': 'batas atas',
        'tanggal': '2026-10-02T10:00:00',
        'sumber_prediksi': 'manual',
        'confidence': null,
      });

      final rows = await helper.transaksiDao.byUser(userId);
      expect(rows, hasLength(1));
      expect(
        (rows.first['nominal'] as num).toDouble(),
        kMaksNominal,
        reason: 'REAL sqflite harus menyimpan 2e9 utuh',
      );
    });

    test('pecahan 2 desimal juga utuh (tanpa pembulatan parasit)', () async {
      final userId = await helper.userDao.tamu();
      final kategori = (await helper.kategoriDao.bawaan()).first;

      await helper.transaksiDao.insert({
        'user_id': userId,
        'kategori_id': kategori['id'],
        'dompet_id': null,
        'jenis': 'keluar',
        'nominal': 1500.25,
        'deskripsi': 'desimal',
        'tanggal': '2026-10-02T10:00:00',
        'sumber_prediksi': 'manual',
        'confidence': null,
      });

      final rows = await helper.transaksiDao.byUser(userId);
      expect((rows.first['nominal'] as num).toDouble(), 1500.25);
      // Tidak ada desimal ketiga yang muncul diam-diam.
      expect(validasiNominal((rows.first['nominal'] as num).toDouble()), isNull);
    });

    test('BATAS ATAS t_anggaran + t_dompet: 2 miliar aman di kolom REAL', () async {
      final userId = await helper.userDao.tamu();

      await helper.anggaranDao.simpanBatas(
        userId: userId,
        kategoriId: 1,
        periodeBulan: '2026-10',
        batasNominal: kMaksNominal,
      );
      await helper.dompetDao.insert({
        'user_id': userId,
        'nama': 'Dompet Batas',
        'saldo_awal': kMaksNominal,
        'is_default': 0,
      });

      final anggaran = await helper.anggaranDao.periode(userId, '2026-10');
      expect((anggaran.first['batas_nominal'] as num).toDouble(), kMaksNominal);

      final dompet = await helper.dompetDao.byUser(userId);
      final batas = dompet.firstWhere((d) => d['nama'] == 'Dompet Batas');
      expect((batas['saldo_awal'] as num).toDouble(), kMaksNominal);
    });

    test('BATAS ATAS t_hutang_piutang: 2 miliar aman', () async {
      final userId = await helper.userDao.tamu();

      await helper.hutangPiutangDao.insert({
        'user_id': userId,
        'arah': 'piutang',
        'nama_pihak': 'Batas',
        'nominal': kMaksNominal,
        'dibayar': kMaksNominal,
        'tanggal_jatuh_tempo': '2026-12-01',
        'status': 'berjalan',
      });

      final rows = await helper.hutangPiutangDao.byUser(userId);
      expect((rows.first['nominal'] as num).toDouble(), kMaksNominal);
      expect((rows.first['dibayar'] as num).toDouble(), kMaksNominal);
    });
  });

  group('L02 form: pesan validasi tampil inline', () {
    late DbHelper dbLogin;

    setUpAll(() {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfiNoIsolate;
    });

    setUp(() async {
      dbLogin = await DbHelper.open(path: inMemoryDatabasePath);
      Get.put<DbHelper>(dbLogin);
    });

    tearDown(() async {
      await dbLogin.close();
      Get.reset();
    });

    Future<void> pumpLogin(WidgetTester tester) async {
      tester.view.physicalSize = const Size(500, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.build('teal'),
          initialRoute: AppRoutes.login,
          getPages: appPages,
          initialBinding: AppBinding(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('email kosong / format salah -> pesan di bawah field', (
      tester,
    ) async {
      await pumpLogin(tester);
      expect(find.byType(LoginView), findsOneWidget);

      // Kosong -> dua pesan sekaligus.
      await tester.tap(find.text('Masuk'));
      await tester.pump();
      expect(find.text('Email wajib diisi'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi'), findsOneWidget);

      // Format salah.
      final c = Get.find<LoginController>();
      c.email.text = 'bukanemail';
      c.sandi.text = 'rahasia123';
      await tester.tap(find.text('Masuk'));
      await tester.pump();
      expect(find.text('Format email belum benar'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi'), findsNothing);
    });

    testWidgets('BATAS BAWAH sandi: 5 karakter ditolak, 6 lolos', (
      tester,
    ) async {
      await pumpLogin(tester);
      final c = Get.find<LoginController>();

      c.email.text = 'moneva@kampus.ac.id';
      c.sandi.text = 'abcde';
      await tester.tap(find.text('Masuk'));
      await tester.pump();
      // Hint field dan pesan error punya kalimat sama persis, jadi bedanya
      // dicek lewat warna: hint grey vs error danger.
      expect(find.text('Minimal 6 karakter'), findsNWidgets(2),
          reason: 'satu hint + satu pesan error');
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Text &&
              w.data == 'Minimal 6 karakter' &&
              w.style?.color == AppColors.danger,
        ),
        findsOneWidget,
      );

      c.sandi.text = 'abcdef';
      await tester.tap(find.text('Masuk'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Text &&
              w.data == 'Minimal 6 karakter' &&
              w.style?.color == AppColors.danger,
        ),
        findsNothing,
        reason: '6 karakter lolos validasi',
      );
      expect(
        find.text('Email atau sandi salah'),
        findsOneWidget,
        reason: 'format lolos, jadi gagal karena akun memang tidak ada',
      );
    });
  });
}