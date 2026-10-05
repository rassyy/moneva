// T18 - Notifikasi anggaran + K-Means di alur kuis.
//
// Bagian notifikasi:
// - level peringatan naik (waspada -> bahaya -> lewat) = satu notifikasi
// - refresh dengan level yang sama = TIDAK ada notifikasi (anti-spam)
// - t_user.izin_notifikasi = 0 = tidak ada notifikasi sama sekali
// - isi notifikasi sesuai kontrak PRD bagian 8
// - tap notifikasi -> L15
//
// Bagian K-Means (L07):
// - skor_sensitivitas hasil K-Means tersimpan ke t_profil_keuangan
// - ambang L12 ikut berubah karena baca skor_sensitivitas itu
// - label klaster tidak disimpan maupun ditampilkan (kontrak L17)

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/ai/ai_service.dart';
import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/date/sekarang.dart';
import 'package:moneva/core/notifikasi/notifikasi_service.dart';
import 'package:moneva/core/notifikasi/notifikasi_spec.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/widgets/main_bottom_nav.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/anggaran/anggaran_controller.dart';
import 'package:moneva/features/anggaran/anggaran_model.dart';
import 'package:moneva/features/onboarding/hasil_rencana_controller.dart';
import 'package:moneva/features/peringatan/peringatan_view.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late DbHelper helper;
late NotifikasiService notifikasi;

/// Jam tetap supaya periode bulan aktif = Oktober 2026 (senada test lain).
final DateTime _tetap = DateTime(2026, 10, 5, 9, 15);

String dua(int n) => n.toString().padLeft(2, '0');

String tanggalOktober(int hari) => '2026-10-${dua(hari)}T10:00:00';

Future<int> _userId() async => (await helper.userDao.sesiAktif())!['id']! as int;

Future<void> _batas(int kategoriId, double nominal) async {
  await helper.anggaranDao.simpanBatas(
    userId: await _userId(),
    kategoriId: kategoriId,
    periodeBulan: '2026-10',
    batasNominal: nominal,
  );
}

Future<void> _keluar(int kategoriId, double nominal, int hari) async {
  await helper.transaksiDao.insert({
    'user_id': await _userId(),
    'kategori_id': kategoriId,
    'dompet_id': null,
    'jenis': 'keluar',
    'nominal': nominal,
    'deskripsi': 'belanja',
    'tanggal': tanggalOktober(hari),
    'sumber_prediksi': 'manual',
    'confidence': null,
  });
}

/// Batas 100.000 untuk kategori 1 -> rasio = nominal / 100000.
Future<void> _siapkanKategori1({required double pemakaian}) async {
  await _batas(1, 100000);
  await _keluar(1, pemakaian, 2);
}

