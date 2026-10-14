// T07 - L07 Hasil Rencana Keuangan:
// kalkulasi alokasi bulanan dari jawaban kuis (rumus dikonfirmasi pemilik),
// tampil persis DESIGN.md bagian 6 L07, dua pilihan keluar -> L08 (T24-2).

import 'package:flutter/widgets.dart' show Scrollable, Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/connectivity/connectivity_controller.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/state/page_state_controller.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/widgets/app_button.dart';
import 'package:moneva/core/widgets/offline_strip.dart';
import 'package:moneva/core/widgets/skeleton.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/home/ringkas_bulan.dart';
import 'package:moneva/features/onboarding/hasil_rencana_controller.dart';
import 'package:moneva/features/onboarding/kuis_fitur.dart';
import 'package:moneva/features/onboarding/kuis_pertanyaan.dart';
import 'package:moneva/features/onboarding/rencana_alokasi.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Q1 1.500.000, nabung 300.000, kos 600.000, langganan 100.000,
/// makan 25.000/hari, transport 50.000/minggu, belanja 30.000 x6 (Kadang).
JawabanKuis jawabanContoh() => const JawabanKuis(
  nominal: {
    'Q1': 1500000,
    'Q3': 600000,
    'Q4': 50000,
    'Q6': 100000,
    'Q7': 25000,
    'Q9': 30000,
    'Q11': 300000,
  },
  pilihan: {
    'Q2': 'Udah, gua yang bayar',
    'Q5': 'Streaming',
    'Q8': 'Kadang (1-2x seminggu)',
    'Q10': 'Nabung dulu',
    'Q12': 'Ga ada',
  },
);

