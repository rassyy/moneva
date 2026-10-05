// T05 - L04 Kuis 12 soal:
// alur simpan bertahap ke t_jawaban_kuis, conditional Q3/Q6/Q9 (Q4 & Q12
// selalu tampil - koreksi PRD b7804c2), 4 state layar, dan 10 fitur numerik
// urut persis field 'features' di assets/model/moneva_kmeans.json.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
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
import 'package:moneva/features/onboarding/kuis_controller.dart';
import 'package:moneva/features/onboarding/kuis_fitur.dart';
import 'package:moneva/features/onboarding/kuis_pertanyaan.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<void> tungguSiap(KuisController c) async {
  for (var i = 0; i < 100 && c.status.value == PageStatus.loading; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

JawabanKuis jawabanDariContoh() => const JawabanKuis(
  nominal: {
    'Q1': 1500000,
    'Q3': 800000,
    'Q4': 50000,
    'Q6': 100000,
    'Q7': 25000,
    'Q11': 300000,
  },
  pilihan: {
    'Q2': 'Udah, gua yang bayar',
    'Q5': 'Streaming',
    'Q8': 'Kadang (1-2x seminggu)',
    'Q10': 'Nabung dulu',
    'Q12': 'Liburan',
  },
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DbHelper helper;

  setUpAll(() {
    sqfliteFfiInit();
    // NoIsolate wajib: factory ber-isolate bikin pump macet di fake async.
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

  group('alur kuis', () {
    test('simpan bertahap per soal + conditional Q3/Q6/Q9', () async {
      final userId = await helper.userDao.tamu();
      await helper.userDao.simpanStatus(userId, 'mahasiswa');

      final c = Get.put(KuisController());
      await tungguSiap(c);

      expect(c.status.value, PageStatus.siap);
      expect(c.kode.value, 'Q1');
      expect(c.bolehLewati, isFalse, reason: 'lewati cuma Q5/Q12');

      // Q1 nominal wajib > 0
      c.nominalCtrl.text = '0';
      expect(c.errorNominal, 'Minimal Rp 1');
      expect(c.bisaLanjut, isFalse);

      c.nominalCtrl.text = '1500000';
      expect(c.bisaLanjut, isTrue);
      await c.lanjut();
      expect(c.kode.value, 'Q2');

      final q1 = await helper.jawabanKuisDao.byUser(userId);
      expect(q1, hasLength(1));
      expect(q1.single['kode_pertanyaan'], 'Q1');
      expect(q1.single['jawaban_nominal'], 1500000);

      // Q2 "Ga ngekos" -> Q3 tak tampil
      c.pilihPilihan('Ga ngekos');
      await c.lanjut();
      expect(c.kode.value, 'Q4');
      expect(c.tampil.map((p) => p.kode), isNot(contains('Q3')));

      // Q4 selalu tampil, simpan lalu lanjut
      c.nominalCtrl.text = '50000';
      await c.lanjut();
      expect(c.kode.value, 'Q5');
      expect(c.bolehLewati, isTrue);

      // Q5 "Ga ada" -> Q6 tak tampil
      c.toggleMulti('Ga ada');
      expect(c.multi, ['Ga ada']);
      await c.lanjut();
      expect(c.kode.value, 'Q7');
      expect(c.tampil.map((p) => p.kode), isNot(contains('Q6')));

      c.nominalCtrl.text = '25000';
      await c.lanjut();
      expect(c.kode.value, 'Q8');

      // Q8 "Jarang" -> Q9 tak tampil, Q12 tetap tampil
      c.pilihPilihan(opsiQ8.first);
      await c.lanjut();
      expect(c.kode.value, 'Q10');
      expect(c.tampil.map((p) => p.kode), isNot(contains('Q9')));
      expect(c.tampil.map((p) => p.kode), contains('Q12'));

      // Mundur satu soal, jawaban lama tetap termuat
      c.mundur();
      expect(c.kode.value, 'Q8');
      expect(c.pilihan.value, opsiQ8.first);

      // Semua jawaban tersimpan per kode
      final semua = await helper.jawabanKuisDao.byUser(userId);
      final kodeTersimpan = {for (final r in semua) r['kode_pertanyaan']};
      expect(kodeTersimpan, {'Q1', 'Q2', 'Q4', 'Q5', 'Q7', 'Q8'});
    });

    test('T19: nominal kuis punya batas atas 2 miliar', () async {
      final userId = await helper.userDao.tamu();
      await helper.userDao.simpanStatus(userId, 'mahasiswa');

      final c = Get.put(KuisController());
      await tungguSiap(c);
      expect(c.kode.value, 'Q1');

      c.nominalCtrl.text = '2000000000';
      expect(c.errorNominal, isNull, reason: 'tepat 2 miliar sah');

      c.nominalCtrl.text = '2000000001';
      expect(c.errorNominal, 'Nominal maksimal Rp 2 miliar');
      expect(c.bisaLanjut, isFalse, reason: 'nilai kelewat besar tidak boleh lanjut');

      // Tidak sampai DB - ditolak di form.
      final tersimpan = await helper.jawabanKuisDao.byUser(userId);
      expect(tersimpan, isEmpty);
    });

    test('T19: Q11 boleh 0 tapi tetap punya batas atas', () async {
      await helper.userDao.tamu();
      final c = Get.put(KuisController());
      await tungguSiap(c);

      c.kode.value = 'Q11';
      c.nominalCtrl.text = '0';
      expect(c.errorNominal, isNull, reason: 'target nabung boleh nol');
      expect(c.bisaLanjut, isTrue);

      c.nominalCtrl.text = '2000000001';
      expect(c.errorNominal, 'Nominal maksimal Rp 2 miliar');
      expect(c.bisaLanjut, isFalse);
    });

    test('Q5: "Ga ada" melepas pilihan lain, sebaliknya juga', () async {
      await helper.userDao.tamu();
      final c = Get.put(KuisController());
      await tungguSiap(c);

      c.toggleMulti('Streaming');
      c.toggleMulti('Cloud storage');
      expect(c.multi, ['Streaming', 'Cloud storage']);

      c.toggleMulti('Ga ada');
      expect(c.multi, ['Ga ada']);

      c.toggleMulti('Streaming');
      expect(c.multi, ['Streaming']);
    });

    test('Lewati Q12 menyimpan jawaban kosong lalu lanjut', () async {
      final userId = await helper.userDao.tamu();
      final c = Get.put(KuisController());
      await tungguSiap(c);

      c.kode.value = 'Q12';
      expect(c.bolehLewati, isTrue);
      await c.lewati();

      final q12 = (await helper.jawabanKuisDao.byUser(
        userId,
      )).where((r) => r['kode_pertanyaan'] == 'Q12');
      expect(q12, hasLength(1));
      expect(q12.single['jawaban_pilihan'], '');
      expect(c.tampil.map((p) => p.kode), contains('Q12'));
    });
  });

  group('fitur kmeans', () {
    test('10 nilai urut persis field features di moneva_kmeans.json', () async {
      final json =
          jsonDecode(
                await rootBundle.loadString('assets/model/moneva_kmeans.json'),
              )
              as Map<String, dynamic>;

      expect(json['features'], urutanFitur);
      expect(urutanFitur, hasLength(10));
    });

    test('pemetaan jawaban -> 10 nilai numerik', () {
      final f = fiturKmeans(jawabanDariContoh());

      expect(f, hasLength(10));
      expect(f[0], 1500000, reason: 'pemasukan (Q1)');
      expect(f[1], 800000, reason: 'kos (Q3)');
      expect(f[2], 200000, reason: 'transport Q4 x4 (minggu -> bulan)');
      expect(f[3], 100000, reason: 'langganan (Q6)');
      expect(f[4], 25000, reason: 'makan_per_hari (Q7)');
      expect(f[5], 6, reason: 'frek_belanja (Q8: Kadang = 6x/bulan)');
      expect(f[6], 5, reason: 'prioritas_belanja (Q10: Nabung dulu)');
      expect(f[7], closeTo(20, 1e-9), reason: 'target_nabung_persen (Q11/Q1)');
      expect(f[8], 2000000, reason: 'pengeluaran_besar (Q12: Liburan)');
      expect(f[9], 0, reason: 'frek_makan_luar - tak ada soalnya');
    });

    test('soal conditional yang tak tampil bernilai 0', () {
      const jawaban = JawabanKuis(nominal: {'Q1': 1000000, 'Q7': 20000});
      final f = fiturKmeans(jawaban);

      expect(f[1], 0, reason: 'kos');
      expect(f[2], 0, reason: 'transport');
      expect(f[3], 0, reason: 'langganan');
      expect(f[7], 0, reason: 'target_nabung_persen kalau Q11 kosong');
    });
  });

  group('state layar', () {
    Future<void> pumpKuis(WidgetTester tester) async {
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.build('teal'),
          initialRoute: AppRoutes.kuis,
          getPages: appPages,
          initialBinding: AppBinding(),
          defaultTransition: Transition.rightToLeft,
          transitionDuration: const Duration(milliseconds: 250),
        ),
      );
    }

    testWidgets('loading skeleton lalu Q1 dengan progres 1 dari 12', (
      tester,
    ) async {
      final userId = await helper.userDao.tamu();
      await helper.userDao.simpanStatus(userId, 'mahasiswa');

      await pumpKuis(tester);
      expect(find.byType(SkeletonBox), findsWidgets);

      await tester.pump();
      await tester.pump();

      expect(find.text('Pemasukan bulanan kamu berapa?'), findsOneWidget);
      expect(find.text('1 dari 12'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Lewati (opsional)'), findsNothing);

      final lanjut = find.widgetWithText(AppButton, 'Lanjut');
      expect(tester.widget<AppButton>(lanjut).onPressed, isNull);

      await tester.enterText(find.byType(TextField), '1500000');
      await tester.pump();
      expect(tester.widget<AppButton>(lanjut).onPressed, isNotNull);

      await tester.tap(lanjut);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.text('Udah include biaya kos/tempat tinggal belum?'),
        findsOneWidget,
      );
      expect(find.text('2 dari 12'), findsOneWidget);
      expect(find.text('Udah, gua yang bayar'), findsOneWidget);
    });

    testWidgets('state kosong: tak ada sesi, aksi ke Login', (tester) async {
      await pumpKuis(tester);
      await tester.pump();
      await tester.pump();

      expect(find.text('Belum ada sesi pengguna'), findsOneWidget);

      await tester.tap(find.text('Ke Login'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Masuk ke MONEVA'), findsOneWidget);
    });

    testWidgets('state error: DB tak terdaftar, tombol Coba lagi', (
      tester,
    ) async {
      Get.delete<DbHelper>();

      await pumpKuis(tester);
      await tester.pump();
      await tester.pump();

      expect(find.text('Data belum bisa dimuat'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
    });

    testWidgets('state offline: strip tampil di bawah top bar', (tester) async {
      final userId = await helper.userDao.tamu();
      await helper.userDao.simpanStatus(userId, 'mahasiswa');

      await pumpKuis(tester);
      await tester.pump();
      await tester.pump();

      expect(find.byType(OfflineStrip, skipOffstage: false), findsNothing);

      Get.find<ConnectivityController>().offline.value = true;
      await tester.pump();

      expect(find.byType(OfflineStrip, skipOffstage: false), findsOneWidget);
    });

    test('teks soal & opsi ikut status user (DESIGN L3 konsekuensi)', () {
      expect(
        pertanyaanDari('Q3').teksUntuk('mahasiswa'),
        'Biaya tempat tinggal per bulan berapa?',
      );
      expect(
        pertanyaanDari('Q3').teksUntuk('umum'),
        'Tempat tinggal per bulan berapa?',
      );
      expect(
        pertanyaanDari('Q4').teksUntuk('umum'),
        'Transportasi kerja per minggu habis berapa?',
      );
      expect(
        pertanyaanDari('Q12').opsiUntuk('umum'),
        contains('Bayar cicilan SPP/UKT'),
      );
      expect(
        pertanyaanDari('Q12').opsiUntuk('mahasiswa'),
        contains('Bayar cicilan'),
      );
    });
  });
}
