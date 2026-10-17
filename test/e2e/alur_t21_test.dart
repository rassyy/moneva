// T21 - Uji alur penuh (5 alur) dari app fresh + bugfix + test regresi.
//
// Tiap tes mulai dari state bersama: DB baru (in-memory), Get.reset(), dan
// pump dari L01 Splash - sama dengan uninstall/buka app lagi. Tidak ada
// emulator yang dipakai; seluruh alur dijalankan lewat UI asli (tap + ketik)
// sehingga bug navigasi/state ketemu persis seperti di HP.
//
// Alur:
//   1. Tamu   : L01 -> L02 tamu -> L03 -> kuis 13Q -> L07 -> L08 ->
//               catat transaksi (AI kepilih) -> L10 -> L12 -> L13
//   2. Daftar : email+sand -> onboarding -> 5 transaksi -> 3 anggaran ->
//               L15 peringatan -> notifikasi
//   3. Edit   : ubah transaksi -> anggaran recompute -> hapus (Urungkan)
//   4. Kustom : kategori "Jajan" + kata kunci -> "kopi" vs "kopi susu"
//   5. Keluar : keluar -> login lagi -> data utuh
//
// Test terakhir membaca hasil ke-5 alur di atas lalu menulis ringkasan ke
// docs/screenshots/T21-e2e-ringkasan.png (dibuat dari laporan test ini).

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader, MissingPluginException;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/ai/ai_service.dart';
import 'package:moneva/ai/keyword_rule.dart';
import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/date/sekarang.dart';
import 'package:moneva/core/notifikasi/notifikasi_service.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/utils/password_hash.dart';
import 'package:moneva/core/widgets/app_button.dart';
import 'package:moneva/core/widgets/bell_badge_button.dart';
import 'package:moneva/core/widgets/main_bottom_nav.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/anggaran/anggaran_view.dart';
import 'package:moneva/features/kategori/kategori_view.dart';
import 'package:moneva/features/onboarding/hasil_rencana_view.dart';
import 'package:moneva/features/onboarding/kuis_pertanyaan.dart';
import 'package:moneva/features/onboarding/login_view.dart';
import 'package:moneva/features/onboarding/pilih_status_view.dart';
import 'package:moneva/features/profil/profil_view.dart';
import 'package:moneva/features/riwayat/riwayat_view.dart';
import 'package:moneva/features/shell/shell_view.dart';
import 'package:moneva/features/transaksi/detail_transaksi_view.dart';
import 'package:moneva/features/transaksi/tambah_transaksi_controller.dart';
import 'package:moneva/features/transaksi/tambah_transaksi_view.dart';
import 'package:moneva/features/peringatan/peringatan_view.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late DbHelper helper;
late NotifikasiService notifikasi;

/// Hasil tiap alur - dipakai laporan ringkas di test terakhir.
final List<Map<String, String>> laporan = [];

void _lulus(String id, String nama, {String ket = ''}) {
  laporan.removeWhere((b) => b['id'] == id);
  laporan.add({'id': id, 'nama': nama, 'status': 'LULUS', 'catatan': ket});
}

/// Plugin connectivity_plus / notifikasi ga ada di test host - biar error
/// platform ga ngegagalin tes alur.
void _abaikanMissingPlugin() {
  final handlerAsli = FlutterError.onError;
  FlutterError.onError = (detail) {
    if (detail.exception is MissingPluginException) return;
    handlerAsli?.call(detail);
  };
  addTearDown(() => FlutterError.onError = handlerAsli);
}

/// App fresh: pump dari L01 Splash.
Future<void> _pumpApp(
  WidgetTester tester, {
  String rute = AppRoutes.splash,
}) async {
  tester.view.physicalSize = const Size(500, 1100);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    GetMaterialApp(
      theme: AppTheme.build('teal'),
      initialRoute: rute,
      getPages: appPages,
      initialBinding: AppBinding(),
      defaultTransition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 250),
    ),
  );
}

/// Tap + beresin transisi rute (250ms) + muat data.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pump();
}

Future<void> _muat(WidgetTester tester, {int ms = 700}) async {
  await tester.pump(Duration(milliseconds: ms));
  await tester.pump();
}

/// Tutup toast GetX (durasi 5 detik) biar overlay ga nutupin tes berikut.
Future<void> _tutupToast(WidgetTester tester) async {
  var putaran = 0;
  while (Get.isSnackbarOpen && putaran < 30) {
    putaran++;
    await tester.pump(const Duration(milliseconds: 500));
  }
  await tester.pump();
  expect(Get.isSnackbarOpen, isFalse);
}

Future<int> _userId() async =>
    (await helper.userDao.sesiAktif())!['id']! as int;

