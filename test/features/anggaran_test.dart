// T11 - L12 Anggaran:
// - pemakaian = total t_transaksi 'keluar' per kategori + periode aktif
// - persen = pemakaian / batas, bulat ke bawah (DESIGN bagian 4)
// - ambang dari t_profil_keuangan.skor_sensitivitas, fallback 0.75
// - escalation waspada/bahaya/lewat, satu baris per kategori per bulan
// - CRUD batas (tambah/ubah/hapus), geser periode, 4 state
// - transaksi baru dari T09 langsung mengubah progres L12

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
import 'package:moneva/core/widgets/app_card.dart';
import 'package:moneva/core/widgets/main_bottom_nav.dart';
import 'package:moneva/core/widgets/offline_strip.dart';
import 'package:moneva/core/widgets/skeleton.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/data/rencana_anggaran.dart';
import 'package:moneva/features/anggaran/anggaran_controller.dart';
import 'package:moneva/features/anggaran/anggaran_model.dart';
import 'package:moneva/features/anggaran/anggaran_view.dart';
import 'package:moneva/features/anggaran/progress_anggaran.dart';
import 'package:moneva/features/home/ringkas_bulan.dart';
import 'package:moneva/features/onboarding/kuis_view.dart';
import 'package:moneva/features/transaksi/tambah_transaksi_view.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late DbHelper helper;

String dua(int n) => n.toString().padLeft(2, '0');

/// 'YYYY-MM-DDTHH:mm:ss' di dalam periode aktif controller.
String tanggalPeriode(String kunci, int hari, {String jam = '10:00:00'}) =>
    '$kunci-${dua(hari)}T$jam';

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

Future<void> _batas({
  required int kategoriId,
  required double nominal,
  String? periode,
}) async {
  await helper.anggaranDao.simpanBatas(
    userId: await _userIdSesi(),
    kategoriId: kategoriId,
    periodeBulan: periode ?? PeriodeBulan.dari(DateTime.now()).kunci,
    batasNominal: nominal,
  );
}

Future<void> _profil(double sensitivitas) async {
  await helper.profilKeuanganDao.simpan(
    userId: await _userIdSesi(),
    hasilKmeans: 'seimbang',
    skorSensitivitas: sensitivitas,
    batasAmanPerBulan: 500000,
    targetNabung: 300000,
  );
}

/// Jawaban kuis contoh (rumus T07, sama dengan hasil_rencana_test):
/// Q1 1.500.000, nabung 300.000, kos 600.000, langganan 100.000,
/// makan 25.000/hari, transport 50.000/minggu, belanja 30.000 x6
/// (Kadang). Sisa 1.200.000 dibagi proporsional ke 5 kategori,
/// 4 sisanya (Hiburan/Kuliah/Kesehatan/Lainnya) alokasi 0.
Future<void> _isiJawabanKuis() async {
  final uid = await _userIdSesi();

  Future<void> nominal(String kode, double n) =>
      helper.jawabanKuisDao.simpan(uid, kode, nominal: n);

  await nominal('Q1', 1500000);
  await nominal('Q3', 600000);
  await nominal('Q4', 50000);
  await nominal('Q6', 100000);
  await nominal('Q7', 25000);
  await nominal('Q9', 30000);
  await nominal('Q11', 300000);
  await helper.jawabanKuisDao.simpan(
    uid,
    'Q8',
    pilihan: 'Kadang (1-2x seminggu)',
  );
}

/// Data contoh: 4 kategori dengan batas, pemakaian diverse supaya ada
/// aman / waspada / bahaya / lewat.
Future<void> _isiDataContoh() async {
  final kunci = PeriodeBulan.dari(DateTime.now()).kunci;

  await _batas(kategoriId: 1, nominal: 500000); // Makanan
  await _batas(kategoriId: 2, nominal: 100000); // Transportasi
  await _batas(kategoriId: 3, nominal: 200000); // Hiburan
  await _batas(kategoriId: 7, nominal: 200000); // Tagihan

  await _catat(
    kategoriId: 1,
    jenis: 'keluar',
    nominal: 200000,
    tanggal: tanggalPeriode(kunci, 2),
    deskripsi: 'nasi padang',
  );
  await _catat(
    kategoriId: 2,
    jenis: 'keluar',
    nominal: 95000,
    tanggal: tanggalPeriode(kunci, 3),
    deskripsi: 'gojek',
  );
  await _catat(
    kategoriId: 3,
    jenis: 'keluar',
    nominal: 210000,
    tanggal: tanggalPeriode(kunci, 4),
    deskripsi: 'bioskop',
  );
  await _catat(
    kategoriId: 7,
    jenis: 'keluar',
    nominal: 100000,
    tanggal: tanggalPeriode(kunci, 5),
    deskripsi: 'spp',
  );

  // Masuk tidak boleh dihitung sebagai pemakaian.
  await _catat(
    kategoriId: null,
    jenis: 'masuk',
    nominal: 1500000,
    tanggal: tanggalPeriode(kunci, 1),
    deskripsi: 'kiriman bulanan',
  );

  await _profil(0.75);
}

Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(500, 1100);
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

