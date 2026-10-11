// T14 - L15 Daftar Peringatan + badge lonceng:
// - urut list: paling mendesak dulu (lewat > bahaya > waspada), lalu terbaru
// - baris: judul "{Kategori} {persen}% terpakai", subteks sisa, waktu relatif,
//   titik `info` kalau belum dibaca, tombol "Abaikan"
// - tap item -> tandai dibaca + tab Anggaran + L15 tertutup + fokusKategoriId
// - tombol header "Tandai semua dibaca"
// - badge lonceng di header L08 dan L13 ikut jumlah belum dibaca (satu sumber)
// - 4 state + stack tanpa bottom nav

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/connectivity/connectivity_controller.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/state/badge_bell_controller.dart';
import 'package:moneva/core/state/page_state_controller.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/widgets/app_card.dart';
import 'package:moneva/core/widgets/bell_badge_button.dart';
import 'package:moneva/core/widgets/main_bottom_nav.dart';
import 'package:moneva/core/widgets/offline_strip.dart';
import 'package:moneva/core/widgets/skeleton.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/anggaran/anggaran_controller.dart';
import 'package:moneva/features/anggaran/anggaran_view.dart';
import 'package:moneva/features/home/home_view.dart';
import 'package:moneva/features/home/ringkas_bulan.dart';
import 'package:moneva/features/peringatan/peringatan_controller.dart';
import 'package:moneva/features/peringatan/peringatan_model.dart';
import 'package:moneva/features/peringatan/peringatan_view.dart';
import 'package:moneva/features/profil/profil_view.dart';
import 'package:moneva/features/shell/shell_controller.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late DbHelper helper;

String dua(int n) => n.toString().padLeft(2, '0');

Future<int> _userIdSesi() async =>
    (await helper.userDao.sesiAktif())!['id']! as int;

/// Bikin batas + transaksi, lalu panggil AnggaranController supaya
/// t_peringatan ditulis lewat alur app yang sama dengan L12 (bukan insert
/// manual) - ini yang menguji integrasi L15 dengan T11.
Future<void> _siapkanPeringatan({
  required int kategoriId,
  required double batas,
  required double keluar,
}) async {
  final userId = await _userIdSesi();
  final p = PeriodeBulan.dari(DateTime.now());

  await helper.anggaranDao.simpanBatas(
    userId: userId,
    kategoriId: kategoriId,
    periodeBulan: p.kunci,
    batasNominal: batas,
  );
  await helper.transaksiDao.insert({
    'user_id': userId,
    'kategori_id': kategoriId,
    'dompet_id': null,
    'jenis': 'keluar',
    'nominal': keluar,
    'deskripsi': 'belanja',
    'tanggal': '${p.kunci}-${dua(3)}T10:00:00',
    'sumber_prediksi': 'manual',
    'confidence': null,
  });

  final anggaran = AnggaranController();
  Get.put<AnggaranController>(anggaran);
  await anggaran.muat();
  anggaran.onClose();
  Get.delete<AnggaranController>();
}