Future<void> _keTab(WidgetTester tester, String label) async {
  await _tap(
    tester,
    find.descendant(
      of: find.byType(MonevaBottomNav),
      matching: find.text(label),
    ),
  );
}

/// Isi satu kolom teks di L04 (nominal Q1..Q11 / nama Q0).
Future<void> _isiField(WidgetTester tester, String nilai) async {
  await tester.enterText(find.byType(TextField), nilai);
  await tester.pump();
}

/// Jawab kuis Q0..Q12 lengkap (tanpa conditional skip) -> berhenti di L05.
Future<void> _jawabKuisPenuh(WidgetTester tester) async {
  Future<void> lanjut() => _tap(tester, find.widgetWithText(AppButton, 'Lanjut'));

  await _isiField(tester, 'Budi');
  await lanjut(); // Q0 nama -> t_user.nama
  await _isiField(tester, '1500000');
  await lanjut(); // Q1
  await _tap(tester, find.text('Udah, gua yang bayar'));
  await lanjut(); // Q2 -> Q3 tampil
  await _isiField(tester, '800000');
  await lanjut(); // Q3
  await _isiField(tester, '50000');
  await lanjut(); // Q4
  await _tap(tester, find.text('Streaming'));
  await lanjut(); // Q5 -> Q6 tampil
  await _isiField(tester, '100000');
  await lanjut(); // Q6
  await _isiField(tester, '25000');
  await lanjut(); // Q7
  await _tap(tester, find.text('Kadang (1-2x seminggu)'));
  await lanjut(); // Q8 -> Q9 tampil
  await _isiField(tester, '300000');
  await lanjut(); // Q9
  await _tap(tester, find.text('Nabung dulu'));
  await lanjut(); // Q10
  await _isiField(tester, '300000');
  await lanjut(); // Q11
  await _tap(tester, find.text('Liburan'));
  await lanjut(); // Q12 -> L05
}

/// Jawab kuis versi hemat: Q0 jawab, conditional Q3/Q6/Q9 dilewati (10 soal).
Future<void> _jawabKuisRingkas(WidgetTester tester) async {
  Future<void> lanjut() => _tap(tester, find.widgetWithText(AppButton, 'Lanjut'));

  await _isiField(tester, 'Budi');
  await lanjut(); // Q0 nama
  await _isiField(tester, '3000000');
  await lanjut(); // Q1
  await _tap(tester, find.text('Ga ngekos'));
  await lanjut(); // Q2 -> Q3 dilewati
  await _isiField(tester, '50000');
  await lanjut(); // Q4
  await _tap(tester, find.text('Ga ada'));
  await lanjut(); // Q5 -> Q6 dilewati
  await _isiField(tester, '60000');
  await lanjut(); // Q7
  await _tap(tester, find.text('Jarang (kurang dari 2x sebulan)'));
  await lanjut(); // Q8 -> Q9 dilewati
  await _tap(tester, find.text('Nabung dulu'));
  await lanjut(); // Q10
  await _isiField(tester, '500000');
  await lanjut(); // Q11
  await _tap(tester, find.text('Ga ada'));
  await lanjut(); // Q12 -> L05
}

/// Onboarding L05 -> L06 -> L07 -> L08.
Future<void> _onboardingSampaiBeranda(WidgetTester tester) async {
  expect(find.text('Pilih Tema Warna'), findsOneWidget);
  await _tap(tester, find.text('Teal'));
  await _tap(tester, find.widgetWithText(AppButton, 'Lanjut'));

  expect(find.text('Bahasa tampilan'), findsOneWidget);
  await _tap(tester, find.text('Indonesia Santai'));
  await _tap(tester, find.widgetWithText(AppButton, 'Lanjut'));

  expect(find.byType(HasilRencanaView), findsOneWidget);
  // K-Means butuh waktu muat model - tunggu sampe isi L07 muncul.
  for (
    var i = 0;
    i < 20 && find.text('RENCANA KEUANGAN KAMU').evaluate().isEmpty;
    i++
  ) {
    await _muat(tester, ms: 500);
  }
  expect(find.text('RENCANA KEUANGAN KAMU'), findsOneWidget);
  await _tap(tester, find.widgetWithText(AppButton, 'Atur sendiri nanti'));

  expect(find.byType(ShellView), findsOneWidget);
  await _muat(tester);
}