Future<void> _bukaTabAnggaran(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(MonevaBottomNav),
      matching: find.text('Anggaran'),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

/// Kartu kategori tertentu di L12 (AppCard yang berisi nama kategori itu).
Finder _kartuKategori(WidgetTester tester, String nama) => find.ancestor(
  of: find.descendant(
    of: find.byType(AnggaranView),
    matching: find.text(nama),
  ),
  matching: find.byType(AppCard),
);

/// Tutup toast "Batas tersimpan" sebelum tes selesai (biar ticker overlay beres).
Future<void> _tutupToast(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
  await tester.pump();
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

  group('hitung pemakaian (model pure)', () {
    test('persen = pemakaian / batas, dibulatkan ke bawah', () {
      final hasil = hitungRingkas(
        anggaran: [
          {'id': 1, 'kategori_id': 1, 'batas_nominal': 500000},
          {'id': 2, 'kategori_id': 2, 'batas_nominal': 100000},
        ],
        kategori: [
          {'id': 1, 'nama': 'Makanan & Minuman', 'warna': '#F59E0B'},
          {'id': 2, 'nama': 'Transportasi', 'warna': '#3B82F6'},
        ],
        transaksi: [
          {'jenis': 'keluar', 'nominal': 369999, 'kategori_id': 1},
          {'jenis': 'keluar', 'nominal': 10000, 'kategori_id': 2},
        ],
      );

      expect(hasil.baris, hasLength(2));
      expect(hasil.baris.first.persen, 73, reason: '73.99% -> 73 (DESIGN 4)');
      expect(hasil.total, 600000);
      expect(hasil.terpakai, 379999);
      expect(hasil.sisa, 220001);
      expect(hasil.lewat, isFalse);
    });

    test('jenis masuk tidak dihitung sebagai pemakaian', () {
      final hasil = hitungRingkas(
        anggaran: [
          {'id': 1, 'kategori_id': 1, 'batas_nominal': 500000},
        ],
        kategori: [
          {'id': 1, 'nama': 'Makanan & Minuman', 'warna': '#F59E0B'},
        ],
        transaksi: [
          {'jenis': 'masuk', 'nominal': 9999999, 'kategori_id': 1},
          {'jenis': 'keluar', 'nominal': 50000, 'kategori_id': 1},
        ],
      );

      expect(hasil.terpakai, 50000);
      expect(hasil.baris.first.pemakaian, 50000);
      expect(hasil.baris.first.persen, 10);
    });

    test('kategori tanpa transaksi tetap punya baris (pemakaian 0)', () {
      final hasil = hitungRingkas(
        anggaran: [
          {'id': 1, 'kategori_id': 5, 'batas_nominal': 300000},
        ],
        kategori: [
          {'id': 5, 'nama': 'Kuliah', 'warna': '#6366F1'},
        ],
        transaksi: const [],
      );

      expect(hasil.baris, hasLength(1));
      expect(hasil.baris.first.pemakaian, 0);
      expect(hasil.baris.first.level, isNull);
      expect(hasil.baris.first.sisa, 300000);
    });

    test('batas 0 tidak bikin rasio Infinity', () {
      final hasil = hitungRingkas(
        anggaran: [
          {'id': 1, 'kategori_id': 1, 'batas_nominal': 0},
        ],
        kategori: [
          {'id': 1, 'nama': 'Makanan & Minuman', 'warna': '#F59E0B'},
        ],
        transaksi: [
          {'jenis': 'keluar', 'nominal': 50000, 'kategori_id': 1},
        ],
      );

      expect(hasil.baris.first.rasio, 0);
      expect(hasil.baris.first.persen, 0);
    });

    test('urutan: lewat batas dulu, lalu persen tertinggi', () {
      final hasil = hitungRingkas(
        anggaran: [
          {'id': 1, 'kategori_id': 1, 'batas_nominal': 500000},
          {'id': 2, 'kategori_id': 2, 'batas_nominal': 100000},
          {'id': 3, 'kategori_id': 3, 'batas_nominal': 100000},
          {'id': 4, 'kategori_id': 7, 'batas_nominal': 100000},
        ],
        kategori: [
          {'id': 1, 'nama': 'Makanan & Minuman', 'warna': '#F59E0B'},
          {'id': 2, 'nama': 'Transportasi', 'warna': '#3B82F6'},
          {'id': 3, 'nama': 'Hiburan', 'warna': '#8B5CF6'},
          {'id': 7, 'nama': 'Tagihan & Langganan', 'warna': '#EF4444'},
        ],
        transaksi: [
          {'jenis': 'keluar', 'nominal': 30000, 'kategori_id': 1},
          {'jenis': 'keluar', 'nominal': 95000, 'kategori_id': 2},
          {'jenis': 'keluar', 'nominal': 210000, 'kategori_id': 3},
          {'jenis': 'keluar', 'nominal': 15000, 'kategori_id': 7},
        ],
      );

      expect(
        hasil.baris.map((b) => b.nama),
        [
          'Hiburan', // 210%
          'Transportasi', // 95%
          'Tagihan & Langganan', // 15%
          'Makanan & Minuman', // 6%
        ],
      );
      expect(hasil.baris.first.lewat, isTrue);
    });
  });

  group('ambang + level', () {
    test('ambang bawaan 0.75 kalau profil belum ada', () {
      expect(ambangWaspada(null), 0.75);
      expect(ambangWaspada(0), 0.75, reason: '0 tidak sah');
      expect(ambangWaspada(0.95), lessThan(0.90),
          reason: 'bahaya 90% tetap wilayah sendiri');
    });

    test('ambang diambil dari skor_sensitivitas profil', () {
      expect(ambangWaspada(0.65), 0.65);
      expect(ambangWaspada(0.85), 0.85);

      // 0.85 lebih tinggi dari bawaan: 0.80 belum waspada, 0.85 sudah.
      expect(levelUntuk(0.80, ambangWaspada(0.85)), isNull);
      expect(levelUntuk(0.85, ambangWaspada(0.85)), levelWaspada);
      expect(levelUntuk(0.92, ambangWaspada(0.85)), levelBahaya,
          reason: '90% tetap bahaya walau ambang Submitted');
    });

    test('level: >= ambang waspada, >= 0.90 bahaya, > 1.00 lewat', () {
      const ambang = 0.75;
      expect(levelUntuk(0.74, ambang), isNull);
      expect(levelUntuk(0.75, ambang), levelWaspada);
      expect(levelUntuk(0.89, ambang), levelWaspada);
      expect(levelUntuk(0.90, ambang), levelBahaya);
      expect(levelUntuk(1.00, ambang), levelBahaya, reason: 'tepat 100% bahaya');
      expect(levelUntuk(1.01, ambang), levelLewat);
    });

    test('levelTerparah ambil yang lebih parah', () {
      expect(levelTerparah(levelWaspada, levelBahaya), levelBahaya);
      expect(levelTerparah(levelLewat, levelWaspada), levelLewat);
      expect(levelTerparah(levelBahaya, levelLewat), levelLewat);
      expect(levelTerparah(null, levelWaspada), levelWaspada);
      expect(levelTerparah(levelWaspada, null), levelWaspada);
    });
  });

  group('t_peringatan escalation tanpa duplikat', () {
    test('satu baris per kategori, refresh ga nambah baris', () async {
      final c = AnggaranController();
      Get.put<AnggaranController>(c);

      final kunci = PeriodeBulan.dari(DateTime.now()).kunci;
      await _batas(kategoriId: 1, nominal: 100000);
      await _profil(0.75);

      // 80% -> waspada
      await _catat(
        kategoriId: 1,
        jenis: 'keluar',
        nominal: 80000,
        tanggal: tanggalPeriode(kunci, 2),
      );
      await c.muat();
      var rows = await helper.peringatanDao.byUser(await _userIdSesi());
      expect(rows, hasLength(1));
      expect(rows.first['level'], levelWaspada);
      expect(rows.first['persen_pemakaian'], 80);
      expect(rows.first['anggaran_id'], c.ringkas.baris.first.anggaranId);
      expect(rows.first['sudah_dibaca'], 0);

      // Refresh beberapa kali -> tetap satu baris.
      await c.muat();
      await c.muat();
      rows = await helper.peringatanDao.byUser(await _userIdSesi());
      expect(rows, hasLength(1), reason: 'ga ada duplikat per refresh');
      expect(rows.first['level'], levelWaspada);

      // Tambah transaksi -> 95% -> level naik jadi bahaya, baris tetap satu.
      await _catat(
        kategoriId: 1,
        jenis: 'keluar',
        nominal: 15000,
        tanggal: tanggalPeriode(kunci, 3),
      );
      await c.muat();
      rows = await helper.peringatanDao.byUser(await _userIdSesi());
      expect(rows, hasLength(1));
      expect(rows.first['level'], levelBahaya);
      expect(rows.first['persen_pemakaian'], 95);

      // Lewat 100% -> lewat.
      await _catat(
        kategoriId: 1,
        jenis: 'keluar',
        nominal: 10000,
        tanggal: tanggalPeriode(kunci, 4),
      );
      await c.muat();
      rows = await helper.peringatanDao.byUser(await _userIdSesi());
      expect(rows, hasLength(1));
      expect(rows.first['level'], levelLewat);
      expect(rows.first['persen_pemakaian'], 105);
      expect(c.ringkas.baris.first.level, levelLewat);

      c.onClose();
      Get.delete<AnggaranController>();
    });

    test('dua kategori + dua bulan = baris terpisah per kategori/bulan',
        () async {
      final c = AnggaranController();
      Get.put<AnggaranController>(c);
      final userId = await _userIdSesi();

      await _profil(0.75);
      await _batas(kategoriId: 1, nominal: 100000);
      await _batas(kategoriId: 2, nominal: 100000);

      await _catat(
        kategoriId: 1,
        jenis: 'keluar',
        nominal: 90000,
        tanggal: tanggalPeriode(c.periode.kunci, 2),
      );
      await _catat(
        kategoriId: 2,
        jenis: 'keluar',
        nominal: 80000,
        tanggal: tanggalPeriode(c.periode.kunci, 3),
      );

      await c.muat();
      expect(await helper.peringatanDao.byUser(userId), hasLength(2));

      // Pindah ke bulan depan -> belum ada transaksi, ga ada baris baru.
      await c.geserPeriode(1);
      expect(await helper.peringatanDao.byUser(userId), hasLength(2),
          reason: 'bulan kosong ga nambah peringatan');

      // Isi bulan depan kategori 1 saja -> 1 baris baru.
      await _batas(
        kategoriId: 1,
        nominal: 100000,
        periode: c.periode.kunci,
      );
      await _catat(
        kategoriId: 1,
        jenis: 'keluar',
        nominal: 120000,
        tanggal: tanggalPeriode(c.periode.kunci, 2),
      );
      await c.muat();

      final rows = await helper.peringatanDao.byUser(userId);
      expect(rows, hasLength(3), reason: 'kategori 1 bulan lalu + 2 bulan ini');

      c.onClose();
      Get.delete<AnggaranController>();
    });

    test('di bawah ambang tidak bikin peringatan', () async {
      final c = AnggaranController();
      Get.put<AnggaranController>(c);

      await _batas(kategoriId: 1, nominal: 100000);
      await _profil(0.85); // ambang tinggi
      await _catat(
        kategoriId: 1,
        jenis: 'keluar',
        nominal: 80000,
        tanggal: tanggalPeriode(c.periode.kunci, 2),
      );

      await c.muat();

      expect(await helper.peringatanDao.byUser(await _userIdSesi()), isEmpty);
      expect(c.ringkas.baris.first.level, isNull);

      c.onClose();
      Get.delete<AnggaranController>();
    });

    test('peringatan yang sudah ada ikut dipakai baris L12', () async {
      final c = AnggaranController();
      Get.put<AnggaranController>(c);
      final userId = await _userIdSesi();
      final kunci = c.periode.kunci;

      await _batas(kategoriId: 1, nominal: 100000);
      await _profil(0.75);

      // Baris peringatan dari luar (mis. flush notifikasi T18), transaksi
      // dihapus lagi sehingga hitungan sekarang di bawah ambang.
      await _catat(
        kategoriId: 1,
        jenis: 'keluar',
        nominal: 120000,
        tanggal: tanggalPeriode(kunci, 2),
      );
      await c.muat();
      expect(c.ringkas.baris.first.level, levelLewat);

      final transaksi =
          await helper.transaksiDao.byUser(userId);
      await helper.transaksiDao.delete(transaksi.first['id']! as int);

      await c.muat();

      expect(c.ringkas.baris.first.pemakaian, 0);
      expect(c.ringkas.baris.first.level, levelLewat,
          reason: 'level tersimpan tidak ditimpa hitungan kosong');

      c.onClose();
      Get.delete<AnggaranController>();
    });
  });

  group('DAO anggaran', () {
    test('simpanBatas insert lalu update baris yang sama', () async {
      final userId = await _userIdSesi();
      final kunci = PeriodeBulan.dari(DateTime.now()).kunci;

      final id1 = await helper.anggaranDao.simpanBatas(
        userId: userId,
        kategoriId: 1,
        periodeBulan: kunci,
        batasNominal: 100000,
      );
      expect(await helper.anggaranDao.sudahAda(userId, 1, kunci), isTrue);

      final id2 = await helper.anggaranDao.simpanBatas(
        userId: userId,
        kategoriId: 1,
        periodeBulan: kunci,
        batasNominal: 250000,
      );

      expect(id2, id1, reason: 'upsert, bukan baris baru');
      final rows = await helper.anggaranDao.periode(userId, kunci);
      expect(rows, hasLength(1));
      expect(rows.first['batas_nominal'], 250000);
    });

    test('hapusBatas + hapusPeriode', () async {
      final userId = await _userIdSesi();
      final kunci = PeriodeBulan.dari(DateTime.now()).kunci;
      await _batas(kategoriId: 1, nominal: 100000);
      await _batas(kategoriId: 2, nominal: 200000);

      final baris = await helper.anggaranDao.byKategori(userId, 1, kunci);
      await helper.anggaranDao.hapusBatas(baris!['id']! as int);
      expect(await helper.anggaranDao.periode(userId, kunci), hasLength(1));

      await helper.anggaranDao.hapusPeriode(userId, kunci);
      expect(await helper.anggaranDao.periode(userId, kunci), isEmpty);
    });
  });

  group('controller L12', () {
    test('muat: ringkasan, level, ambang dari profil', () async {
      final c = AnggaranController();
      Get.put<AnggaranController>(c);
      await _isiDataContoh();

      await c.muat();

      expect(c.status.value, PageStatus.siap);
      expect(c.adaProfil, isTrue);
      expect(c.ambang, 0.75);
      expect(c.ringkas.total, 1000000);
      expect(c.ringkas.terpakai, 605000);
      expect(c.ringkas.sisa, 395000);
      expect(c.labelPeriode, labelPeriode(c.periode.kunci));

      final byKategori = {
        for (final b in c.ringkas.baris) b.kategoriId: b,
      };
      expect(byKategori[1]!.persen, 40);
      expect(byKategori[1]!.level, isNull);
      expect(byKategori[2]!.persen, 95);
      expect(byKategori[2]!.level, levelBahaya);
      expect(byKategori[3]!.persen, 105);
      expect(byKategori[3]!.level, levelLewat);
      expect(byKategori[3]!.sisa, -10000);

      c.onClose();
      Get.delete<AnggaranController>();
    });

    test('tanpa sesi user -> state kosong', () async {
      await helper.userDao.tutupSesi();
      final c = AnggaranController();
      Get.put<AnggaranController>(c);

      await c.muat();

      expect(c.status.value, PageStatus.kosong);
      expect(c.ringkas.baris, isEmpty);

      c.onClose();
      Get.delete<AnggaranController>();
    });

    test('CRUD batas lewat controller', () async {
      final c = AnggaranController();
      Get.put<AnggaranController>(c);
      final userId = await _userIdSesi();

      // Tambah.
      expect(await c.simpanBatas(kategoriId: 1, batas: 300000), isTrue);
      expect(c.ringkas.baris, hasLength(1));
      expect(c.ringkas.total, 300000);

      // Ubah (upsert kategori + periode yang sama).
      expect(await c.simpanBatas(kategoriId: 1, batas: 450000), isTrue);
      expect(await helper.anggaranDao.periode(userId, c.periode.kunci),
          hasLength(1));
      expect(c.ringkas.total, 450000);

      // Guard nominal <= 0 / kategori tidak valid.
      expect(await c.simpanBatas(kategoriId: 1, batas: 0), isFalse);
      expect(await c.simpanBatas(kategoriId: 0, batas: 1000), isFalse);

      // Hapus.
      final id = c.ringkas.baris.first.anggaranId;
      expect(await c.hapusBatas(id), isTrue);
      expect(c.ringkas.baris, isEmpty);
      expect(c.status.value, PageStatus.kosong);

      c.onClose();
      Get.delete<AnggaranController>();
    });

    test('geserPeriode pindah bulan dan label ikut berubah', () async {
      final c = AnggaranController();
      Get.put<AnggaranController>(c);
      await _isiDataContoh();

      await c.muat();
      final bulanIni = c.periode.kunci;
      final labelAwal = c.labelPeriode;

      await c.geserPeriode(-1);
      expect(c.periode.kunci, isNot(bulanIni));
      expect(c.labelPeriode, isNot(labelAwal));
      expect(c.status.value, PageStatus.kosong, reason: 'bulan lalu kosong');

      await c.geserPeriode(1);
      expect(c.periode.kunci, bulanIni);
      expect(c.status.value, PageStatus.siap);

      c.onClose();
      Get.delete<AnggaranController>();
    });
  });

  group('state L12', () {
    testWidgets('loading: skeleton kartu, lalu kosong', (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabAnggaran(tester);

      final c = Get.find<AnggaranController>();
      c.status.value = PageStatus.loading;
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(AnggaranView),
          matching: find.byType(SkeletonBox),
        ),
        findsWidgets,
      );
      expect(find.byKey(const Key('daftar-anggaran')), findsNothing);

      c.status.value = PageStatus.kosong;
      await tester.pump();

      expect(find.byType(SkeletonBox), findsNothing);
      expect(find.text('Belum ada batas anggaran'), findsOneWidget);
      expect(find.text('Ikuti kuis'), findsOneWidget);
    });

    testWidgets('kosong tapi kuis sudah jalan: dua aksi, bukan Ikuti kuis',
        (tester) async {
      await _isiJawabanKuis();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabAnggaran(tester);

      expect(find.text('Anggaran bulan ini belum ada'), findsOneWidget);
      expect(find.text('Pakai rencana kuis'), findsOneWidget);
      expect(find.text('Tambah Batas'), findsOneWidget);
      expect(find.text('Ikuti kuis'), findsNothing);
    });

    testWidgets('kosong tanpa kuis: tombol Ikuti kuis -> L04, back jalan',
        (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabAnggaran(tester);

      expect(find.text('Belum ada batas anggaran'), findsOneWidget);
      expect(find.text('Ikuti kuis'), findsOneWidget);

      await tester.tap(find.text('Ikuti kuis'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(KuisView), findsOneWidget);

      final kembali = await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(kembali, isTrue);
      expect(find.byType(KuisView), findsNothing);
      expect(find.text('Belum ada batas anggaran'), findsOneWidget);
    });

    testWidgets('error: DB tak terdaftar + Coba lagi', (tester) async {
      Get.delete<DbHelper>();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabAnggaran(tester);

      expect(find.text('Data belum bisa dimuat'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(find.byType(MonevaBottomNav), findsOneWidget);
    });

    testWidgets('offline: strip di bawah header L12', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabAnggaran(tester);

      final strip = find.descendant(
        of: find.byType(AnggaranView),
        matching: find.byType(OfflineStrip),
      );
      expect(strip, findsNothing);

      Get.find<ConnectivityController>().offline.value = true;
      await tester.pump();

      expect(strip, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AnggaranView),
          matching: find.text('Lagi offline, data nyusul.'),
        ),
        findsOneWidget,
      );
    });
  });

  group('tampilan L12', () {
    testWidgets('kartu ringkasan, baris kategori, strip lewat', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabAnggaran(tester);

      // Kartu ringkasan (butir 2).
      expect(find.text('Total batas'), findsOneWidget);
      expect(find.text('Rp 1.000.000'), findsOneWidget);
      expect(find.text('Terpakai'), findsOneWidget);
      expect(find.text('Sisa'), findsOneWidget);
      expect(find.text('Rp 605.000'), findsOneWidget);
      expect(find.text('Rp 395.000'), findsOneWidget);
      expect(find.text('lewat'), findsNothing, reason: 'sisa total masih positif');

      // Baris kategori (butir 3) - urut: lewat dulu.
      expect(find.text('Hiburan'), findsOneWidget);
      expect(find.text('Melebihi Rp 10.000'), findsOneWidget);
      expect(find.text('105%'), findsOneWidget);
      expect(find.text('Rp 210.000 / Rp 200.000'), findsOneWidget);
      expect(find.text('40%'), findsOneWidget);
      expect(find.text('Ubah batas'), findsNWidgets(4));
      expect(
        find.textContaining('Ambang dari profilmu 75%'),
        findsOneWidget,
      );

      // Bar posisi lewat = paling atas (butir 4).
      expect(find.byKey(const Key('daftar-anggaran')), findsOneWidget);
    });

    testWidgets('progress bar: warna sesuai level (DESIGN 5.6)', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabAnggaran(tester);

      final bars = tester.widgetList<ProgressAnggaran>(
        find.byType(ProgressAnggaran),
      ).toList();

      expect(bars, hasLength(4));
      // Urutan kartu: lewat dulu (Hiburan), lalu 95%, 50%, 40%.
      expect(bars[0].rasio, closeTo(1.05, 0.001));
      expect(bars[0].warna(), const Color(0xFFEF4444), reason: 'lewat = danger');
      expect(bars[1].warna(), const Color(0xFFEF4444), reason: '95% = danger');
      expect(bars[2].warna(), const Color(0xFF22C55E), reason: '50% = success');
      expect(bars[3].warna(), const Color(0xFF22C55E), reason: '40% = success');

      // Level 'waspada' naikkan warna jadi warning walau persen < 75.
      expect(
        const ProgressAnggaran(rasio: 0.6, level: levelWaspada).warna(),
        const Color(0xFFF59E0B),
      );
      expect(
        const ProgressAnggaran(rasio: 0.76).warna(),
        const Color(0xFFF59E0B),
      );
    });

    testWidgets('sheet tambah batas: validasi kategori + nominal, simpan',
        (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabAnggaran(tester);

      await tester.tap(find.byTooltip('Tambah batas'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Tambah Batas Anggaran'), findsOneWidget);

      // Simpan tanpa pilih kategori + nominal -> 2 error.
      await tester.tap(find.text('Simpan'));
      await tester.pump();
      expect(find.text('Kategori wajib dipilih'), findsOneWidget);

      // Pilih kategori + stepper cepat.
      await tester.tap(find.text('Kuliah'));
      await tester.pump();
      await tester.tap(find.text('+10.000'));
      await tester.pump();
      await tester.tap(find.text('+10.000'));
      await tester.pump();
      expect(find.text('20.000'), findsOneWidget);

      await tester.tap(find.text('Simpan'));
      await tester.pump();
      await _tungguMuat(tester);
      await _tutupToast(tester);

      final rows = await helper.anggaranDao.periode(
        await _userIdSesi(),
        PeriodeBulan.dari(DateTime.now()).kunci,
      );
      expect(rows, hasLength(5));
      expect(
        rows.any((r) => r['kategori_id'] == 5 && r['batas_nominal'] == 20000),
        isTrue,
      );

      final c = Get.find<AnggaranController>();
      expect(c.ringkas.total, 1020000);
      expect(find.text('Kuliah'), findsOneWidget);
    });

    testWidgets('sheet edit batas: ubah nominal jadi muncul peringatan',
        (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabAnggaran(tester);

      // Kartu Makanan (40% dari 500.000) turunkan batas jadi 200.000 ->
      // pemakaian 200.000 = 100% -> bahaya.
      await tester.tap(_kartuKategori(tester, 'Makanan & Minuman'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Ubah Batas Anggaran'), findsOneWidget);
      expect(find.text('Makanan & Minuman'), findsNWidgets(2),
          reason: 'kartu + chip kategori terkunci di sheet');
      expect(find.text('Periode ${labelPeriode(PeriodeBulan.dari(DateTime.now()).kunci)}'),
          findsOneWidget);
      expect(find.text('500.000'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('field-batas')), '200000');
      await tester.pump();
      expect(find.text('200.000'), findsOneWidget);

      await tester.tap(find.text('Simpan'));
      await tester.pump();
      await _tungguMuat(tester);
      await _tutupToast(tester);

      final c = Get.find<AnggaranController>();
      final makanan = c.ringkas.baris.firstWhere((b) => b.kategoriId == 1);
      expect(makanan.batas, 200000);
      expect(makanan.persen, 100);
      expect(makanan.level, levelBahaya);
      expect(find.text('100%'), findsOneWidget);

      // Peringatan tercatat satu baris untuk kategori 1.
      final peringatan = await helper.peringatanDao.byUser(await _userIdSesi());
      final barisMakanan = peringatan
          .where((p) => p['kategori_id'] == 1)
          .toList();
      expect(barisMakanan, hasLength(1));
      expect(barisMakanan.first['level'], levelBahaya);
    });

    testWidgets('T19: sheet batas - pesan inline, batas atas 2 miliar',
        (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabAnggaran(tester);

      await tester.tap(_kartuKategori(tester, 'Makanan & Minuman'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // 0 ditolak, pesan inline di bawah field (bukan snackbar).
      await tester.enterText(find.byKey(const Key('field-batas')), '0');
      await tester.pump();
      await tester.tap(find.text('Simpan'));
      await tester.pump();
      expect(find.text('Batas harus lebih dari 0'), findsOneWidget);

      // Tepat 2 miliar sah.
      await tester.enterText(find.byKey(const Key('field-batas')), '2000000000');
      await tester.pump();
      await tester.tap(find.text('Simpan'));
      await tester.pump();
      await _tungguMuat(tester);
      await _tutupToast(tester);

      final c = Get.find<AnggaranController>();
      final makanan = c.ringkas.baris.firstWhere((b) => b.kategoriId == 1);
      expect(makanan.batas, 2000000000);

      // 1 rupiah di atas batas ditolak, dan batas lama tidak berubah.
      await tester.tap(_kartuKategori(tester, 'Makanan & Minuman'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.enterText(find.byKey(const Key('field-batas')), '2000000001');
      await tester.pump();
      await tester.tap(find.text('Simpan'));
      await tester.pump();
      expect(find.text('Batas maksimal Rp 2 miliar'), findsOneWidget);

      await Get.find<AnggaranController>().muat();
      await tester.pump();
      await _tungguMuat(tester);
      final setelah = Get.find<AnggaranController>().ringkas.baris
          .firstWhere((b) => b.kategoriId == 1);
      expect(setelah.batas, 2000000000, reason: 'nilai tak tersimpan');
    });

    testWidgets('sheet hapus batas -> kartu hilang, state kosong',
        (tester) async {
      await _batas(kategoriId: 1, nominal: 100000);
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabAnggaran(tester);

      final c = Get.find<AnggaranController>();
      expect(c.ringkas.baris, hasLength(1));

      await tester.tap(find.text('Ubah batas'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text('Hapus Batas'));
      await tester.pump();
      await _tungguMuat(tester);
      await _tutupToast(tester);

      expect(c.ringkas.baris, isEmpty);
      expect(c.status.value, PageStatus.kosong);
      expect(find.text('Belum ada batas anggaran'), findsOneWidget);
    });

    testWidgets('transaksi baru dari T09 langsung mengubah progres L12',
        (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);

      final c = Get.find<AnggaranController>();
      await c.muat();
      final sebelum = c.ringkas.baris.firstWhere((b) => b.kategoriId == 1);
      expect(sebelum.pemakaian, 200000);
      expect(sebelum.persen, 40);

      // Tambah transaksi lewat FAB L08 -> L09 (alur user asli).
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(TambahTransaksiView), findsOneWidget);

      await tester.enterText(find.byKey(const Key('field-nominal')), '150000');
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('field-deskripsi')),
        'belanja bulanan',
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      await tester.tap(find.text('Makanan & Minuman'));
      await tester.pump();

      await tester.tap(find.text('Simpan'));
      await tester.pump();
      await _tungguMuat(tester);
      await _tutupToast(tester);

      // L12 ikut ter-refresh walau tab-nya belum dibuka.
      final sesudah = Get.find<AnggaranController>().ringkas.baris
          .firstWhere((b) => b.kategoriId == 1);
      expect(sesudah.pemakaian, 350000);
      expect(sesudah.persen, 70);
      expect(sesudah.level, isNull, reason: '70% < ambang 75%');
      expect(Get.find<AnggaranController>().ringkas.terpakai, 755000);

      // Dan tampilannya benar waktu tab dibuka.
      await _bukaTabAnggaran(tester);
      expect(find.text('Rp 350.000 / Rp 500.000'), findsOneWidget);
      expect(find.text('70%'), findsOneWidget);
    });

    testWidgets('hapus transaksi L11 ikut menurunkan progres L12',
        (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);

      final c = Get.find<AnggaranController>();
      await c.muat();
      expect(
        c.ringkas.baris.firstWhere((b) => b.kategoriId == 3).pemakaian,
        210000,
      );

      // Hapus transaksi Hiburan dari L11.
      final barisHiburan = (await helper.transaksiDao.byUser(
        await _userIdSesi(),
      ))
          .firstWhere((t) => t['deskripsi'] == 'bioskop');
      await Get.find<DbHelper>().transaksiDao.delete(barisHiburan['id']! as int);
      await c.muat();

      expect(
        c.ringkas.baris.firstWhere((b) => b.kategoriId == 3).pemakaian,
        0,
      );
      expect(c.ringkas.terpakai, 395000);
    });
  });

  group('rekomendasi kuis (T22)', () {
    test('pakaiRencanaKuis: isi periode kosong + nilai alokasi + periode',
        () async {
      await _isiJawabanKuis();
      final c = AnggaranController();
      Get.put<AnggaranController>(c);
      await c.muat();

      final n = await c.pakaiRencanaKuis();
      expect(n, 5, reason: '5 kategori alokasi > 0, 4 lainnya dapat 0');

      final kunci = PeriodeBulan.dari(DateTime.now()).kunci;
      final baris = await helper.anggaranDao.periode(
        await _userIdSesi(),
        kunci,
      );
      expect(baris, hasLength(5));

      final perId = <int, double>{
        for (final b in baris)
          (b['kategori_id'] as num).toInt():
              (b['batas_nominal'] as num).toDouble(),
      };
      expect(perId.keys, unorderedEquals([1, 2, 4, 6, 7]),
          reason: 'Makanan, Transportasi, Belanja, Kos, Tagihan');
      // Sisa 1.200.000 dibagi proporsional bobot 1.830.000 (rumus T07),
      // disimpan dibulatkan ke bawah (rupiah utuh).
      expect(perId[1], 491803);
      expect(perId[6], 393442);
      expect(perId[2], 131147);
      expect(perId[4], 118032);
      expect(perId[7], 65573);
      for (final b in baris) {
        expect(b['periode'], kunci, reason: 'periode aktif chip L12');
      }
      expect(c.status.value, PageStatus.siap);

      c.onClose();
      Get.delete<AnggaranController>();
    });

    test('pakaiRencanaKuis: tidak menimpa baris yang sudah ada', () async {
      await _isiJawabanKuis();
      await _batas(kategoriId: 1, nominal: 123456);
      await _batas(kategoriId: 6, nominal: 700000);
      final c = AnggaranController();
      Get.put<AnggaranController>(c);
      await c.muat();

      final n = await c.pakaiRencanaKuis();
      expect(n, 3, reason: 'Makanan + Kos sudah ada, tinggal 3 kategori');

      final baris = await helper.anggaranDao.periode(
        await _userIdSesi(),
        PeriodeBulan.dari(DateTime.now()).kunci,
      );
      expect(baris, hasLength(5));
      final perId = <int, double>{
        for (final b in baris)
          (b['kategori_id'] as num).toInt():
              (b['batas_nominal'] as num).toDouble(),
      };
      expect(perId[1], 123456, reason: 'batas buatan user tidak ditimpa');
      expect(perId[6], 700000, reason: 'batas buatan user tidak ditimpa');
      expect(perId[2], 131147, reason: 'kategori baru pakai nilai kuis');

      c.onClose();
      Get.delete<AnggaranController>();
    });

    test('pakaiRencanaKuis: ikut periode aktif chip, bukan bulan berjalan',
        () async {
      await _isiJawabanKuis();
      final c = AnggaranController();
      Get.put<AnggaranController>(c);
      await c.muat();

      final bulanIni = PeriodeBulan.dari(DateTime.now()).kunci;
      await c.geserPeriode(-1);
      final lalu = PeriodeBulan.dari(
        DateTime(
          int.parse(bulanIni.substring(0, 4)),
          int.parse(bulanIni.substring(5, 7)) - 1,
          1,
        ),
      ).kunci;

      expect(await c.pakaiRencanaKuis(), 5);
      expect(
        await helper.anggaranDao.periode(await _userIdSesi(), lalu),
        hasLength(5),
      );
      expect(
        await helper.anggaranDao.periode(await _userIdSesi(), bulanIni),
        isEmpty,
        reason: 'bulan berjalan tidak ikut terisi',
      );

      c.onClose();
      Get.delete<AnggaranController>();
    });

    test('saranUntuk: alokasi per kategori, 0 untuk kategori tanpa saran',
        () async {
      await _isiJawabanKuis();
      final customId = await helper.kategoriDao.insert({
        'user_id': await _userIdSesi(),
        'nama': 'Kopi Susu',
        'warna': '#999999',
        'icon_key': 'titik-tiga',
        'kata_kunci': '',
        'is_bawaan': 0,
        'is_hidden': 0,
      });
      final c = AnggaranController();
      Get.put<AnggaranController>(c);
      await c.muat();

      expect(c.saranKuis, hasLength(5));
      expect(c.saranUntuk(1), closeTo(491803.28, 0.01));
      expect(c.saranUntuk(6), closeTo(393442.62, 0.01));
      expect(c.saranUntuk(2), closeTo(131147.54, 0.01));
      expect(c.saranUntuk(4), closeTo(118032.79, 0.01));
      expect(c.saranUntuk(7), closeTo(65573.77, 0.01));
      expect(c.saranUntuk(3), 0, reason: 'Hiburan alokasi 0');
      expect(c.saranUntuk(9), 0, reason: 'Lainnya alokasi 0');
      expect(c.saranUntuk(customId), 0, reason: 'kustom tanpa mapping kuis');
      expect(c.saranUntuk(null), 0, reason: 'kategori belum dipilih');

      c.onClose();
      Get.delete<AnggaranController>();
    });

    test('tanpa jawaban kuis: tanpa saran, seed 0 baris', () async {
      final c = AnggaranController();
      Get.put<AnggaranController>(c);
      await c.muat();

      expect(c.saranKuis, isEmpty);
      expect(c.saranUntuk(1), 0);
      expect(await c.pakaiRencanaKuis(), 0);
      expect(
        await helper.anggaranDao.periode(
          await _userIdSesi(),
          PeriodeBulan.dari(DateTime.now()).kunci,
        ),
        isEmpty,
      );

      c.onClose();
      Get.delete<AnggaranController>();
    });

    testWidgets('state kosong setelah kuis: dua aksi, Pakai rencana kuis',
        (tester) async {
      await _isiJawabanKuis();
      await _profil(0.75);
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabAnggaran(tester);

      expect(find.text('Anggaran bulan ini belum ada'), findsOneWidget);
      expect(find.text('Pakai rencana kuis'), findsOneWidget);
      expect(find.text('Tambah Batas'), findsOneWidget);
      expect(find.text('Ikuti kuis'), findsNothing);

      await tester.tap(find.text('Pakai rencana kuis'));
      await tester.pump();
      await _tungguMuat(tester);

      expect(
        await helper.anggaranDao.periode(
          await _userIdSesi(),
          PeriodeBulan.dari(DateTime.now()).kunci,
        ),
        hasLength(5),
      );
      expect(
        find.text('Anggaran dari rencana kuis sudah dipasang'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('daftar-anggaran')), findsOneWidget,
          reason: 'daftar muat ulang setelah seed');

      await _tutupToast(tester);
    });

    testWidgets('sheet: pill Saran kuis + Pakai salin ke field', (tester) async {
      await _isiJawabanKuis();
      await _profil(0.75);
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabAnggaran(tester);

      await tester.tap(find.text('Tambah Batas'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Tambah Batas Anggaran'), findsOneWidget);
      expect(find.textContaining('Saran kuis'), findsNothing,
          reason: 'pill baru muncul setelah kategori dipilih');

      // Pratinjau saran di L12 juga punya "Makanan & Minuman" - pakai yang
      // terakhir di tree (opsi di dalam sheet), biar ga ambigu.
      await tester.tap(find.text('Makanan & Minuman').last);
      await tester.pump();
      expect(find.text('Saran kuis: Rp 491.803 / bulan'), findsOneWidget);

      await tester.tap(find.text('Pakai'));
      await tester.pump();
      expect(find.text('491.803'), findsOneWidget,
          reason: 'Pakai menyalin saran ke field nominal');

      // Simpan tetap baca field yang diedit user, bukan nilai rekomendasi.
      await tester.enterText(find.byKey(const Key('field-batas')), '500000');
      await tester.pump();
      await tester.tap(find.text('Simpan'));
      await tester.pump();
      await _tungguMuat(tester);
      await _tutupToast(tester);

      final rows = await helper.anggaranDao.periode(
        await _userIdSesi(),
        PeriodeBulan.dari(DateTime.now()).kunci,
      );
      expect(rows, hasLength(1));
      expect(rows.single['kategori_id'], 1);
      expect(rows.single['batas_nominal'], 500000);
    });

    testWidgets('sheet tanpa kuis: tanpa pill saran', (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabAnggaran(tester);

      expect(find.text('Ikuti kuis'), findsOneWidget);
      await tester.tap(find.byTooltip('Tambah batas'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Tambah Batas Anggaran'), findsOneWidget);
      await tester.tap(find.text('Makanan & Minuman'));
      await tester.pump();

      expect(find.textContaining('Saran kuis'), findsNothing);
      expect(find.text('Pakai'), findsNothing);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
    });
  });

  group('helper rencana kuis (T24)', () {
    Future<List<Map<String, Object?>>> kategoriOpsi() async => [
          ...await helper.kategoriDao.bawaan(),
          ...await helper.kategoriDao.milikUser(await _userIdSesi()),
        ];

    test('hitungSaranKuis: alokasi > 0 saja, mapping nama -> id', () async {
      await _isiJawabanKuis();
      final saran = await hitungSaranKuis(
        helper,
        await _userIdSesi(),
        await kategoriOpsi(),
      );

      expect(saran.keys, unorderedEquals([1, 2, 4, 6, 7]),
          reason: 'Makanan, Transportasi, Belanja, Kos, Tagihan');
      expect(saran[1], closeTo(491803.28, 0.01));
      expect(saran[6], closeTo(393442.62, 0.01));
      expect(saran[2], closeTo(131147.54, 0.01));
      expect(saran[4], closeTo(118032.79, 0.01));
      expect(saran[7], closeTo(65573.77, 0.01));
      expect(saran.values.every((v) => v > 0), isTrue,
          reason: 'alokasi 0 tidak ikut masuk');
    });

    test('hitungSaranKuis: tanpa jawaban kuis hasilnya kosong', () async {
      final saran = await hitungSaranKuis(
        helper,
        await _userIdSesi(),
        await kategoriOpsi(),
      );
      expect(saran, isEmpty);
    });

    test('pasangRencana: isi kategori kosong, tidak timpa baris ada',
        () async {
      await _isiJawabanKuis();
      await _batas(kategoriId: 1, nominal: 123456);
      final uid = await _userIdSesi();
      final kunci = PeriodeBulan.dari(DateTime.now()).kunci;
      final saran = await hitungSaranKuis(helper, uid, await kategoriOpsi());

      final n = await pasangRencana(helper, uid, kunci, saran);
      expect(n, 4, reason: '5 saran - Makanan sudah ada baris');

      final perId = <int, double>{
        for (final b in await helper.anggaranDao.periode(uid, kunci))
          (b['kategori_id'] as num).toInt():
              (b['batas_nominal'] as num).toDouble(),
      };
      expect(perId, hasLength(5));
      expect(perId[1], 123456, reason: 'batas lama tidak ditimpa');
      expect(perId[2], 131147);
      expect(perId[4], 118032);
      expect(perId[6], 393442);
      expect(perId[7], 65573);
    });

    test('pasangRencana: semua baris sudah ada, hasil 0', () async {
      await _isiJawabanKuis();
      final uid = await _userIdSesi();
      final kunci = PeriodeBulan.dari(DateTime.now()).kunci;
      final saran = await hitungSaranKuis(helper, uid, await kategoriOpsi());
      await pasangRencana(helper, uid, kunci, saran);

      expect(await pasangRencana(helper, uid, kunci, saran), 0,
          reason: 'panggil ulang tanpa baris baru');
      expect(await helper.anggaranDao.periode(uid, kunci), hasLength(5));
    });
  });

  group('state kosong dua aksi (T24-3)', () {
    testWidgets('belum kuis: Tambah Batas utama + Ikuti kuis sekunder',
        (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabAnggaran(tester);

      expect(find.text('Belum ada batas anggaran'), findsOneWidget);
      expect(find.text('Tambah Batas'), findsOneWidget);
      expect(find.text('Ikuti kuis'), findsOneWidget);

      // Tambah Batas tetap buka sheet, ga ada jalan buntu ke kuis.
      await tester.tap(find.text('Tambah Batas'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Tambah Batas Anggaran'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
    });

    testWidgets('sudah kuis: pratinjau saran (nama + rupiah) + dua aksi',
        (tester) async {
      await _isiJawabanKuis();
      await _profil(0.75);
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabAnggaran(tester);

      expect(find.text('Pakai rencana kuis'), findsOneWidget);
      expect(find.text('Tambah Batas'), findsOneWidget);

      // Pratinjau saran: nama kategori kiri + formatRupiah kanan.
      expect(find.text('Makanan & Minuman'), findsOneWidget);
      expect(find.text(formatRupiah(491803.28)), findsOneWidget);
      expect(find.text('Kos & Tempat Tinggal'), findsOneWidget);
      expect(find.text(formatRupiah(393442.62)), findsOneWidget);
    });
  });
}