/// Tulis tiga peringatan dengan level berbeda + waktu berbeda.
Future<void> _tulisTigaPeringatan() async {
  final userId = await _userIdSesi();

  Future<void> warning({
    required int kategoriId,
    required double persen,
    required String level,
    required int jamLalu,
    bool dibaca = false,
  }) async {
    await helper.peringatanDao.insert({
      'user_id': userId,
      'anggaran_id': kategoriId,
      'kategori_id': kategoriId,
      'level': level,
      'persen_pemakaian': persen,
      'sudah_dibaca': dibaca ? 1 : 0,
      'dibuat_pada': DateTime.now()
          .subtract(Duration(hours: jamLalu))
          .toIso8601String(),
    });
  }

  // Urut level: "lewat" harus di atas walau barisnya paling lama.
  await warning(
    kategoriId: 3,
    persen: 105,
    level: levelLewat,
    jamLalu: 50,
  );
  await warning(
    kategoriId: 7,
    persen: 95,
    level: levelBahaya,
    jamLalu: 26,
  );
  await warning(
    kategoriId: 1,
    persen: 80,
    level: levelWaspada,
    jamLalu: 2,
  );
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

/// Buka L15 lewat lonceng di header L08 (alur user asli).
Future<void> _bukaLoncengBeranda(WidgetTester tester) async {
  await tester.tap(find.byType(BellBadgeButton).first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump();
}

/// Buka L15 lewat route langsung.
Future<void> _bukaLangsung(WidgetTester tester) async {
  Get.toNamed<void>(AppRoutes.peringatan);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump();
}

Future<void> _bukaTabProfil(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(MonevaBottomNav),
      matching: find.byIcon(Icons.person_outline),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Kartu kategori L12 yang lagi tersorot dari L15 (AppCard `tonal` = latar
/// dan border warna primary).
Finder _kartuFokus() => find.descendant(
      of: find.byType(AnggaranView),
      matching: find.byWidgetPredicate((w) => w is AppCard && w.tonal),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    helper = await DbHelper.open(path: inMemoryDatabasePath);
    Get.put<DbHelper>(helper);
    // Di app nyata didaftarkan AppBinding (permanent). Di unit test tidak ada
    // GetMaterialApp, jadi didaftarkan manual biar Get.find jalan.
    Get.put<BadgeBellController>(BadgeBellController());
    await helper.userDao.tamu();
  });

  tearDown(() async {
    await helper.close();
    Get.reset();
  });

  group('model L15', () {
    test('peringkat level: lewat > bahaya > waspada', () {
      expect(peringkatLevel(levelLewat), greaterThan(peringkatLevel(levelBahaya)));
      expect(
        peringkatLevel(levelBahaya),
        greaterThan(peringkatLevel(levelWaspada)),
      );
      expect(peringkatLevel(null), 0);
    });

    test('urutkan: level dulu, tie percent, tie waktu terbaru', () {
      final hasil = urutkanPeringatan([
        const BarisPeringatan(
          id: 1,
          anggaranId: 1,
          kategoriId: 1,
          level: levelWaspada,
          persen: 80,
          sudahDibaca: false,
          dibuatPada: '2026-10-03T10:00:00',
          namaKategori: 'Makanan',
          sisaAnggaran: 50000,
        ),
        const BarisPeringatan(
          id: 2,
          anggaranId: 3,
          kategoriId: 3,
          level: levelLewat,
          persen: 105,
          sudahDibaca: false,
          dibuatPada: '2026-10-01T10:00:00',
          namaKategori: 'Hiburan',
          sisaAnggaran: -10000,
        ),
        const BarisPeringatan(
          id: 3,
          anggaranId: 7,
          kategoriId: 7,
          level: levelBahaya,
          persen: 95,
          sudahDibaca: false,
          dibuatPada: '2026-10-02T10:00:00',
          namaKategori: 'Tagihan',
          sisaAnggaran: 20000,
        ),
      ]);

      expect(hasil.map((b) => b.id), [2, 3, 1],
          reason: 'lewat dulu walau paling lama');
    });

    test('urutkan tie level: persen tertinggi dulu', () {
      final hasil = urutkanPeringatan([
        const BarisPeringatan(
          id: 1,
          anggaranId: 1,
          kategoriId: 1,
          level: levelWaspada,
          persen: 78,
          sudahDibaca: false,
          dibuatPada: '2026-10-03T10:00:00',
          namaKategori: 'A',
          sisaAnggaran: 1,
        ),
        const BarisPeringatan(
          id: 2,
          anggaranId: 2,
          kategoriId: 2,
          level: levelWaspada,
          persen: 88,
          sudahDibaca: false,
          dibuatPada: '2026-10-01T10:00:00',
          namaKategori: 'B',
          sisaAnggaran: 2,
        ),
      ]);

      expect(hasil.map((b) => b.id), [2, 1]);
    });

    test('judul + subteks baris', () {
      const baris = BarisPeringatan(
        id: 1,
        anggaranId: 1,
        kategoriId: 1,
        level: levelWaspada,
        persen: 80,
        sudahDibaca: false,
        dibuatPada: '2026-10-03T10:00:00',
        namaKategori: 'Makanan & Minuman',
        sisaAnggaran: 36000,
      );

      expect(baris.judul, 'Makanan & Minuman 80% terpakai');
      expect(baris.subteks, 'sisa Rp 36.000');
      expect(baris.bahaya, isFalse);
    });

    test('subteks: lewat batas dan batas hilang', () {
      const lewat = BarisPeringatan(
        id: 1,
        anggaranId: 1,
        kategoriId: 1,
        level: levelLewat,
        persen: 105,
        sudahDibaca: false,
        dibuatPada: '2026-10-03T10:00:00',
        namaKategori: 'Hiburan',
        sisaAnggaran: -10000,
      );
      const tanpaBatas = BarisPeringatan(
        id: 2,
        anggaranId: 2,
        kategoriId: 2,
        level: levelWaspada,
        persen: 76,
        sudahDibaca: false,
        dibuatPada: '2026-10-03T10:00:00',
        namaKategori: 'Kos',
        sisaAnggaran: null,
      );

      expect(lewat.subteks, 'sudah lewat batas');
      expect(lewat.bahaya, isTrue);
      expect(tanpaBatas.subteks, 'batas hampir habis');
    });

    test('waktu relatif', () {
      final now = DateTime(2026, 10, 3, 12);
      expect(
        waktuRelatif(now.subtract(const Duration(seconds: 20)).toIso8601String(),
            sekarang: now),
        'baru saja',
      );
      expect(
        waktuRelatif(now.subtract(const Duration(minutes: 5)).toIso8601String(),
            sekarang: now),
        '5 menit lalu',
      );
      expect(
        waktuRelatif(now.subtract(const Duration(hours: 2)).toIso8601String(),
            sekarang: now),
        '2 jam lalu',
      );
      expect(
        waktuRelatif(now.subtract(const Duration(days: 3)).toIso8601String(),
            sekarang: now),
        '3 hari lalu',
      );
      expect(waktuRelatif('bukan tanggal'), '');
    });
  });

  group('DAO peringatan', () {
    test('urutDesakan: lewat > bahaya > waspada, tie terbaru dulu', () async {
      final userId = await _userIdSesi();
      await helper.peringatanDao.insert({
        'user_id': userId,
        'anggaran_id': 1,
        'kategori_id': 1,
        'level': levelWaspada,
        'persen_pemakaian': 80,
        'sudah_dibaca': 0,
        'dibuat_pada': '2026-10-03T10:00:00',
      });
      await helper.peringatanDao.insert({
        'user_id': userId,
        'anggaran_id': 2,
        'kategori_id': 2,
        'level': levelLewat,
        'persen_pemakaian': 105,
        'sudah_dibaca': 0,
        'dibuat_pada': '2026-10-01T10:00:00',
      });
      await helper.peringatanDao.insert({
        'user_id': userId,
        'anggaran_id': 3,
        'kategori_id': 3,
        'level': levelBahaya,
        'persen_pemakaian': 95,
        'sudah_dibaca': 0,
        'dibuat_pada': '2026-10-02T10:00:00',
      });

      final rows = await helper.peringatanDao.urutDesakan(userId);

      expect(rows.map((r) => r['level']),
          [levelLewat, levelBahaya, levelWaspada]);
    });

    test('hitungBelumDibaca hanya yang belum dibaca', () async {
      final userId = await _userIdSesi();
      for (var i = 0; i < 3; i++) {
        await helper.peringatanDao.insert({
          'user_id': userId,
          'anggaran_id': i + 1,
          'kategori_id': i + 1,
          'level': levelWaspada,
          'persen_pemakaian': 80,
          'sudah_dibaca': i == 0 ? 1 : 0,
          'dibuat_pada': '2026-10-0${i + 1}T10:00:00',
        });
      }

      expect(await helper.peringatanDao.hitungBelumDibaca(userId), 2);

      await helper.peringatanDao.tandaiSemuaDibaca(userId);
      expect(await helper.peringatanDao.hitungBelumDibaca(userId), 0);
    });

    test('tandaiSemuaDibaca tidak menyentuh yang sudah dibaca', () async {
      final userId = await _userIdSesi();
      final a = await helper.peringatanDao.insert({
        'user_id': userId,
        'anggaran_id': 1,
        'kategori_id': 1,
        'level': levelWaspada,
        'persen_pemakaian': 80,
        'sudah_dibaca': 0,
        'dibuat_pada': '2026-10-01T10:00:00',
      });
      await helper.peringatanDao.insert({
        'user_id': userId,
        'anggaran_id': 2,
        'kategori_id': 2,
        'level': levelWaspada,
        'persen_pemakaian': 80,
        'sudah_dibaca': 1,
        'dibuat_pada': '2026-10-02T10:00:00',
      });

      final jumlah = await helper.peringatanDao.tandaiSemuaDibaca(userId);

      expect(jumlah, 1, reason: 'cuma satu yang belum dibaca');
      expect((await helper.peringatanDao.byId(a))!['sudah_dibaca'], 1);
    });
  });

  group('controller L15', () {
    test('muat: urut level, nama kategori, sisa batas', () async {
      await _tulisTigaPeringatan();
      final c = PeringatanController();
      Get.put<PeringatanController>(c);

      await c.muat();

      expect(c.status.value, PageStatus.siap);
      expect(c.daftar, hasLength(3));
      expect(
        c.daftar.map((b) => b.level),
        [levelLewat, levelBahaya, levelWaspada],
      );

      // Kategori 3 = Hiburan, 7 = Tagihan, 1 = Makanan (seed T02).
      expect(c.daftar[0].namaKategori, 'Hiburan');
      expect(c.daftar[0].persen, 105);
      expect(c.daftar[0].sudahDibaca, isFalse);
      expect(c.daftar[2].namaKategori, 'Makanan & Minuman');
      expect(c.badge.jumlahBelumDibaca.value, 3);

      c.onClose();
      Get.delete<PeringatanController>();
    });

    test('tanpa peringatan -> state kosong + badge 0', () async {
      final c = PeringatanController();
      Get.put<PeringatanController>(c);

      await c.muat();

      expect(c.status.value, PageStatus.kosong);
      expect(c.daftar, isEmpty);
      expect(c.badge.jumlahBelumDibaca.value, 0);

      c.onClose();
      Get.delete<PeringatanController>();
    });

    test('tanpa sesi user -> state kosong, badge 0', () async {
      await helper.userDao.tutupSesi();
      final c = PeringatanController();
      Get.put<PeringatanController>(c);

      await c.muat();

      expect(c.status.value, PageStatus.kosong);
      expect(c.badge.jumlahBelumDibaca.value, 0);

      c.onClose();
      Get.delete<PeringatanController>();
    });

    test('tandaiDibaca: badge turun satu', () async {
      await _tulisTigaPeringatan();
      final c = PeringatanController();
      Get.put<PeringatanController>(c);
      await c.muat();

      expect(c.badge.jumlahBelumDibaca.value, 3);

      await c.tandaiDibaca(c.daftar.first);

      expect(c.badge.jumlahBelumDibaca.value, 2);
      final refreshed = c.daftar.firstWhere((b) => b.id == c.daftar.first.id);
      expect(refreshed.sudahDibaca, isTrue);
      expect(
        await helper.peringatanDao.hitungBelumDibaca(await _userIdSesi()),
        2,
      );

      // Tandai yang sudah dibaca = no-op.
      await c.tandaiDibaca(refreshed);
      expect(c.badge.jumlahBelumDibaca.value, 2);

      c.onClose();
      Get.delete<PeringatanController>();
    });

    test('tandaiSemuaDibaca: badge 0 dan tombol mati', () async {
      await _tulisTigaPeringatan();
      final c = PeringatanController();
      Get.put<PeringatanController>(c);
      await c.muat();
      expect(c.adaBelumDibaca(), isTrue);

      final jumlah = await c.tandaiSemuaDibaca();

      expect(jumlah, 3);
      expect(c.badge.jumlahBelumDibaca.value, 0);
      expect(c.adaBelumDibaca(), isFalse);
      expect(await c.tandaiSemuaDibaca(), 0, reason: 'nanti 0');

      c.onClose();
      Get.delete<PeringatanController>();
    });

    test('abaikan: item jadi dibaca tanpa pindah tab', () async {
      await _tulisTigaPeringatan();
      final c = PeringatanController();
      Get.put<PeringatanController>(c);
      await c.muat();

      await c.abaikan(c.daftar[1]);

      expect(c.badge.jumlahBelumDibaca.value, 2);
      expect(
        c.daftar.firstWhere((b) => b.id == c.daftar[1].id).sudahDibaca,
        isTrue,
      );

      c.onClose();
      Get.delete<PeringatanController>();
    });

    test('sisa batas diambil dari t_anggaran periode berjalan', () async {
      // Kategori 1 batas 500.000, keluar 400.000 -> sisa 100.000.
      await _siapkanPeringatan(kategoriId: 1, batas: 500000, keluar: 400000);

      final c = PeringatanController();
      Get.put<PeringatanController>(c);
      await c.muat();

      expect(c.daftar, hasLength(1));
      expect(c.daftar.first.persen, 80);
      expect(c.daftar.first.sisaAnggaran, 100000);
      expect(c.daftar.first.subteks, 'sisa Rp 100.000');

      c.onClose();
      Get.delete<PeringatanController>();
    });

    test('badge sinkron antara L08 dan L15', () async {
      await _siapkanPeringatan(kategoriId: 1, batas: 100000, keluar: 80000);

      final l15 = PeringatanController();
      Get.put<PeringatanController>(l15);
      await l15.muat();

      // L15 yang menulis, L08 yang baca - satu sumber.
      expect(Get.find<BadgeBellController>().jumlahBelumDibaca.value, 1);

      await l15.tandaiSemuaDibaca();
      expect(Get.find<BadgeBellController>().jumlahBelumDibaca.value, 0);

      l15.onClose();
      Get.delete<PeringatanController>();
    });
  });

  group('state L15', () {
    testWidgets('loading skeleton, lalu isi', (tester) async {
      await _tulisTigaPeringatan();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      final c = Get.find<PeringatanController>();
      c.status.value = PageStatus.loading;
      await tester.pump();

      expect(find.byType(SkeletonBox), findsWidgets);
      expect(find.byKey(const Key('daftar-peringatan')), findsNothing);

      c.status.value = PageStatus.siap;
      await tester.pump();

      expect(find.byType(SkeletonBox), findsNothing);
      expect(find.byKey(const Key('daftar-peringatan')), findsOneWidget);
    });

    testWidgets('kosong: "Belum ada peringatan"', (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      expect(find.text('Belum ada peringatan'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    });

    testWidgets('error: DB tak terdaftar + Coba lagi', (tester) async {
      Get.delete<DbHelper>();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      expect(find.text('Data belum bisa dimuat'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
    });

    testWidgets('offline: strip di bawah header L15', (tester) async {
      await _tulisTigaPeringatan();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      final strip = find.descendant(
        of: find.byType(PeringatanView),
        matching: find.byType(OfflineStrip),
      );
      expect(strip, findsNothing);

      Get.find<ConnectivityController>().offline.value = true;
      await tester.pump();

      expect(strip, findsOneWidget);
    });

    testWidgets('stack tanpa bottom nav', (tester) async {
      await _tulisTigaPeringatan();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      expect(find.byType(PeringatanView), findsOneWidget);
      expect(find.byType(MonevaBottomNav), findsNothing);
      expect(find.byType(BackButton), findsOneWidget);

      final kembali = await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(kembali, isTrue);
      expect(find.byType(PeringatanView), findsNothing);
    });
  });

  group('tampilan L15', () {
    testWidgets('daftar urut dari paling mendesak', (tester) async {
      await _tulisTigaPeringatan();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      final c = Get.find<PeringatanController>();
      expect(c.daftar.map((b) => b.level),
          [levelLewat, levelBahaya, levelWaspada]);

      // Baris pertama = yang paling mendesak, jadi paling atas di layar.
      final yHiburan = tester.getTopLeft(find.text('Hiburan 105% terpakai')).dy;
      final yMakanan =
          tester.getTopLeft(find.text('Makanan & Minuman 80% terpakai')).dy;
      expect(yHiburan, lessThan(yMakanan));

      // Subteks + waktu relatif + tombol Abaikan.
      expect(find.text('sudah lewat batas'), findsOneWidget);
      expect(find.text('Abaikan'), findsNWidgets(3));
      expect(find.text('2 jam lalu'), findsOneWidget,
          reason: 'paling baru = 2 jam lalu');
      expect(find.text('1 hari lalu'), findsOneWidget,
          reason: '26 jam lalu dibulatkan jadi 1 hari');
    });

    testWidgets('titik unread hanya di item belum dibaca', (tester) async {
      await _tulisTigaPeringatan();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      final c = Get.find<PeringatanController>();
      for (final b in c.daftar) {
        expect(
          find.byKey(Key('titik-unread-${b.id}')),
          findsOneWidget,
          reason: 'semua belum dibaca',
        );
      }

      await c.tandaiDibaca(c.daftar.first);
      await tester.pump();

      expect(
        find.byKey(Key('titik-unread-${c.daftar.first.id}')),
        findsNothing,
      );
    });

    testWidgets('badge lonceng di L08 dan L13 ikut jumlah unread',
        (tester) async {
      await _tulisTigaPeringatan();
      await _pumpApp(tester);
      await _tungguMuat(tester);

      // Daftar L15 dimuat di belakang layar (tanpa buka route) supaya yang
      // dicek tetap badge di dua header.
      final l15 = PeringatanController();
      Get.put<PeringatanController>(l15);
      await l15.muat();
      await tester.pump();

      // L08 (Beranda) - lonceng + badge.
      expect(find.byType(BellBadgeButton), findsOneWidget);
      expect(find.byKey(const Key('badge-lonceng')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(HomeView),
          matching: find.text('3'),
        ),
        findsOneWidget,
        reason: '3 peringatan belum dibaca',
      );

      // L13 (Profil) - badge sama, sumber satu.
      await _bukaTabProfil(tester);
      expect(
        find.descendant(
          of: find.byType(ProfilView),
          matching: find.byKey(const Key('badge-lonceng')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: find.byType(ProfilView), matching: find.text('3')),
        findsOneWidget,
      );

      // Tidak ada peringatan -> badge hilang di kedua header.
      await l15.tandaiSemuaDibaca();
      await tester.pump();

      expect(find.byKey(const Key('badge-lonceng')), findsNothing);
    });

    testWidgets('tanpa peringatan: badge tidak muncul di L08 dan L13',
        (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);

      expect(find.byType(BellBadgeButton), findsOneWidget);
      expect(find.byKey(const Key('badge-lonceng')), findsNothing);

      await _bukaTabProfil(tester);
      expect(find.byKey(const Key('badge-lonceng')), findsNothing);
    });

    testWidgets(
        'lonceng L08 -> L15, tap item -> L15 tertutup, tab Anggaran + '
        'fokusKategoriId', (tester) async {
      await _siapkanPeringatan(kategoriId: 1, batas: 100000, keluar: 80000);
      await _pumpApp(tester);
      await _tungguMuat(tester);

      expect(find.byKey(const Key('badge-lonceng')), findsOneWidget);

      await _bukaLoncengBeranda(tester);

      expect(find.byType(PeringatanView), findsOneWidget);
      expect(find.text('Makanan & Minuman 80% terpakai'), findsOneWidget);

      // Tap item -> ditandai dibaca + tab Anggaran + L15 ditutup
      // (DESIGN L15 butir 2: "Tap item -> L12 (map ke kategori itu)").
      await tester.tap(find.text('Makanan & Minuman 80% terpakai'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(
        await helper.peringatanDao.hitungBelumDibaca(await _userIdSesi()),
        0,
        reason: 'item ditandai dibaca saat dibuka',
      );
      expect(Get.find<BadgeBellController>().jumlahBelumDibaca.value, 0);
      expect(Get.find<ShellController>().tab.value, 2, reason: 'tab Anggaran');
      expect(find.byType(PeringatanView), findsNothing,
          reason: 'L15 di-pop, tidak ditumpuk di atas shell');
      expect(find.byType(AnggaranView), findsOneWidget,
          reason: 'L15 -> L12 sesuai DESIGN 2.3');
      expect(Get.find<AnggaranController>().fokusKategoriId.value, 1,
          reason: 'map ke kategori peringatan yang ditap');
      expect(find.byKey(const Key('badge-lonceng')), findsNothing);
    });

    testWidgets(
        'sorot baris L12 dari L15 hilang saat tap baris / pindah tab',
        (tester) async {
      await _siapkanPeringatan(kategoriId: 1, batas: 100000, keluar: 80000);
      await _pumpApp(tester);
      await _tungguMuat(tester);

      // Tap item -> L12 (tab Anggaran) dengan baris kategori tersorot
      // (latar/border primary lewat AppCard tonal).
      await _bukaLoncengBeranda(tester);
      await tester.tap(find.text('Makanan & Minuman 80% terpakai'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(Get.find<AnggaranController>().fokusKategoriId.value, 1);
      expect(_kartuFokus(), findsOneWidget, reason: 'baris kategori tersorot');

      // Tap baris -> sheet Ubah batas terbuka + sorot berakhir.
      await tester.tap(find.descendant(
        of: find.byType(AnggaranView),
        matching: find.text('Makanan & Minuman'),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(Get.find<AnggaranController>().fokusKategoriId.value, isNull,
          reason: 'tap baris lain mengakhiri sorot');
      expect(_kartuFokus(), findsNothing);

      final kembali = await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(kembali, isTrue, reason: 'tutup sheet');

      // Buka L15 lagi (route langsung) + tap item -> sorot terpasang lagi.
      await _bukaLangsung(tester);
      await tester.tap(find.text('Makanan & Minuman 80% terpakai'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(Get.find<AnggaranController>().fokusKategoriId.value, 1);
      expect(_kartuFokus(), findsOneWidget);

      // Pindah tab = pindah layar -> sorot berakhir.
      await tester.tap(
        find.descendant(
          of: find.byType(MonevaBottomNav),
          matching: find.byIcon(Icons.receipt_long_outlined),
        ),
      );
      await tester.pump();

      expect(Get.find<AnggaranController>().fokusKategoriId.value, isNull,
          reason: 'pindah layar mengakhiri sorot');
    });

    testWidgets('lonceng L13 -> L15, back balik ke L13', (tester) async {
      await _tulisTigaPeringatan();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabProfil(tester);

      await tester.tap(find.byType(BellBadgeButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(find.byType(PeringatanView), findsOneWidget);

      final kembali = await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(kembali, isTrue);
      expect(find.byType(PeringatanView), findsNothing);
      expect(find.text('Pengaturan'), findsOneWidget);
    });

    testWidgets('tombol "Tandai semua dibaca" di header', (tester) async {
      await _tulisTigaPeringatan();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      expect(find.byKey(const Key('tandai-semua-dibaca')), findsOneWidget);

      await tester.tap(find.byKey(const Key('tandai-semua-dibaca')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(
        await helper.peringatanDao.hitungBelumDibaca(await _userIdSesi()),
        0,
      );
      expect(find.byKey(const Key('tandai-semua-dibaca')), findsNothing,
          reason: 'tidak ada unread -> tombol hilang');
      expect(Get.find<BadgeBellController>().jumlahBelumDibaca.value, 0);
    });

    testWidgets('tombol "Abaikan" menandai item tanpa pindah tab',
        (tester) async {
      await _tulisTigaPeringatan();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      final c = Get.find<PeringatanController>();
      final target = c.daftar[1];

      await tester.tap(find.byKey(Key('abaikan-${target.id}')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(find.byType(PeringatanView), findsOneWidget,
          reason: 'tetap di L15');
      expect(Get.find<BadgeBellController>().jumlahBelumDibaca.value, 2);
      expect(
        (await helper.peringatanDao.byId(target.id))!['sudah_dibaca'],
        1,
      );
    });
  });
}