/// Catat satu transaksi lewat FAB L08 -> L09 -> Simpan.
Future<void> _catatTransaksi(
  WidgetTester tester, {
  required String deskripsi,
  required String nominal,
  required String kategori,
  HasilKategorisasi Function(String, Map<String, List<String>>)? prediksi,
}) async {
  await _tap(tester, find.byType(FloatingActionButton));
  expect(find.byType(TambahTransaksiView), findsOneWidget);
  await _muat(tester, ms: 400);

  final c = Get.find<TambahTransaksiController>();
  // Default: manual, biar pilihan kategori di tes deterministik (model TFLite
  // ga bisa dibuka di test host - alur AI sudah diuji terpisah lewat hook).
  c.kategorikanUji = prediksi ?? _prediksiManual;

  // L09 punya field DOMPET; di app fresh dompet default harus sudah ada
  // (DESIGN L14: "selalu ada Dompet Utama") - bukan pilihan kosong.
  expect(
    find.text('Pilih dompet'),
    findsNothing,
    reason: 'dompet default belum ada - pemilih dompet kosong di app fresh',
  );
  expect(c.dompetId.value, isNotNull, reason: 'dompet default terpilih');


  await tester.enterText(find.byKey(const Key('field-deskripsi')), deskripsi);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump();

  if (kategori.isNotEmpty) {
    await _tap(tester, find.text(kategori));
  }
  await tester.enterText(find.byKey(const Key('field-nominal')), nominal);
  await tester.pump();

  await _tap(tester, find.text('Simpan'));
  await _muat(tester);
  await _tutupToast(tester);
  expect(find.byType(TambahTransaksiView), findsNothing, reason: 'balik L08');
}

/// Prediksi kategori buat alur 2/3/5: biarkan user pilih manual (model
/// TFLite ga bisa dibuka di test host).
HasilKategorisasi _prediksiManual(String teks, Map<String, List<String>> peta) =>
    const HasilKategorisasi(confidence: 0, sumber: 'manual');

/// Prediksi buat alur 4: keyword custom pakai KeywordRule ASLI (lib/ai),
/// sisanya jatuh ke "model" (diganti aturan tetap di test host).
HasilKategorisasi _prediksiDenganKeyword(
  String teks,
  Map<String, List<String>> peta,
) {
  final m = peta.isEmpty ? null : KeywordRule(peta).match(teks);
  if (m != null) {
    return HasilKategorisasi(
      kategoriId: m.kategori,
      confidence: 1.0,
      sumber: 'keyword',
    );
  }
  return const HasilKategorisasi(
    kategoriLabel: 'Makanan & Minuman',
    confidence: 0.8,
    sumber: 'model',
  );
}

/// Kunci periode anggaran 'YYYY-MM' (sama dengan PeriodeBulan di L12).
Future<String> _periode() async {
  final n = sekarang();
  return '${n.year}-${n.month.toString().padLeft(2, '0')}';
}

/// Tanggal hari ini dalam format kolom t_transaksi.
Future<String> _hariIni() async => sekarang().toIso8601String();

/// Siapkan akun login (email + hash sandi) yang sudah lewat L03 + kuis
/// L04 lengkap - buat alur yang tidak menguji onboarding. Sejak splash
/// guard Tahap 3, kuis belum lengkap -> splash melempar ke kuis, bukan
/// Beranda, jadi kuisnya wajib beres biar _bukaDariSplash tetap ke L08.
Future<int> _siapkanSesiAkun() async {
  final uid = await helper.userDao.daftar(
    email: 'rani@kampus.ac.id',
    passwordHash: PasswordHash.hash('rahasia123'),
    nama: 'Rani',
  );
  await helper.userDao.simpanStatus(uid, 'mahasiswa');
  for (final p in kuisSemua) {
    await helper.jawabanKuisDao.simpan(
      uid,
      p.kode,
      nominal: p.tipe == KuisTipe.nominal ? 10000 : null,
      pilihan: p.tipe == KuisTipe.nominal
          ? null
          : p.tipe == KuisTipe.teks
              ? 'Rani'
              : p.opsi.first,
    );
  }
  return uid;
}

/// App fresh dengan sesi sudah ada: L01 Splash -> L08.
Future<void> _bukaDariSplash(WidgetTester tester) async {
  await _pumpApp(tester);
  await _muat(tester, ms: 1600);
  expect(find.byType(ShellView), findsOneWidget);
  await _muat(tester);
}

