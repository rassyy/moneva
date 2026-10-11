// T12 - L13 Profil Pengguna:
// - nama/email (atau "Mode Tamu"), status, tema, bahasa, ringkasan dompet
// - shortcut Pengaturan: Tema -> L05, Bahasa -> L06, Notifikasi -> t_user
// - "Ulangi Kuis": dialog -> hapus jawaban kuis + profil keuangan -> L04
// - "Ganti status": dialog -> hapus jawaban + status -> L03
// - "Keluar": dialog -> sesi_aktif = 0 -> L02, data lokal TIDAK dihapus
// - 4 state + OfflineStrip di L13

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/connectivity/connectivity_controller.dart';
import 'package:moneva/core/locale/locale_controller.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/state/page_state_controller.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/theme/theme_controller.dart';
import 'package:moneva/core/utils/password_hash.dart';
import 'package:moneva/core/widgets/app_card.dart';
import 'package:moneva/core/widgets/main_bottom_nav.dart';
import 'package:moneva/core/widgets/offline_strip.dart';
import 'package:moneva/core/widgets/skeleton.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/onboarding/kuis_controller.dart';
import 'package:moneva/features/onboarding/kuis_view.dart';
import 'package:moneva/features/onboarding/login_view.dart';
import 'package:moneva/features/onboarding/pilih_status_view.dart';
import 'package:moneva/features/profil/profil_controller.dart';
import 'package:moneva/features/profil/profil_view.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late DbHelper helper;

/// GetX butuh GetMaterialApp buat navigasi; di unit test (tanpa UI) testMode
/// bikin offAllNamed tidak melempar error. Efeknya hanya=no-op navigasi.
void _modeTest() {
  Get.testMode = true;
  addTearDown(() => Get.testMode = false);
}

Future<int> _userIdSesi() async =>
    (await helper.userDao.sesiAktif())!['id']! as int;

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