Future<void> _pumpAnggaran(WidgetTester tester) async {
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
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump();

  await tester.tap(
    find.descendant(
      of: find.byType(MonevaBottomNav),
      matching: find.text('Anggaran'),
    ),
  );
  await tester.pump();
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
    kunciTanggal(_tetap);
    helper = await DbHelper.open(path: inMemoryDatabasePath);
    Get.put<DbHelper>(helper);
    await helper.userDao.tamu();

    // Hook test: tidak menyentuh plugin, hanya mencatat.
    notifikasi = NotifikasiService();
    notifikasi.kirimUji = (_) async {};
    Get.put<NotifikasiService>(notifikasi);
  });

  tearDown(() async {
    lepasKunciTanggal();
    await helper.close();
    Get.reset();
  });

  group('naikLevel (deteksi eskalasi)', () {
    test('level baru lebih parah dari level lama = eskalasi', () {
      expect(AnggaranController.naikLevel('waspada', 'bahaya'), isTrue);
      expect(AnggaranController.naikLevel('bahaya', 'lewat'), isTrue);
      expect(AnggaranController.naikLevel('waspada', 'lewat'), isTrue);
    });

    test('level sama atau lebih ringan = bukan eskalasi', () {
      expect(AnggaranController.naikLevel('waspada', 'waspada'), isFalse);
      expect(AnggaranController.naikLevel('bahaya', 'waspada'), isFalse);
      expect(AnggaranController.naikLevel('lewat', 'bahaya'), isFalse);
    });

    test('belum ada baris = eskalasi pertama; level null = tidak ada', () {
      expect(AnggaranController.naikLevel(null, 'waspada'), isTrue);
      expect(AnggaranController.naikLevel('waspada', null), isFalse);
    });
  });

  group('isi notifikasi (kontrak PRD bagian 8)', () {
    test('judul berisi nama kategori + MONEVA, pesan "{persen} persen ..."', () {
      final n = buatNotifikasiAnggaran(
        kategoriId: 1,
        periode: '2026-10',
        level: 'bahaya',
        namaKategori: 'Makanan & Minuman',
        persen: 92.7,
      );

      expect(n.judul, 'MONEVA · Makanan & Minuman');
      expect(n.pesan, '92 persen dari batas bulan ini terpakai',
          reason: 'persen floor, sama dengan L12 (DESIGN bagian 4)');
    });

    test('id notifikasi stabil per kategori+periode+level', () {
      final a = NotifikasiService.idNotifikasi(1, '2026-10', 'waspada');
      final b = NotifikasiService.idNotifikasi(1, '2026-10', 'waspada');
      final lainLevel = NotifikasiService.idNotifikasi(1, '2026-10', 'lewat');
      final lainBulan = NotifikasiService.idNotifikasi(1, '2026-11', 'waspada');
      final lainKategori = NotifikasiService.idNotifikasi(2, '2026-10', 'waspada');

      expect(a, b, reason: 'notifikasi sama = id sama = menimpa diri sendiri');
      expect(a, isNot(lainLevel));
      expect(a, isNot(lainBulan));
      expect(a, isNot(lainKategori));
    });
  });

  group('notifikasi dari L12 (anti-spam + izin)', () {
    testWidgets('naik ke-each level = satu notifikasi per level', (tester) async {
      // 80% -> waspada, lalu 92% -> bahaya, lalu 110% -> lewat.
      await _siapkanKategori1(pemakaian: 80000);
      await _pumpAnggaran(tester);

      expect(notifikasi.terkirim, hasLength(1));
      expect(notifikasi.terkirim.first.level, 'waspada');
      expect(notifikasi.terkirim.first.judul, contains('Makanan & Minuman'));
      expect(notifikasi.terkirim.first.pesan, '80 persen dari batas bulan ini terpakai');

      await _keluar(1, 12000, 3); // total 92.000 = 92%
      await Get.find<AnggaranController>().muat();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(notifikasi.terkirim, hasLength(2));
      expect(notifikasi.terkirim.last.level, 'bahaya');
      expect(notifikasi.terkirim.last.pesan, '92 persen dari batas bulan ini terpakai');

      await _keluar(1, 18000, 4); // total 110.000 = 110%
      await Get.find<AnggaranController>().muat();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(notifikasi.terkirim, hasLength(3));
      expect(notifikasi.terkirim.last.level, 'lewat');
      expect(notifikasi.terkirim.last.pesan, '110 persen dari batas bulan ini terpakai');
    });

    testWidgets('refresh berkali-kali = tidak ada notifikasi tambahan',
        (tester) async {
      await _siapkanKategori1(pemakaian: 80000);
      await _pumpAnggaran(tester);

      expect(notifikasi.terkirim, hasLength(1), reason: 'eskalasi pertama');

      for (var i = 0; i < 3; i++) {
        await Get.find<AnggaranController>().muat();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pump();
      }

      expect(notifikasi.terkirim, hasLength(1),
          reason: 'level sama tidak memicu notifikasi baru');
    });

    testWidgets('izin_notifikasi = 0 = tidak ada notifikasi', (tester) async {
      await helper.userDao.simpanNotifikasi(await _userId(), false);
      await _siapkanKategori1(pemakaian: 80000);
      await _pumpAnggaran(tester);

      expect(notifikasi.terkirim, isEmpty);

      //_datanya tetap ditulis - matikan notifikasi bukan matikan peringatan.
      final peringatan = await helper.peringatanDao.byUser(await _userId());
      expect(peringatan, hasLength(1));
      expect(peringatan.first['level'], 'waspada');
    });

    testWidgets('di bawah ambang = tidak ada notifikasi', (tester) async {
      await _siapkanKategori1(pemakaian: 60000); // 60% < 75%
      await _pumpAnggaran(tester);

      expect(notifikasi.terkirim, isEmpty);
    });

    testWidgets('satu notifikasi per kategori, bukan per semua baris',
        (tester) async {
      await _batas(1, 100000);
      await _keluar(1, 80000, 2);
      await _batas(2, 100000);
      await _keluar(2, 95000, 3); // 95% -> bahaya
      await _pumpAnggaran(tester);

      expect(notifikasi.terkirim, hasLength(2));
      expect(
        notifikasi.terkirim.map((n) => n.kategoriId).toSet(),
        {1, 2},
        reason: 'tiap kategori punya notif sendiri',
      );
    });
  });

  group('tap notifikasi', () {
    testWidgets('payload L15 -> buka Daftar Peringatan', (tester) async {
      await _siapkanKategori1(pemakaian: 80000);
      await _pumpAnggaran(tester);

      notifikasi.bukaDariPayload(AppRoutes.peringatan);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(find.byType(PeringatanView), findsOneWidget);
    });

    test('payload lain diabaikan', () {
      // Tidak ada Get.context di test murni -> tidak boleh melempar.
      notifikasi.bukaDariPayload(AppRoutes.hutang);
      notifikasi.bukaDariPayload(null);
    });
  });

  group('K-Means di alur kuis (L07)', () {
    Future<void> isiJawaban() async {
      final userId = await _userId();
      await helper.userDao.simpanStatus(userId, 'mahasiswa');
      await helper.jawabanKuisDao.simpan(userId, 'Q1', nominal: 1500000);
      await helper.jawabanKuisDao.simpan(userId, 'Q11', nominal: 300000);
      await helper.jawabanKuisDao.simpan(userId, 'Q7', nominal: 25000);
      await helper.jawabanKuisDao.simpan(
        userId,
        'Q10',
        pilihan: 'Nabung dulu',
      );
    }

    test('profil K-Means tersimpan ke t_profil_keuangan', () async {
      await isiJawaban();

      final kontrol = HasilRencanaController();
      kontrol.profilUji = (_) => const ProfilCluster(0.82, 'ketat');
      await kontrol.muat();

      final profil = await helper.profilKeuanganDao.byUser(await _userId());
      expect(profil, isNotNull);
      expect(profil!['skor_sensitivitas'], closeTo(0.82, 0.0001));
      expect(profil['hasil_kmeans'], 'ketat', reason: 'tone, bukan label klaster');
      expect(kontrol.skorSensitivitas, closeTo(0.82, 0.0001));
      expect(kontrol.tone, 'ketat');
    });

    test('label klaster tidak disimpan ke DB', () async {
      await isiJawaban();

      final kontrol = HasilRencanaController();
      kontrol.profilUji = (_) => const ProfilCluster(0.75, 'menengah');
      await kontrol.muat();

      final hasil = (await helper.profilKeuanganDao.byUser(await _userId()))!
          ['hasil_kmeans'] as String;
      expect(hasil, 'menengah');
      expect(hasil, isNot(contains('cluster')));
      expect(hasil, isNot(contains('label')));
    });

    test('K-Means gagal = L07 tetap tampil, skor null', () async {
      await isiJawaban();

      final kontrol = HasilRencanaController();
      kontrol.profilUji = (_) => throw StateError('model tidak termuat');
      await kontrol.muat();

      expect(kontrol.rencana, isNotNull, reason: 'L07 tetap punya alokasi');
      expect(kontrol.skorSensitivitas, isNull);
      expect(await helper.profilKeuanganDao.byUser(await _userId()), isNull);
    });

    testWidgets('skor K-Means mengubah ambang L12', (tester) async {
      await isiJawaban();

      final kontrol = HasilRencanaController();
      kontrol.profilUji = (_) => const ProfilCluster(0.70, 'ketat');
      await kontrol.muat();

      // 72%: di bawah ambang bawaan 0.75 (jadi tanpa K-Means tidak muncul),
      // tapi di atas ambang K-Means 0.70 (jadi dengan K-Means = waspada).
      await _siapkanKategori1(pemakaian: 72000);
      await _pumpAnggaran(tester);

      final anggaran = Get.find<AnggaranController>();
      expect(anggaran.adaProfil, isTrue);
      expect(anggaran.ambang, closeTo(0.70, 0.0001));
      expect(anggaran.ringkas.baris.first.level, 'waspada');
      expect(notifikasi.terkirim, hasLength(1));
    });

    testWidgets('tanpa K-Means, 72% belum memicu waspada', (tester) async {
      await _siapkanKategori1(pemakaian: 72000);
      await _pumpAnggaran(tester);

      final anggaran = Get.find<AnggaranController>();
      expect(anggaran.adaProfil, isFalse);
      expect(anggaran.ambang, closeTo(kAmangWaspadaBawaan, 0.0001));
      expect(anggaran.ringkas.baris.first.level, isNull);
      expect(notifikasi.terkirim, isEmpty);
    });
  });
}