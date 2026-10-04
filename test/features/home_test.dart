// T08 - L08 Beranda:
// kalkulasi saldo bulan berjalan (t_transaksi periode berjalan), donut 9
// kategori warna hex seed T02 (ikut tema), top-3 kategori, strip peringatan
// dari t_peringatan belum dibaca, 4 state + navigasi FAB -> L09.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/connectivity/connectivity_controller.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/widgets/main_bottom_nav.dart';
import 'package:moneva/core/widgets/offline_strip.dart';
import 'package:moneva/core/widgets/skeleton.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/home/donut_kategori.dart';
import 'package:moneva/features/home/home_view.dart';
import 'package:moneva/features/home/ringkas_bulan.dart';
import 'package:moneva/features/transaksi/tambah_transaksi_view.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late DbHelper helper;

String dua(int n) => n.toString().padLeft(2, '0');

/// 'YYYY-MM-DDTHH:mm:ss' di dalam bulan berjalan.
String tanggalBulanIni(int hari, {String jam = '10:00:00'}) {
  final p = PeriodeBulan.dari(DateTime.now());
  return '${p.kunci}-${dua(hari)}T$jam';
}

/// Tanggal di bulan sebelumnya (biar kebukti ke-filter periode berjalan).
String tanggalBulanLalu() {
  final lalu = DateTime(DateTime.now().year, DateTime.now().month - 1, 5);
  return '${lalu.year}-${dua(lalu.month)}-05T10:00:00';
}

Future<int> _userIdSesi() async =>
    (await helper.userDao.sesiAktif())!['id']! as int;

Future<void> _catat({
  required int? kategoriId,
  required String jenis,
  required double nominal,
  required String tanggal,
  String deskripsi = 'transaksi',
}) async {
  await helper.transaksiDao.insert({
    'user_id': await _userIdSesi(),
    'kategori_id': kategoriId,
    'dompet_id': null,
    'jenis': jenis,
    'nominal': nominal,
    'deskripsi': deskripsi,
    'tanggal': tanggal,
    'sumber_prediksi': 'manual',
    'confidence': null,
  });
}