/// Isi satu batas anggaran lewat sheet L12 ('Tambah batas' -> kategori ->
/// nominal -> Simpan).
Future<void> _isiBatas(
  WidgetTester tester, {
  required String kategori,
  required String batas,
}) async {
  await _tap(tester, find.byTooltip('Tambah batas'));
  expect(find.text('Tambah Batas Anggaran'), findsOneWidget);

  await _tap(tester, find.text(kategori).last);
  await tester.enterText(find.byKey(const Key('field-batas')), batas);
  await tester.pump();

  await _tap(tester, find.text('Simpan'));
  await _muat(tester);
  await _tutupToast(tester);
  expect(find.text('Tambah Batas Anggaran'), findsNothing,
      reason: 'sheet tertutup setelah simpan');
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

    // Jangan sentuh plugin notifikasi - pakai seam kirimUji (T18).
    notifikasi = NotifikasiService();
    notifikasi.kirimUji = (_) async {};
    Get.put<NotifikasiService>(notifikasi);
  });

  tearDown(() async {
    await helper.close();
    Get.reset();
  });

  group('alur penuh', () {
    testWidgets(
      'alur 1 tamu: splash -> tamu -> status -> kuis 13Q -> L07 -> L08 -> '
      'catat transaksi AI -> L10 -> L12 -> L13',
      (tester) async {
        _abaikanMissingPlugin();

        // L01 Splash -> L02 (belum ada sesi).
        await _pumpApp(tester);
        expect(find.text('Catat. Analisis. Saran.'), findsOneWidget);
        await _muat(tester, ms: 1600);
        expect(find.byType(LoginView), findsOneWidget);

        // L02 mode tamu -> L03.
        await _tap(tester, find.widgetWithText(AppButton, 'Lanjut sebagai tamu'));
        expect(find.byType(PilihStatusView), findsOneWidget);
        expect(find.text('Kamu sekarang?'), findsOneWidget);

        // L03 -> L04.
        await _tap(tester, find.text('Saya Mahasiswa'));
        await _tap(tester, find.widgetWithText(AppButton, 'Lanjut'));
        expect(find.text('Kuis Keuangan'), findsOneWidget);
        expect(find.text('1 dari 13'), findsOneWidget);

        // Kuis 13 soal penuh (Q0 nama + Q1..Q12) -> L05.
        await _jawabKuisPenuh(tester);
        final jawaban = await helper.jawabanKuisDao.byUser(await _userId());
        expect(jawaban, hasLength(13), reason: 'kuis 13Q tanpa skip');

        // L05 -> L06 -> L07 -> L08.
        await _onboardingSampaiBeranda(tester);
        expect(find.text('Sisa saldo'), findsOneWidget);

        // Catat transaksi: AI yang milih kategori.
        await _catatTransaksi(
          tester,
          deskripsi: 'nasi padang rumah',
          nominal: '45000',
          kategori: '',
          prediksi: (teks, peta) => const HasilKategorisasi(
            kategoriLabel: 'Makanan & Minuman',
            confidence: 0.92,
            sumber: 'model',
          ),
        );

        final transaksi = await helper.transaksiDao.byUser(await _userId());
        expect(transaksi, hasLength(1));
        expect(transaksi.first['sumber_prediksi'], 'model');
        expect(transaksi.first['kategori_id'], isNotNull,
            reason: 'AI sudah memilih kategori');

        // L10 Riwayat.
        await _keTab(tester, 'Riwayat');
        expect(find.byType(RiwayatView), findsOneWidget);
        expect(find.text('nasi padang rumah'), findsWidgets);

        // L12 Anggaran.
        await _keTab(tester, 'Anggaran');
        expect(find.byType(AnggaranView), findsOneWidget);

        // L13 Profil (mode tamu).
        await _keTab(tester, 'Profil');
        expect(find.byType(ProfilView), findsOneWidget);
        expect(find.text('Mode Tamu'), findsOneWidget);

        _lulus('alur1', 'Tamu L01-L13 + transaksi AI');
      },
    );

    testWidgets(
      'alur 2 daftar: akun email+sand -> onboarding -> 5 transaksi -> '
      '3 anggaran -> L15 peringatan -> notifikasi',
      (tester) async {
        _abaikanMissingPlugin();

        // L01 -> L02 mode daftar.
        await _pumpApp(tester);
        await _muat(tester, ms: 1600);
        expect(find.byType(LoginView), findsOneWidget);

        await _tap(tester, find.text('Belum punya akun? Daftar'));
        expect(find.text('Buat akun MONEVA'), findsOneWidget);

        await tester.enterText(
          find.byType(TextField).at(0),
          'rani@kampus.ac.id',
        );
        await tester.enterText(find.byType(TextField).at(1), 'rahasia123');
        await tester.pump();
        await _tap(tester, find.widgetWithText(AppButton, 'Daftar'));

        // Onboarding L03 -> L04 (jawaban ringkas, conditional dilewati).
        expect(find.byType(PilihStatusView), findsOneWidget);
        await _tap(tester, find.text('Saya Mahasiswa'));
        await _tap(tester, find.widgetWithText(AppButton, 'Lanjut'));
        expect(find.text('Kuis Keuangan'), findsOneWidget);
        await _jawabKuisRingkas(tester);
        await _onboardingSampaiBeranda(tester);

        final uid = await _userId();

        // 5 transaksi dengan kategori berbeda-beda.
        await _catatTransaksi(
          tester,
          deskripsi: 'nasi padang kampus',
          nominal: '60000',
          kategori: 'Makanan & Minuman',
        );
        await _catatTransaksi(
          tester,
          deskripsi: 'angkot pagi',
          nominal: '30000',
          kategori: 'Transportasi',
        );
        await _catatTransaksi(
          tester,
          deskripsi: 'fotokopi tugas',
          nominal: '45000',
          kategori: 'Kuliah',
        );
        await _catatTransaksi(
          tester,
          deskripsi: 'nonton bioskop',
          nominal: '40000',
          kategori: 'Hiburan',
        );
        await _catatTransaksi(
          tester,
          deskripsi: 'beli sepatu online',
          nominal: '25000',
          kategori: 'Belanja Online',
        );

        final transaksi = await helper.transaksiDao.byUser(uid);
        expect(transaksi, hasLength(5), reason: '5 transaksi kecatat');
        expect(
          transaksi.map((t) => t['kategori_id']).toSet().length,
          5,
          reason: 'kategorinya berbeda-beda',
        );

        // 3 anggaran - Makanan sengaja kekecilan biar peringatan muncul.
        await _keTab(tester, 'Anggaran');
        expect(find.byType(AnggaranView), findsOneWidget);
        await _isiBatas(tester, kategori: 'Makanan & Minuman', batas: '10000');
        await _isiBatas(tester, kategori: 'Transportasi', batas: '50000');
        await _isiBatas(tester, kategori: 'Kuliah', batas: '50000');

        final anggaran = await helper.anggaranDao.periode(uid, await _periode());
        expect(anggaran, hasLength(3), reason: '3 batas anggaran tersimpan');

        // L15 Daftar Peringatan - lonceng di L08.
        await _keTab(tester, 'Beranda');
        await _tap(tester, find.byType(BellBadgeButton).first);
        expect(find.byType(PeringatanView), findsOneWidget);
        expect(
          find.textContaining('% terpakai'),
          findsWidgets,
          reason: 'peringatan anggaran muncul setelah lewat ambang',
        );

        // Notifikasi Android (T18) - lewat seam kirimUji, plugin ga dipakai.
        expect(
          notifikasi.terkirim,
          isNotEmpty,
          reason: 'notifikasi peringatan anggaran terkirim',
        );
        expect(
          notifikasi.terkirim.first.pesan,
          contains('persen dari batas bulan ini terpakai'),
        );

        _lulus(
          'alur2',
          'Daftar akun -> 5 transaksi -> 3 anggaran -> L15 + notifikasi',
        );
      },
    );

    testWidgets(
      'alur 3 edit: ubah transaksi -> anggaran recompute -> hapus + Urungkan',
      (tester) async {
        _abaikanMissingPlugin();
        final uid = await _siapkanSesiAkun();
        final dompetId = await helper.dompetDao.pastikanDefault(uid);
        final kategoriId =
            (await helper.kategoriDao.bawaan()).first['id']! as int;
        final periode = await _periode();
        await helper.anggaranDao.simpanBatas(
          userId: uid,
          kategoriId: kategoriId,
          periodeBulan: periode,
          batasNominal: 10000,
        );
        final transaksiId = await helper.transaksiDao.insert({
          'user_id': uid,
          'kategori_id': kategoriId,
          'dompet_id': dompetId,
          'jenis': 'keluar',
          'nominal': 5000,
          'deskripsi': 'nasi padang',
          'tanggal': await _hariIni(),
          'sumber_prediksi': 'manual',
          'confidence': null,
        });

        // App fresh -> splash -> L08.
        await _bukaDariSplash(tester);
        expect(find.text('Sisa saldo'), findsOneWidget);

        // Anggaran sebelum edit: 5000 dari batas 10000 = 50%.
        await _keTab(tester, 'Anggaran');
        expect(find.text('50%'), findsOneWidget);

        // Ubah transaksi 5000 -> 9000 lewat L10 -> L11 -> L09 mode edit.
        await _keTab(tester, 'Riwayat');
        await _tap(tester, find.text('nasi padang'));
        expect(find.byType(DetailTransaksiView), findsOneWidget);
        await _tap(tester, find.widgetWithText(AppButton, 'Edit Transaksi'));
        expect(find.byType(TambahTransaksiView), findsOneWidget);
        expect(
          find.text('5.000'),
          findsOneWidget,
          reason: 'mode edit terisi nilai lama',
        );

        await tester.enterText(find.byKey(const Key('field-nominal')), '9000');
        await tester.pump();
        await _tap(tester, find.text('Simpan'));
        await _muat(tester);
        await _tutupToast(tester);

        expect(find.byType(DetailTransaksiView), findsOneWidget);

        final sesudahEdit = await helper.transaksiDao.byId(transaksiId);
        expect(sesudahEdit?['nominal'], 9000, reason: 'edit tersimpan');

        // Balik dulu dari L11 ke shell - bottom nav tidak ada di layar stack.
        await tester.pageBack();
        await _muat(tester);
        expect(find.byType(RiwayatView), findsOneWidget);

        // Anggaran recompute: 9000 / 10000 = 90%.
        await _keTab(tester, 'Anggaran');
        expect(find.text('90%'), findsOneWidget, reason: 'anggaran recompute');

        // Hapus transaksi + Undo (DESIGN 5.15).
        await _keTab(tester, 'Riwayat');
        await _tap(tester, find.text('nasi padang'));
        expect(find.byType(DetailTransaksiView), findsOneWidget);
        await _tap(tester, find.widgetWithText(AppButton, 'Hapus'));
        expect(find.text('Hapus transaksi ini?'), findsOneWidget);
        await _tap(tester, find.widgetWithText(TextButton, 'Hapus'));
        await _muat(tester);

        expect(find.byType(RiwayatView), findsOneWidget);
        expect(
          await helper.transaksiDao.byId(transaksiId),
          isNull,
          reason: 'transaksi hilang sebelum undo',
        );
        expect(find.text('Urungkan'), findsOneWidget);

        await _tap(tester, find.text('Urungkan'));
        await _muat(tester);
        await _tutupToast(tester);

        final dipulihkan = await helper.transaksiDao.byId(transaksiId);
        expect(dipulihkan, isNotNull, reason: 'undo harus kembalikan baris');
        expect(dipulihkan?['nominal'], 9000);
        expect(find.text('nasi padang'), findsWidgets);

        // Anggaran ikut balik ke 90%.
        await _keTab(tester, 'Anggaran');
        expect(find.text('90%'), findsOneWidget);

        _lulus(
          'alur3',
          'Edit transaksi -> recompute anggaran -> hapus + Urungkan',
        );
      },
    );

    testWidgets(
      'alur 4 kategori custom: "Jajan" + kata kunci -> "kopi" vs "kopi susu"',
      (tester) async {
        _abaikanMissingPlugin();
        final uid = await _siapkanSesiAkun();
        await _bukaDariSplash(tester);

        // Buat kategori "Jajan" dengan kata kunci "kopi susu".
        await _keTab(tester, 'Profil');
        expect(find.byType(ProfilView), findsOneWidget);
        await _tap(tester, find.text('Kelola Kategori'));
        expect(find.byType(KategoriView), findsOneWidget);
        await _tap(tester, find.byKey(const Key('tombol-tambah-kategori')));
        expect(find.text('Tambah Kategori'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('field-nama-kategori')),
          'Jajan',
        );
        await tester.enterText(
          find.byKey(const Key('field-kata-kunci')),
          'kopi susu',
        );
        await tester.pump();
        await _tap(tester, find.byKey(const Key('tombol-tambah-kata')));
        await _tap(tester, find.byKey(const Key('tombol-simpan-kategori')));
        await _muat(tester);
        await _tutupToast(tester);

        final custom = await helper.kategoriDao.milikUser(uid);
        expect(custom, hasLength(1), reason: 'kategori Jajan tersimpan');
        final idJajan = custom.first['id']! as int;
        expect(custom.first['kata_kunci'], 'kopi susu');

        await tester.pageBack();
        await _muat(tester);
        expect(find.byType(ProfilView), findsOneWidget);

        // Catat 1: "kopi" TIDAK kena kata kunci -> jatuh ke model.
        await _keTab(tester, 'Beranda');
        await _catatTransaksi(
          tester,
          deskripsi: 'kopi',
          nominal: '10000',
          kategori: '',
          prediksi: _prediksiDenganKeyword,
        );
        final pertama = await helper.transaksiDao.byUser(uid);
        expect(pertama, hasLength(1));
        expect(
          pertama.first['sumber_prediksi'],
          'model',
          reason: '"kopi" bukan kata kunci "kopi susu" - model menang',
        );
        expect(pertama.first['kategori_id'], isNot(idJajan));

        // Catat 2: "kopi susu" kena kata kunci -> keyword menang.
        await _catatTransaksi(
          tester,
          deskripsi: 'kopi susu',
          nominal: '15000',
          kategori: '',
          prediksi: _prediksiDenganKeyword,
        );
        final kedua = await helper.transaksiDao.byUser(uid);
        expect(kedua, hasLength(2));
        final barisKopi =
            kedua.firstWhere((t) => t['deskripsi'] == 'kopi susu');
        expect(
          barisKopi['sumber_prediksi'],
          'keyword',
          reason: 'keyword custom menang atas model (PRD bagian 8)',
        );
        expect(barisKopi['kategori_id'], idJajan);
        expect(barisKopi['confidence'], 1.0);

        _lulus('alur4', 'Kategori Jajan -> keyword "kopi susu" menang');
      },
    );

    testWidgets(
      'alur 5 keluar -> login lagi -> data utuh',
      (tester) async {
        _abaikanMissingPlugin();
        final uid = await _siapkanSesiAkun();
        final dompetId = await helper.dompetDao.pastikanDefault(uid);
        final id1 = await helper.transaksiDao.insert({
          'user_id': uid,
          'kategori_id': 1,
          'dompet_id': dompetId,
          'jenis': 'keluar',
          'nominal': 25000,
          'deskripsi': 'sebelum keluar',
          'tanggal': await _hariIni(),
          'sumber_prediksi': 'manual',
          'confidence': null,
        });
        await helper.transaksiDao.insert({
          'user_id': uid,
          'kategori_id': 2,
          'dompet_id': dompetId,
          'jenis': 'masuk',
          'nominal': 100000,
          'deskripsi': 'uang jajan masuk',
          'tanggal': await _hariIni(),
          'sumber_prediksi': 'manual',
          'confidence': null,
        });

        await _bukaDariSplash(tester);

        // Keluar -> L02 (data lokal tidak boleh hilang).
        await _keTab(tester, 'Profil');
        await _tap(tester, find.text('Keluar'));
        expect(find.text('Keluar?'), findsOneWidget);
        await _tap(tester, find.widgetWithText(TextButton, 'Keluar'));

        expect(find.byType(LoginView), findsOneWidget);
        expect(await helper.userDao.sesiAktifId(), isNull);
        expect(
          await helper.transaksiDao.byUser(uid),
          hasLength(2),
          reason: 'keluar TIDAK menghapus data',
        );

        // Login lagi pakai akun yang sama.
        await tester.enterText(
          find.byType(TextField).at(0),
          'rani@kampus.ac.id',
        );
        await tester.enterText(find.byType(TextField).at(1), 'rahasia123');
        await tester.pump();
        await _tap(tester, find.widgetWithText(AppButton, 'Masuk'));

        expect(find.byType(ShellView), findsOneWidget, reason: 'balik ke L08');
        await _muat(tester);
        expect(await helper.userDao.sesiAktifId(), uid);

        final sesudah = await helper.transaksiDao.byUser(uid);
        expect(sesudah, hasLength(2), reason: 'data utuh setelah login lagi');
        expect(sesudah.map((t) => t['id']), contains(id1));
        expect(
          sesudah.map((t) => t['deskripsi']),
          containsAll(<String>['sebelum keluar', 'uang jajan masuk']),
        );

        // Profil nampilin akun yang sama, bukan tamu.
        await _keTab(tester, 'Profil');
        expect(find.text('Mode Tamu'), findsNothing);
        expect(find.text('rani@kampus.ac.id'), findsOneWidget);

        _lulus('alur5', 'Keluar -> login lagi -> data utuh');
      },
    );
  });

  testWidgets(
    'laporan ringkas 5 alur -> docs/screenshots/T21-e2e-ringkasan.png',
    (tester) async {
      expect(
        laporan,
        hasLength(5),
        reason: 'belum semua alur jalan - jalankan 5 alur dulu',
      );

      // Font tes default digambar kotak - muat font sungguhan (Roboto dari
      // SDK Flutter) supaya screenshot laporan kebaca. Baca berkas = kerja
      // nyata, jadi masuk zona runAsync.
      final keluarga = await tester.runAsync(_muatFontLaporan);

      tester.view.physicalSize = const Size(540, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build('teal'),
          home: RepaintBoundary(
            child: Scaffold(
              backgroundColor: const Color(0xFFF8FAFC),
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: _LaporanT21(
                  baris: List.of(laporan),
                  keluarga: keluarga,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // Rasterisasi + tulis berkas butuh kerja nyata - jalankan di luar zona
      // fake-async supaya ga nungguin timeout panjang.
      final berkas = File('docs/screenshots/T21-e2e-ringkasan.png');
      final panjang = await tester.runAsync(() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byType(RepaintBoundary).first,
        );
        final gambar = await boundary.toImage(pixelRatio: 1.5);
        final data = await gambar.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) return 0;
        await berkas.parent.create(recursive: true);
        await berkas.writeAsBytes(data.buffer.asUint8List(), flush: true);
        return berkas.lengthSync();
      });

      expect(berkas.existsSync(), isTrue);
      expect(panjang, greaterThan(1000));
    },
  );
}