Future<void> _bukaTabProfil(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(MonevaBottomNav),
      matching: find.byIcon(Icons.person_outline),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

/// Isi jawaban kuis + profil keuangan (kondisikan sudah pernah onboarding).
Future<void> _isiJawabanKuis({String status = 'mahasiswa'}) async {
  final userId = await _userIdSesi();
  await helper.userDao.simpanStatus(userId, status);
  await helper.jawabanKuisDao.simpan(
    userId,
    'Q1',
    nominal: 1500000,
    pilihan: null,
  );
  await helper.jawabanKuisDao.simpan(
    userId,
    'Q2',
    nominal: null,
    pilihan: 'Ga ngekos',
  );
  await helper.profilKeuanganDao.simpan(
    userId: userId,
    hasilKmeans: 'seimbang',
    skorSensitivitas: 0.75,
    batasAmanPerBulan: 500000,
    targetNabung: 300000,
  );
}

Future<void> _isiTransaksi() async {
  await helper.transaksiDao.insert({
    'user_id': await _userIdSesi(),
    'kategori_id': 1,
    'dompet_id': null,
    'jenis': 'keluar',
    'nominal': 45000,
    'deskripsi': 'nasi padang',
    'tanggal': '2026-10-03T12:00:00',
    'sumber_prediksi': 'manual',
    'confidence': null,
  });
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
    // Controller global yang dipakai ProfilController (AppBinding di widget
    // test sudah mendaftarkannya).
    Get.put(ThemeController(), permanent: true);
    Get.put(LocaleController(), permanent: true);
    await helper.userDao.tamu();
  });

  tearDown(() async {
    await helper.close();
    Get.reset();
  });

  group('data profil', () {
    test('mode tamu: nama "Mode Tamu", email null, inisial T', () async {
      final c = ProfilController();
      Get.put<ProfilController>(c);

      await c.muat();

      expect(c.status.value, PageStatus.siap);
      expect(c.modeTamu.value, isTrue);
      expect(c.nama.value, 'Mode Tamu');
      expect(c.email.value, isNull);
      expect(c.inisial.value, 'M', reason: 'huruf pertama Mode Tamu');
      expect(c.userId, isNotNull);

      c.onClose();
      Get.delete<ProfilController>();
    });

    test('akun email: nama, email, status, tema, bahasa, dompet', () async {
      final userId = await helper.userDao.daftar(
        email: 'rasya@kampus.id',
        passwordHash: PasswordHash.hash('rahasia123'),
        nama: 'Rasya Akmal',
      );
      await helper.userDao.simpanTema(userId, 'navy');
      await helper.userDao.simpanBahasa(userId, 'en');
      await helper.userDao.simpanNotifikasi(userId, false);
      await helper.userDao.simpanStatus(userId, 'mahasiswa');
      await helper.dompetDao.insert({
        'user_id': userId,
        'nama': 'Dompet Utama',
        'saldo_awal': 1500000,
        'is_default': 1,
      });
      await helper.dompetDao.insert({
        'user_id': userId,
        'nama': 'GoPay',
        'saldo_awal': 250000,
        'is_default': 0,
      });

      final c = ProfilController();
      Get.put<ProfilController>(c);

      await c.muat();

      expect(c.modeTamu.value, isFalse);
      expect(c.nama.value, 'Rasya Akmal');
      expect(c.email.value, 'rasya@kampus.id');
      expect(c.inisial.value, 'R');
      expect(c.statusUser.value, 'mahasiswa');
      expect(c.labelStatus, 'Mahasiswa');
      expect(c.notifikasi.value, isFalse);
      expect(c.jumlahDompet.value, 2);
      expect(c.totalDompet.value, 1750000);

      // Preferensi t_user ikut ter-apply.
      expect(Get.find<ThemeController>().tema.value, 'navy');
      expect(Get.find<LocaleController>().bahasa.value, 'en');

      c.onClose();
      Get.delete<ProfilController>();
    });

    test(
        'kunjungan pertama L13 tanpa buka L09/L14: jumlahDompet 1 '
        '(Dompet Utama ditanam)', () async {
      // Kondisi alur uji B1: kuis -> Beranda -> L13 langsung. pastikanDefault
      // cuma dipanggil dari L09/L14, jadi tanpa seed di ambilData() t_dompet
      // masih kosong waktu kartu dompet L13 dibaca.
      expect(await helper.dompetDao.byUser(await _userIdSesi()), isEmpty);

      final c = ProfilController();
      Get.put<ProfilController>(c);

      await c.muat();

      expect(c.status.value, PageStatus.siap);
      expect(c.jumlahDompet.value, 1,
          reason: 'Dompet Utama ikut terhitung tanpa buka L09/L14');
      final dompet = await helper.dompetDao.byUser(await _userIdSesi());
      expect(dompet.single['nama'], 'Dompet Utama');
      expect((dompet.single['is_default'] as num?)?.toInt(), 1);

      c.onClose();
      Get.delete<ProfilController>();
    });

    test('tanpa sesi user -> state kosong', () async {
      await helper.userDao.tutupSesi();
      final c = ProfilController();
      Get.put<ProfilController>(c);

      await c.muat();

      expect(c.status.value, PageStatus.kosong);
      expect(c.userId, isNull);

      c.onClose();
      Get.delete<ProfilController>();
    });

    test('setNotifikasi menulis t_user.izin_notifikasi', () async {
      final userId = await _userIdSesi();
      final c = ProfilController();
      Get.put<ProfilController>(c);
      await c.muat();

      expect((await helper.userDao.byId(userId))!['izin_notifikasi'], 1);

      await c.setNotifikasi(false);
      expect(c.notifikasi.value, isFalse);
      expect((await helper.userDao.byId(userId))!['izin_notifikasi'], 0);

      await c.setNotifikasi(true);
      expect((await helper.userDao.byId(userId))!['izin_notifikasi'], 1);

      c.onClose();
      Get.delete<ProfilController>();
    });
  });

  group('ulang kuis', () {
    test('hapus jawaban kuis + profil keuangan, arahkan ke L04', () async {
      await _isiJawabanKuis();
      final userId = await _userIdSesi();
      expect(await helper.jawabanKuisDao.byUser(userId), hasLength(2));
      expect(await helper.profilKeuanganDao.byUser(userId), isNotNull);

      final c = ProfilController();
      Get.put<ProfilController>(c);
      await c.muat();

      _modeTest();
      await c.ulangKuis();
      await c.ulangKuis();

      expect(await helper.jawabanKuisDao.byUser(userId), isEmpty);
      expect(await helper.profilKeuanganDao.byUser(userId), isNull);
      expect(
        (await helper.userDao.byId(userId))!['status'],
        'mahasiswa',
        reason: 'status tetap, cuma jawaban kuis yang diulang',
      );

      c.onClose();
      Get.delete<ProfilController>();
    });

    test('ganti status: kosongkan status + jawaban, ke L03', () async {
      await _isiJawabanKuis();
      final userId = await _userIdSesi();

      final c = ProfilController();
      Get.put<ProfilController>(c);
      await c.muat();

      _modeTest();
      await c.gantiStatusDanUlangKuis();
      await c.gantiStatusDanUlangKuis();

      expect(await helper.jawabanKuisDao.byUser(userId), isEmpty);
      expect(await helper.profilKeuanganDao.byUser(userId), isNull);
      expect((await helper.userDao.byId(userId))!['status'], '');

      c.onClose();
      Get.delete<ProfilController>();
    });
  });

  group('keluar', () {
    test('sesi_aktif = 0, data lokal tetap ada', () async {
      await _isiJawabanKuis();
      await _isiTransaksi();
      final userId = await _userIdSesi();

      final c = ProfilController();
      Get.put<ProfilController>(c);
      await c.muat();

      _modeTest();
      await c.keluar();
      await c.keluar();

      expect(await helper.userDao.sesiAktifId(), isNull);
      expect((await helper.userDao.byId(userId))!['sesi_aktif'], 0);
      expect(
        await helper.transaksiDao.byUser(userId),
        hasLength(1),
        reason: 'data lokal tidak dihapus saat keluar',
      );
      expect(await helper.jawabanKuisDao.byUser(userId), hasLength(2));
      expect(c.userId, isNull);

      c.onClose();
      Get.delete<ProfilController>();
    });

    test('mode tamu: keluar tetap cuma nutup sesi, row user tetap ada',
        () async {
      await _isiTransaksi();
      final userId = await _userIdSesi();

      final c = ProfilController();
      Get.put<ProfilController>(c);
      await c.muat();
      expect(c.modeTamu.value, isTrue);

      _modeTest();
      await c.keluar();
      await c.keluar();

      expect(await helper.userDao.byId(userId), isNotNull);
      expect(await helper.userDao.sesiAktifId(), isNull);
      expect(await helper.transaksiDao.byUser(userId), hasLength(1));

      c.onClose();
      Get.delete<ProfilController>();
    });
  });

  group('state L13', () {
    testWidgets('loading skeleton, lalu isi profil', (tester) async {
      await _isiJawabanKuis();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabProfil(tester);

      final c = Get.find<ProfilController>();
      c.status.value = PageStatus.loading;
      await tester.pump();
      expect(find.byType(SkeletonBox), findsWidgets);
      expect(find.byKey(const Key('daftar-profil')), findsNothing);

      c.status.value = PageStatus.siap;
      await tester.pump();
      expect(find.byType(SkeletonBox), findsNothing);
      expect(find.byKey(const Key('daftar-profil')), findsOneWidget);
    });

    testWidgets('kosong: sesi habis -> tombol Ke Login', (tester) async {
      await helper.userDao.tutupSesi();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabProfil(tester);

      expect(find.text('Belum masuk akun'), findsOneWidget);
      expect(find.text('Ke Login'), findsOneWidget);

      await tester.tap(find.text('Ke Login'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(LoginView), findsOneWidget);
    });

    testWidgets('error: DB tak terdaftar + Coba lagi', (tester) async {
      Get.delete<DbHelper>();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabProfil(tester);

      expect(find.text('Data belum bisa dimuat'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(find.byType(MonevaBottomNav), findsOneWidget);
    });

    testWidgets('offline: strip di bawah header L13', (tester) async {
      await _isiJawabanKuis();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabProfil(tester);

      final strip = find.descendant(
        of: find.byType(ProfilView),
        matching: find.byType(OfflineStrip),
      );
      expect(strip, findsNothing);

      Get.find<ConnectivityController>().offline.value = true;
      await tester.pump();

      expect(strip, findsOneWidget, reason: 'DESIGN 7: offline wajib di L13');
      expect(
        find.descendant(
          of: find.byType(ProfilView),
          matching: find.text('Lagi offline, data nyusul.'),
        ),
        findsOneWidget,
      );
    });
  });

  group('tampilan L13', () {
    testWidgets('tamu: header Mode Tamu + ringkasan dompet + footer',
        (tester) async {
      await helper.dompetDao.insert({
        'user_id': await _userIdSesi(),
        'nama': 'Dompet Utama',
        'saldo_awal': 500000,
        'is_default': 1,
      });
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabProfil(tester);

      expect(find.text('Mode Tamu'), findsOneWidget);
      expect(find.text('M'), findsOneWidget);
      expect(find.text('Data tersimpan lokal di HP'), findsOneWidget);

      expect(find.text('Dompet'), findsOneWidget);
      expect(find.text('1 dompet aktif'), findsOneWidget);
      expect(find.text('Rp 500.000'), findsOneWidget);

      expect(find.text('Pengaturan'), findsOneWidget);
      expect(find.text('Tema Warna'), findsOneWidget);
      expect(find.text('Bahasa Tampilan'), findsOneWidget);
      expect(find.text('Notifikasi'), findsOneWidget);

      expect(find.text('Lainnya'), findsOneWidget);
      expect(find.text('Kelola Dompet'), findsOneWidget);
      expect(find.text('Kelola Kategori'), findsOneWidget);
      expect(find.text('Cara Kerja AI'), findsOneWidget);
      expect(find.text('Ulangi Kuis'), findsOneWidget);
      expect(find.text('Keluar'), findsOneWidget);

      expect(
        find.text('MONEVA v1.0 · Dibuat pakai Flutter'),
        findsOneWidget,
      );
      expect(find.text('Belum diisi'), findsOneWidget, reason: 'chip status');
    });

    testWidgets('tema & bahasa: nilai dari controller, tap -> L05/L06',
        (tester) async {
      final userId = await _userIdSesi();
      await helper.userDao.simpanTema(userId, 'pink');
      await helper.userDao.simpanBahasa(userId, 'en');

      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabProfil(tester);

      expect(Get.find<ThemeController>().tema.value, 'pink');
      expect(find.text('Soft Pink'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);

      await tester.tap(find.text('Tema Warna'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Pilih tampilan favoritmu'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Pilih tampilan favoritmu'), findsNothing);
      expect(find.text('Tema Warna'), findsOneWidget);

      await tester.tap(find.text('Bahasa Tampilan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Bahasa tampilan'), findsOneWidget);

      final kembali = await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(kembali, isTrue);
      expect(find.text('Bahasa Tampilan'), findsOneWidget);
    });

    testWidgets('notifikasi toggle tersimpan di t_user', (tester) async {
      final userId = await _userIdSesi();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabProfil(tester);

      expect((await helper.userDao.byId(userId))!['izin_notifikasi'], 1);

      await tester.tap(find.byType(Switch));
      await tester.pump();
      await _tungguMuat(tester);

      expect(Get.find<ProfilController>().notifikasi.value, isFalse);
      expect((await helper.userDao.byId(userId))!['izin_notifikasi'], 0);
    });

    testWidgets('dialog Ulangi Kuis: batal tidak mengubah apa pun',
        (tester) async {
      await _isiJawabanKuis();
      final userId = await _userIdSesi();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabProfil(tester);

      await tester.tap(find.text('Ulangi Kuis'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Ulangi kuis keuangan?'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Ulangi kuis keuangan?'), findsNothing);
      expect(await helper.jawabanKuisDao.byUser(userId), hasLength(2));
      expect(await helper.profilKeuanganDao.byUser(userId), isNotNull);
    });

    testWidgets('dialog Ulangi Kuis: konfirmasi -> L04 dari Q1', (tester) async {
      await _isiJawabanKuis();
      final userId = await _userIdSesi();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabProfil(tester);

      await tester.tap(find.text('Ulangi Kuis'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('Ulangi'));
      await tester.pump();
      await _tungguMuat(tester);
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(KuisView), findsOneWidget);
      expect(await helper.jawabanKuisDao.byUser(userId), isEmpty);
      expect(await helper.profilKeuanganDao.byUser(userId), isNull);

      // Kuis mulai dari Q1 (nominal pemasukan bulanan), jawaban lama dibuang.
      expect(Get.find<KuisController>().kodeAktif, 'Q1');
    });

    testWidgets('dialog Ganti status: konfirmasi -> L03', (tester) async {
      await _isiJawabanKuis();
      final userId = await _userIdSesi();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabProfil(tester);

      expect(find.text('Mahasiswa'), findsOneWidget);

      await tester.tap(find.text('Ganti status'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Ganti status?'), findsOneWidget);
      await tester.tap(find.text('Ganti Status'));
      await tester.pump();
      await _tungguMuat(tester);
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(PilihStatusView), findsOneWidget);
      expect((await helper.userDao.byId(userId))!['status'], '');
    });

    testWidgets('dialog Keluar: konfirmasi -> L02, data lokal utuh',
        (tester) async {
      await _isiJawabanKuis();
      await _isiTransaksi();
      final userId = await _userIdSesi();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabProfil(tester);

      await tester.tap(find.text('Keluar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Keluar dari mode tamu?'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Keluar'));
      await tester.pump();
      await _tungguMuat(tester);
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(LoginView), findsOneWidget);
      expect(find.text('Masuk ke MONEVA'), findsOneWidget);
      expect(await helper.userDao.sesiAktifId(), isNull);
      expect(await helper.userDao.byId(userId), isNotNull);
      expect(await helper.transaksiDao.byUser(userId), hasLength(1));
      expect(await helper.jawabanKuisDao.byUser(userId), hasLength(2));
    });

    testWidgets('keluar -> login lagi -> data transaksi masih ada',
        (tester) async {
      await _isiTransaksi();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabProfil(tester);

      await tester.tap(find.text('Keluar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.widgetWithText(TextButton, 'Keluar'));
      await tester.pump();
      await _tungguMuat(tester);

      expect(find.byType(LoginView), findsOneWidget);
      expect(await helper.userDao.sesiAktifId(), isNull);

      // Masuk lagi sebagai tamu baru -> sesi baru, data user lama tetap utuh.
      await helper.userDao.tamu();
      await tester.tap(find.textContaining('tamu'));
      await tester.pump();
      await _tungguMuat(tester);

      final idBaru = await helper.userDao.sesiAktifId();
      final userLama = (await helper.userDao.all())
          .firstWhere((u) => u['id'] != idBaru);
      expect(
        await helper.transaksiDao.byUser(userLama['id']! as int),
        hasLength(1),
        reason: 'data user lama tidak dihapus',
      );
    });

    testWidgets('kartu dompet dan baris lain pakai AppCard/ListView',
        (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabProfil(tester);

      expect(find.byKey(const Key('daftar-profil')), findsOneWidget);
      expect(find.byType(AppCard), findsWidgets);
      expect(find.text('1'), findsNothing);
    });
  });
}