/// Isi data contoh: pemasukan 1.500.000 + 4 keluar (620.000) bulan ini,
/// plus 1 keluar 999.999 bulan lalu yang harus diabaikan hitungan.
Future<void> _isiTransaksiContoh() async {
  await _catat(
    kategoriId: null,
    jenis: 'masuk',
    nominal: 1500000,
    tanggal: tanggalBulanIni(2, jam: '08:00:00'),
    deskripsi: 'kiriman bulanan',
  );
  await _catat(
    kategoriId: 1,
    jenis: 'keluar',
    nominal: 400000,
    tanggal: tanggalBulanIni(3),
    deskripsi: 'nasi padang',
  );
  await _catat(
    kategoriId: 2,
    jenis: 'keluar',
    nominal: 150000,
    tanggal: tanggalBulanIni(3),
    deskripsi: 'gojek kampus',
  );
  await _catat(
    kategoriId: 3,
    jenis: 'keluar',
    nominal: 50000,
    tanggal: tanggalBulanIni(4),
    deskripsi: 'nonton',
  );
  await _catat(
    kategoriId: 7,
    jenis: 'keluar',
    nominal: 20000,
    tanggal: tanggalBulanIni(4),
    deskripsi: 'paket data',
  );
  await _catat(
    kategoriId: 1,
    jenis: 'keluar',
    nominal: 999999,
    tanggal: tanggalBulanLalu(),
    deskripsi: 'bulan lalu',
  );
}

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

  group('kalkulasi saldo bulan berjalan', () {
    test('PeriodeBulan.dari rentang bulan ini + rollover Desember', () {
      final oktober = PeriodeBulan.dari(DateTime(2026, 10, 4));
      expect(oktober.kunci, '2026-10');
      expect(oktober.mulai, '2026-10-01');
      expect(oktober.sampai, '2026-10-31T23:59:59');

      final desember = PeriodeBulan.dari(DateTime(2026, 12, 31));
      expect(desember.kunci, '2026-12');
      expect(desember.sampai, '2026-12-31T23:59:59');

      final januari = PeriodeBulan.dari(DateTime(2027, 1, 1));
      expect(januari.kunci, '2027-01');
      expect(januari.mulai, '2027-01-01');
      expect(januari.sampai, '2027-01-31T23:59:59');
    });

    test('sisa = pemasukan - pengeluaran dari baris periode berjalan', () {
      final r = RingkasBulan.hitung(
        transaksi: [
          {'jenis': 'masuk', 'nominal': 1500000, 'kategori_id': null},
          {'jenis': 'keluar', 'nominal': 400000, 'kategori_id': 1},
          {'jenis': 'keluar', 'nominal': 150000, 'kategori_id': 2},
        ],
        kategori: [
          {'id': 1, 'nama': 'Makanan & Minuman', 'warna': '#F59E0B'},
          {'id': 2, 'nama': 'Transportasi', 'warna': '#3B82F6'},
        ],
      );

      expect(r.pemasukan, 1500000);
      expect(r.pengeluaran, 550000);
      expect(r.sisa, 950000);
      expect(r.top3.map((b) => b.nama), [
        'Makanan & Minuman',
        'Transportasi',
      ]);
      expect(r.perKategori, hasLength(2), reason: 'semua kategori tampil');
      expect(
        r.perKategori.firstWhere((b) => b.kategoriId == 1).porsi(r.pengeluaran),
        closeTo(400000 / 550000 * 100, 0.01),
      );
    });

    test('DAO rentangTanggal: transaksi bulan lalu tidak ikut hitungan',
        () async {
      await _isiTransaksiContoh();
      final p = PeriodeBulan.dari(DateTime.now());
      final rows = await helper.transaksiDao.rentangTanggal(
        await _userIdSesi(),
        p.mulai,
        p.sampai,
      );
      expect(rows, hasLength(5), reason: 'baris bulan lalu ke-filter');

      final r = RingkasBulan.hitung(transaksi: rows, kategori: []);
      expect(r.pemasukan, 1500000);
      expect(r.pengeluaran, 620000, reason: '999.999 bulan lalu diabaikan');
      expect(r.sisa, 880000);
    });

    test('warna bagian donut = hex seed T02 (bukan warna tema)', () async {
      await _isiTransaksiContoh();
      final p = PeriodeBulan.dari(DateTime.now());
      final rows = await helper.transaksiDao.rentangTanggal(
        await _userIdSesi(),
        p.mulai,
        p.sampai,
      );
      final kategori = await helper.kategoriDao.bawaan();
      final r = RingkasBulan.hitung(transaksi: rows, kategori: kategori);

      expect(kategori, hasLength(9));
      expect(r.perKategori, hasLength(9));
      for (final row in kategori) {
        final id = row['id']! as int;
        final bagian = r.perKategori.firstWhere((b) => b.kategoriId == id);
        expect(
          bagian.warna,
          warnaDariHex(row['warna']! as String),
          reason: 'warna ${row['nama']} harus dari kolom warna',
        );
      }
      expect(
        r.perKategori.firstWhere((b) => b.kategoriId == 1).warna,
        const Color(0xFFF59E0B),
      );
      expect(
        r.perKategori.firstWhere((b) => b.kategoriId == 2).warna,
        const Color(0xFF3B82F6),
      );
      expect(
        r.perKategori.firstWhere((b) => b.kategoriId == 4).warna,
        const Color(0xFFEC4899),
        reason: 'Belanja Online - urutan perKategori urut nilai, bukan id',
      );
    });

    test('donut: persen sisa dari pemasukan, lingkaran = pemasukan', () {
      final adaPemasukan = RingkasBulan.hitung(
        transaksi: [
          {'jenis': 'masuk', 'nominal': 1500000, 'kategori_id': null},
          {'jenis': 'keluar', 'nominal': 300000, 'kategori_id': 1},
        ],
        kategori: [
          {'id': 1, 'nama': 'Makanan & Minuman', 'warna': '#F59E0B'},
        ],
      );
      expect(adaPemasukan.dasarDonut, 1500000);
      expect(adaPemasukan.persenSisa, closeTo(80, 0.01));

      final tanpaPemasukan = RingkasBulan.hitung(
        transaksi: [
          {'jenis': 'keluar', 'nominal': 100000, 'kategori_id': 1},
        ],
        kategori: [
          {'id': 1, 'nama': 'Makanan & Minuman', 'warna': '#F59E0B'},
        ],
      );
      expect(tanpaPemasukan.dasarDonut, 100000, reason: 'fallback ke keluar');
      expect(tanpaPemasukan.persenSisa, 0);
    });
  });

  group('state L08', () {
    testWidgets('loading: skeleton kartu + donut, lalu kosong', (tester) async {
      await _pumpApp(tester);

      expect(find.byType(MonevaBottomNav), findsOneWidget);
      expect(find.byType(SkeletonBox), findsWidgets);
      expect(find.byType(DonutKategori), findsNothing);

      await _tungguMuat(tester);

      expect(find.byType(SkeletonBox), findsNothing);
      expect(
        find.text('Belum ada transaksi. Mulai catat yang pertama.'),
        findsOneWidget,
      );
      expect(find.text('Sisa saldo'), findsOneWidget);
    });

    testWidgets('kosong: tombol Catat transaksi pertama -> L09 -> back',
        (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);

      expect(find.byType(TambahTransaksiView), findsNothing);

      await tester.tap(find.text('Catat transaksi pertama'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(TambahTransaksiView), findsOneWidget);
      expect(find.text('Tambah Transaksi'), findsOneWidget);

      final kembali = await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(kembali, isTrue, reason: 'back di L09 balik ke L08');
      expect(find.byType(TambahTransaksiView), findsNothing);
      expect(find.text('Sisa saldo'), findsOneWidget);
    });

    testWidgets('error: kartu error + Coba lagi (DB tak terdaftar)',
        (tester) async {
      Get.delete<DbHelper>();
      await _pumpApp(tester);
      await _tungguMuat(tester);

      expect(find.text('Data belum bisa dimuat'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(find.text('Sisa saldo'), findsNothing);
      expect(find.byType(MonevaBottomNav), findsOneWidget);
      expect(find.text('Beranda'), findsOneWidget, reason: 'nav tetap ada');
    });

    testWidgets('offline: strip di bawah header', (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);

      final stripBeranda = find.descendant(
        of: find.byType(HomeView),
        matching: find.byType(OfflineStrip),
      );
      expect(stripBeranda, findsNothing);

      Get.find<ConnectivityController>().offline.value = true;
      await tester.pump();

      expect(stripBeranda, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(HomeView),
          matching: find.text('Lagi offline, data nyusul.'),
        ),
        findsOneWidget,
      );
    });
  });

  group('data siap + navigasi', () {
    testWidgets('kartu saldo, donut, top-3, kartu hutang, Terakhir tampil',
        (tester) async {
      await _isiTransaksiContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);

      expect(find.text('880.000'), findsOneWidget, reason: 'sisa bulan ini');
      expect(find.text('dari Rp 1.500.000'), findsOneWidget);
      expect(find.text('Belum ada transaksi. Mulai catat yang pertama.'),
          findsNothing);

      expect(find.text('Paling banyak menghabiskan'), findsOneWidget);
      expect(find.text('Makanan & Minuman'), findsWidgets);
      expect(find.text('65%'), findsWidgets, reason: '400rb / 620rb');

      final donut = tester.widget<DonutKategori>(find.byType(DonutKategori));
      expect(donut.bagian, hasLength(9), reason: 'donut 9 kategori');
      expect(donut.persenSisa, closeTo(880000 / 1500000 * 100, 0.01));
      expect(
        donut.bagian.firstWhere((b) => b.kategoriId == 1).warna,
        const Color(0xFFF59E0B),
        reason: 'warna kategori nggak ikut tema',
      );

      expect(find.text('Sisa anggaran'), findsOneWidget);
      expect(find.text('Terakhir'), findsOneWidget);
      expect(find.text('paket data'), findsOneWidget, reason: 'transaksi terbaru');
      expect(find.text('nonton'), findsOneWidget);
      expect(find.text('Harus terima'), findsOneWidget);
      expect(find.text('Harus bayar'), findsOneWidget);
      expect(find.text('Rp 0'), findsNWidgets(2), reason: 'hutang 0 tampil');
    });

    testWidgets('strip peringatan muncul + badge lonceng, Lihat -> Anggaran',
        (tester) async {
      await _isiTransaksiContoh();
      final userId = await _userIdSesi();
      await helper.anggaranDao.insert({
        'user_id': userId,
        'kategori_id': 1,
        'periode': PeriodeBulan.dari(DateTime.now()).kunci,
        'batas_nominal': 450000,
      });
      await helper.peringatanDao.insert({
        'user_id': userId,
        'anggaran_id': 1,
        'kategori_id': 1,
        'level': 'waspada',
        'persen_pemakaian': 80,
        'sudah_dibaca': 0,
        'dibuat_pada': DateTime.now().toIso8601String(),
      });

      await _pumpApp(tester);
      await _tungguMuat(tester);

      expect(
        find.text('Makanan & Minuman udah 80% nih, sisa Rp 50.000'),
        findsOneWidget,
        reason: 'strip: 400rb keluar dari batas 450rb',
      );
      expect(find.text('Lihat'), findsOneWidget);
      expect(find.text('1'), findsOneWidget, reason: 'badge lonceng');

      await tester.tap(find.text('Lihat'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Total batas'), findsOneWidget,
          reason: 'L12 tampil dengan batas 450rb (T11)');
      expect(find.text('Rp 450.000'), findsOneWidget);
      expect(find.text('Ubah batas'), findsOneWidget,
          reason: 'satu kategori berbatas (T11)');
    });

    testWidgets('tanpa peringatan: strip alert disembunyikan', (tester) async {
      await _isiTransaksiContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);

      expect(find.text('Lihat'), findsNothing);
      expect(find.textContaining('% nih'), findsNothing);
    });

    testWidgets('FAB -> L09, back balik, back lagi = keluar app',
        (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);

      expect(find.byType(FloatingActionButton), findsOneWidget);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(TambahTransaksiView), findsOneWidget);

      final kembali = await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(kembali, isTrue);
      expect(find.text('Sisa saldo'), findsOneWidget);

      // Di L08 (root) back tidak ditangani navigator -> sistem keluarin app.
      final keluar = await tester.binding.handlePopRoute();
      await tester.pump();
      expect(keluar, isFalse);
      expect(find.text('Sisa saldo'), findsOneWidget, reason: 'masih di L08');
    });

    testWidgets('bottom nav pindah halaman, FAB hilang di tab lain',
        (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);

      await tester.tap(
        find.descendant(
          of: find.byType(MonevaBottomNav),
          matching: find.text('Riwayat'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(find.text('Belum ada transaksi'), findsOneWidget);
      expect(
        find.byType(FloatingActionButton),
        findsNothing,
        reason: 'FAB cuma di tab Beranda (DESIGN L08 butir 8)',
      );
    });
  });
}