/// Muat font beneran buat laporan. Urutan kandidat: Roboto milik SDK Flutter
/// (Apache-2.0, ada tiap instalasi Flutter) -> font bawaan OS.
/// Balik null kalau ga ada satupun (laporan tetap dibuat, cuma font tes).
Future<String?> _muatFontLaporan() async {
  final kandidat = <String>[];

  // Naik dari executable proses tes (flutter_tester / dart) sampe ketemu
  // akar SDK Flutter yang punya font material.
  Directory? dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 8 && dir != null; i++) {
    final berkas = File(
      '${dir.path}/bin/cache/artifacts/material_fonts/roboto-regular.ttf',
    );
    if (berkas.existsSync()) {
      kandidat.add(berkas.path);
      break;
    }
    dir = dir.parent;
  }

  kandidat.addAll(const [
    'C:/Windows/Fonts/segoeui.ttf',
    'C:/Windows/Fonts/arial.ttf',
    '/System/Library/Fonts/Supplemental/Arial.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
  ]);

  for (final path in kandidat) {
    try {
      final berkas = File(path);
      if (!await berkas.exists()) continue;
      final bytes = await berkas.readAsBytes();
      final muat = FontLoader(_fontLaporan);
      muat.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
      await muat.load();
      return _fontLaporan;
    } catch (_) {
      // kandidat berikutnya
    }
  }
  return null;
}