double bobot(JawabanKuis j) {
  final makan = (j.nominalDari('Q7') ?? 0) * 30;
  final transport = (j.nominalDari('Q4') ?? 0) * 4;
  final langganan = j.nominalDari('Q6') ?? 0;
  final belanja = (j.nominalDari('Q9') ?? 0) * frekBulan(j.pilihanDari('Q8'));
  final kos = j.nominalDari('Q3') ?? 0;
  return makan + transport + langganan + belanja + kos;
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DbHelper helper;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    helper = await DbHelper.open(path: inMemoryDatabasePath);
    Get.put<DbHelper>(helper);
  });

  tearDown(() async {
    await helper.close();
    Get.reset();
  });

  group('hitungRencana', () {
    test('ringkasan: pemasukan, tetap = Q3+Q6, sisa = Q1 - Q11', () {
      final r = hitungRencana(
        jawabanContoh(),
        kategoriSeed: DbHelper.kategoriBawaanSeed,
      );

      expect(r.pemasukan, 1500000);
      expect(r.targetNabung, 300000);
      expect(r.pengeluaranTetap, 700000, reason: 'Q3 600k + Q6 100k');
      expect(r.sisaDialokasikan, 1200000, reason: 'Q1 - Q11');
      // prediksi = 600k + 750k + 200k + 100k + 180k = 1.830.000
      expect(r.prediksiBulanan, 1830000);
      expect(r.peringatan, isNotNull, reason: 'prediksi > sisa');
      expect(r.peringatan, contains('Rp 25.000/hari'));
    });

    test('alokasi proporsional bobot, Lainnya 0 dan tak ditampilkan', () {
      final j = jawabanContoh();
      final r = hitungRencana(j, kategoriSeed: DbHelper.kategoriBawaanSeed);

      expect(r.kategori, hasLength(9));
      expect(r.tampil, hasLength(8), reason: 'Lainnya tak tampil (DESIGN L07)');
      expect(r.tampil.map((k) => k.nama), isNot(contains('Lainnya')));

      final total = r.kategori.fold<double>(0, (a, k) => a + k.alokasi);
      expect(total, closeTo(r.sisaDialokasikan, 1));

      double alokasi(String nama) =>
          r.kategori.firstWhere((k) => k.nama == nama).alokasi;

      expect(
        alokasi('Makanan & Minuman'),
        closeTo(1200000 * (25000 * 30) / bobot(j), 1),
      );
      expect(
        alokasi('Transportasi'),
        closeTo(1200000 * (50000 * 4) / bobot(j), 1),
      );
      expect(alokasi('Lainnya'), 0);
      expect(alokasi('Hiburan'), 0, reason: 'tanpa bobot = Rp 0');
      expect(
        r.kategori.firstWhere((k) => k.nama == 'Makanan & Minuman').maksHarian,
        closeTo(alokasi('Makanan & Minuman') / 30, 0.001),
      );
    });

    test('tanpa jawaban: semua 0, tanpa peringatan', () {
      final r = hitungRencana(
        JawabanKuis.kosong,
        kategoriSeed: DbHelper.kategoriBawaanSeed,
      );

      expect(r.pemasukan, 0);
      expect(r.sisaDialokasikan, 0);
      expect(r.peringatan, isNull);
      expect(r.kategori.every((k) => k.alokasi == 0), isTrue);
      expect(DbHelper.kategoriBawaanSeed, hasLength(9));
    });
  });

  group('state layar', () {
    Future<void> isiJawaban() async {
      final userId = await helper.userDao.tamu();
      await helper.userDao.simpanStatus(userId, 'mahasiswa');
      for (final e in jawabanContoh().nominal.entries) {
        await helper.jawabanKuisDao.simpan(userId, e.key, nominal: e.value);
      }
      for (final e in jawabanContoh().pilihan.entries) {
        await helper.jawabanKuisDao.simpan(userId, e.key, pilihan: e.value);
      }
    }

    Future<void> pumpHasil(WidgetTester tester) async {
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.build('teal'),
          initialRoute: AppRoutes.login,
          getPages: appPages,
          initialBinding: AppBinding(),
          defaultTransition: Transition.rightToLeft,
          transitionDuration: const Duration(milliseconds: 250),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('tampil persis DESIGN L07, Atur sendiri nanti -> L08',
        (tester) async {
      await isiJawaban();
      await pumpHasil(tester);

      Get.toNamed<dynamic>(AppRoutes.hasilRencana);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('RENCANA KEUANGAN KAMU'), findsOneWidget);
      expect(find.text('Ini perkiraanmu bulan ini'), findsOneWidget);
      expect(find.text('Pemasukan'), findsOneWidget);
      expect(find.text('Rp 1.500.000'), findsOneWidget);
      expect(find.text('Pengeluaran tetap'), findsOneWidget);
      expect(find.text('Rp 700.000'), findsOneWidget);
      expect(find.text('Sisa dialokasikan'), findsOneWidget);
      expect(find.text('Rp 1.200.000'), findsOneWidget);
      expect(find.text('Profil: Seimbang'), findsOneWidget);
      expect(find.text('Kebiasaan kamu ga muat sama budget'), findsOneWidget);
      expect(find.text('Alokasi per kategori'), findsOneWidget);
      expect(find.text('Makanan & Minuman'), findsOneWidget);
      expect(
        find.text('Lainnya'),
        findsNothing,
        reason: 'Lainnya disembunyikan',
      );

      // Baris kategori di bawah fold - scroll dulu.
      await tester.scrollUntilVisible(
        find.text('Kos & Tempat Tinggal'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Kos & Tempat Tinggal'), findsOneWidget);
      expect(find.textContaining('/ bulan'), findsWidgets);
      expect(find.textContaining('maks Rp'), findsWidgets);

      await tester.tap(find.widgetWithText(AppButton, 'Atur sendiri nanti'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      // Timer delay 600ms di PageStateController tab L08-L13.
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Ini perkiraanmu bulan ini'), findsNothing);
    });

    testWidgets('"Atur sendiri nanti" langsung ke Beranda, tanpa t_anggaran',
        (tester) async {
      await isiJawaban();
      await pumpHasil(tester);

      Get.toNamed<dynamic>(AppRoutes.hasilRencana);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.widgetWithText(AppButton, 'Atur sendiri nanti'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      // Timer delay 600ms di PageStateController tab L08-L13.
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('RENCANA KEUANGAN KAMU'), findsNothing);

      final userId = (await helper.userDao.sesiAktif())!['id']! as int;
      expect(
        await helper.anggaranDao.periode(
          userId,
          PeriodeBulan.dari(DateTime.now()).kunci,
        ),
        isEmpty,
        reason: 'pilihan ini tidak boleh menulis t_anggaran',
      );
    });

    testWidgets(
        'Pakai rekomendasi anggaran: tulis t_anggaran bulan ini + toast',
        (tester) async {
      await isiJawaban();
      await pumpHasil(tester);

      Get.toNamed<dynamic>(AppRoutes.hasilRencana);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(
        find.widgetWithText(AppButton, 'Pakai rekomendasi anggaran'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(find.text('Beranda'), findsOneWidget);
      expect(
        find.text('Anggaran dari rencana kuis sudah dipasang'),
        findsOneWidget,
        reason: 'toast konfirmasi tetap tampil setelah pindah L08',
      );

      final userId = (await helper.userDao.sesiAktif())!['id']! as int;
      expect(
        await helper.anggaranDao.periode(
          userId,
          PeriodeBulan.dari(DateTime.now()).kunci,
        ),
        hasLength(5),
        reason: '5 kategori jawaban contoh dapat alokasi > 0',
      );

      await _tutupToast(tester);
    });

    testWidgets('state loading skeleton + offline strip', (tester) async {
      await isiJawaban();
      await pumpHasil(tester);

      Get.toNamed<dynamic>(AppRoutes.hasilRencana);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final kontrol = Get.find<HasilRencanaController>();
      kontrol.status.value = PageStatus.loading;
      await tester.pump();
      expect(find.byType(SkeletonBox), findsWidgets);

      kontrol.status.value = PageStatus.siap;
      await tester.pump();
      expect(find.byType(SkeletonBox), findsNothing);

      Get.find<ConnectivityController>().offline.value = true;
      await tester.pump();
      expect(find.byType(OfflineStrip, skipOffstage: false), findsWidgets);
    });

    testWidgets('state kosong: tanpa sesi + aksi ke Login', (tester) async {
      await pumpHasil(tester);

      Get.toNamed<dynamic>(AppRoutes.hasilRencana);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Belum ada sesi pengguna'), findsOneWidget);

      await tester.tap(find.text('Ke Login'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Masuk ke MONEVA'), findsOneWidget);
    });

    testWidgets('state error: DB tak terdaftar + Coba lagi', (tester) async {
      await pumpHasil(tester);
      Get.delete<DbHelper>();

      Get.toNamed<dynamic>(AppRoutes.hasilRencana);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Data belum bisa dimuat'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
    });
  });

  group('fix Tahap 3: profil tetap tersimpan saat AI gagal', () {
    Future<int> isiJawaban() async {
      final userId = await helper.userDao.tamu();
      await helper.userDao.simpanStatus(userId, 'mahasiswa');
      for (final e in jawabanContoh().nominal.entries) {
        await helper.jawabanKuisDao.simpan(userId, e.key, nominal: e.value);
      }
      for (final e in jawabanContoh().pilihan.entries) {
        await helper.jawabanKuisDao.simpan(userId, e.key, pilihan: e.value);
      }
      return userId;
    }

    test('AI gagal: satu profil fallback tetap tersimpan', () async {
      final userId = await isiJawaban();
      final controller = HasilRencanaController()
        ..profilUji = (_) => throw StateError('K-Means sengaja gagal');

      expect(await controller.ambilData(), isTrue);

      final profil = await helper.profilKeuanganDao.byUser(userId);
      expect(profil, isNotNull, reason: 'AI gagal tidak boleh melewati simpan');
      expect(profil!['hasil_kmeans'], HasilRencanaController.toneBawaan);
      expect(
        (profil['skor_sensitivitas'] as num).toDouble(),
        HasilRencanaController.skorSensitivitasBawaan,
      );
      expect(
        await helper.db.query('t_profil_keuangan', where: 'user_id = ?', whereArgs: [userId]),
        hasLength(1),
      );
    });
  });

  // Regresi bug yang ketemu pas uji alur penuh T21.
  group('T21 regresi alur penuh', () {
    // Lebar HP 500 (sama seperti alur E2E T21) - di lebar tes default 800
    // baris ringkasan muat semua, jadi overflow-nya ga kejadian.
    Future<void> pumpHasil(WidgetTester tester) async {
      tester.view.physicalSize = const Size(500, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.build('teal'),
          initialRoute: AppRoutes.login,
          getPages: appPages,
          initialBinding: AppBinding(),
          defaultTransition: Transition.rightToLeft,
          transitionDuration: const Duration(milliseconds: 250),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    Future<void> bukaHasil(WidgetTester tester) async {
      Get.toNamed<dynamic>(AppRoutes.hasilRencana);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    /// Jawaban bernilai miliar - digit rupiahnya panjang (kondisi overflow).
    Future<void> isiJawabanBesar() async {
      final userId = await helper.userDao.tamu();
      await helper.userDao.simpanStatus(userId, 'mahasiswa');
      await helper.jawabanKuisDao.simpan(userId, 'Q1', nominal: 2000000000);
      await helper.jawabanKuisDao.simpan(userId, 'Q3', nominal: 1000000000);
      await helper.jawabanKuisDao.simpan(userId, 'Q11', nominal: 500000000);
    }

    testWidgets('angka miliar: baris ringkasan L07 tidak overflow',
        (tester) async {
      await isiJawabanBesar();
      await pumpHasil(tester);
      await bukaHasil(tester);

      // Bug alur 1: baris "Sisa dialokasikan" pakai Text + Spacer + Text -
      // label 17 karakter + "Rp 1.500.000.000" melebihi lebar kartu dan
      // bikin RenderFlex overflow. Perbaikannya: label dipotkas pakai
      // Expanded + ellipsis, nilai rupiah tetap utuh.
      expect(find.text('RENCANA KEUANGAN KAMU'), findsOneWidget);
      expect(find.text('Rp 2.000.000.000'), findsOneWidget, reason: 'pemasukan');
      expect(
        find.text('Rp 1.500.000.000'),
        findsOneWidget,
        reason: 'sisa dialokasikan - baris ini yang dulu overflow',
      );
      expect(tester.takeException(), isNull, reason: 'tidak boleh overflow');
    });

    testWidgets('tanpa hook K-Means, L07 tetap selesai dalam batas waktu',
        (tester) async {
      await isiJawabanBesar();
      await pumpHasil(tester);
      await bukaHasil(tester);

      // Bug alur 1/2: ambilData ikut nunggu AiService.load() tanpa batas -
      // model opsional yang lambat/gagal bikin L07 gantung di skeleton dan
      // onboarding kejeduk. Sekarang model dimuat di belakang tanpa
      // menahan render L07.
      final kontrol = Get.find<HasilRencanaController>();
      for (
        var i = 0;
        i < 30 && kontrol.status.value != PageStatus.siap;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 500));
      }

      expect(
        kontrol.status.value,
        PageStatus.siap,
        reason: 'model opsional tidak boleh nahan render L07',
      );
      expect(find.text('RENCANA KEUANGAN KAMU'), findsOneWidget);
    });
  });
}