const String _fontLaporan = 'LaporanRoboto';

/// Kartu ringkasan status 5 alur - isi murni dari hasil test di atas.
class _LaporanT21 extends StatelessWidget {
  const _LaporanT21({required this.baris, this.keluarga});

  final List<Map<String, String>> baris;

  /// Keluarga font hasil [_muatFontLaporan] (null = font tes).
  final String? keluarga;

  TextStyle? _pilih(TextStyle? gaya) => gaya?.copyWith(fontFamily: keluarga);

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final lulus = baris.where((b) => b['status'] == 'LULUS').length;
    final semuaLulus = lulus == baris.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'T21 - Uji 5 alur penuh',
          style: _pilih(teks.titleLarge)?.copyWith(
            fontSize: 26,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'MONEVA · end-to-end dari app fresh (bukan emulator)',
          style: _pilih(teks.bodySmall)?.copyWith(
            fontSize: 14,
            color: const Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 16),
        _BarisHeader(keluarga: keluarga),
        const SizedBox(height: 8),
        for (final b in baris) _BarisLaporan(baris: b, keluarga: keluarga),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: (semuaLulus
                    ? const Color(0xFF22C55E)
                    : const Color(0xFFEF4444))
                .withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            semuaLulus
                ? '$lulus/${baris.length} alur LULUS · flutter test hijau'
                : '$lulus/${baris.length} alur lulus · ada yang gagal',
            style: _pilih(teks.titleMedium)?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Sumber: test/e2e/alur_t21_test.dart (otomatis dari hasil test)',
          style: _pilih(teks.bodySmall)?.copyWith(
            fontSize: 12,
            color: const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}

class _BarisHeader extends StatelessWidget {
  const _BarisHeader({this.keluarga});

  final String? keluarga;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          const Expanded(child: SizedBox()),
          Expanded(
            flex: 3,
            child: Text(
              'ALUR',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontFamily: keluarga,
                fontSize: 12,
                letterSpacing: 1,
                color: const Color(0xFF64748B),
              ),
            ),
          ),
          Expanded(
            child: Text(
              'HASIL',
              textAlign: TextAlign.right,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontFamily: keluarga,
                fontSize: 12,
                letterSpacing: 1,
                color: const Color(0xFF64748B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BarisLaporan extends StatelessWidget {
  const _BarisLaporan({required this.baris, this.keluarga});

  final Map<String, String> baris;
  final String? keluarga;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final lulus = baris['status'] == 'LULUS';
    final warna = lulus ? const Color(0xFF15803D) : const Color(0xFFB91C1C);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              baris['nama'] ?? '',
              maxLines: 2,
              style: teks.bodyMedium?.copyWith(
                fontFamily: keluarga,
                fontSize: 15,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              baris['status'] ?? '',
              textAlign: TextAlign.right,
              style: teks.labelMedium?.copyWith(
                fontFamily: keluarga,
                fontSize: 14,
                color: warna,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
