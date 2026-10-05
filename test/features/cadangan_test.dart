// T20 - L13b Cadangan Data (UI):
// - peringatan isi file (data keuangan + hash kata sandi) tampil SEBELUM ekspor
// - ekspor -> share sheet dengan nama moneva-backup-YYYYMMDD-HHmm.json
// - file rusak -> dialog pesan jelas, data tidak disentuh
// - file valid -> pratinjau jumlah baris -> mode Ganti/Gabung
// - mode Ganti wajib konfirmasi yang menyebut jumlah data yang hilang
// - offline strip + penjelasan "Data mungkin belum terbaru."
// - 4 state: loading / kosong / error / offline

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/core/backup/cadangan_berkas.dart';
import 'package:moneva/core/backup/cadangan_service.dart';
import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/connectivity/connectivity_controller.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/utils/password_hash.dart';
import 'package:moneva/core/widgets/offline_strip.dart';
import 'package:moneva/core/widgets/skeleton.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/profil/cadangan_controller.dart';
import 'package:moneva/features/profil/cadangan_view.dart';
import 'package:moneva/features/shell/shell_view.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late DbHelper helper;
late BerkasPalsu berkas;
late String fileCadangan;

/// Fake akses berkas: share sheet + file picker diganti simpanan di memori,
/// biar tes tidak butuh plugin Android.
class BerkasPalsu implements LayananBerkasCadangan {
  String? filePilihan;
  String? isiTersimpan;
  String? namaTersimpan;

  @override
  Future<String?> simpan({
    required String isi,
    required String namaFile,
  }) async {
    isiTersimpan = isi;
    namaTersimpan = namaFile;
    return namaFile;
  }

  @override
  Future<String?> pilih() async => filePilihan;
}

Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(500, 1100);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    GetMaterialApp(
      theme: AppTheme.build('teal'),
      initialRoute: AppRoutes.cadangan,
      getPages: appPages,
      initialBinding: AppBinding(),
      defaultTransition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 250),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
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

    final uid = await helper.userDao.tamu();
    await helper.userDao.update(uid, {
      'email': 'rani@kampus.ac.id',
      'nama': 'Rani',
      'status': 'mahasiswa',
      'password_hash': PasswordHash.hash('rahasia123'),
    });
    await helper.dompetDao.pastikanDefault(uid, saldoAwal: 5000);
    await helper.transaksiDao.insert({
      'user_id': uid,
      'kategori_id': 1,
      'dompet_id': 1,
      'jenis': 'keluar',
      'nominal': 25000,
      'deskripsi': 'dari file',
      'tanggal': '2026-10-03T09:00:00',
      'sumber_prediksi': 'keyword',
      'confidence': 0.9,
    });

    // Snapshot cadangan SEBELUM data tambahan di bawah - file mewakili
    // data "lama di HP" yang akan diganti saat impor Ganti.
    fileCadangan = await CadanganService(helper).ekspor(uid);

    await helper.transaksiDao.insert({
      'user_id': uid,
      'kategori_id': null,
      'dompet_id': null,
      'jenis': 'keluar',
      'nominal': 9999,
      'deskripsi': 'data lama',
      'tanggal': '2026-01-01T00:00:00',
      'sumber_prediksi': 'manual',
      'confidence': null,
    });

    berkas = BerkasPalsu();
    Get.put(CadanganController(berkas: berkas));
  });

  tearDown(() async {
    await helper.close();
    Get.reset();
  });

  testWidgets('peringatan isi file + ekspor lewat share sheet', (tester) async {
    await _pumpApp(tester);

    expect(find.text(peringatanIsiFile), findsOneWidget);
    expect(find.text('Simpan ke Downloads'), findsOneWidget);
    expect(find.text('Pilih file JSON'), findsOneWidget);

    await _tap(tester, find.byKey(const Key('tombol-ekspor-cadangan')));

    expect(berkas.namaTersimpan, isNotNull);
    expect(
      berkas.namaTersimpan,
      matches(RegExp(r'^moneva-backup-\d{8}-\d{4}\.json$')),
      reason: 'nama file wajib moneva-backup-YYYYMMDD-HHmm.json',
    );

    final isi = berkas.isiTersimpan!;
    expect(isi, contains('"format": "moneva-backup"'));
    expect(isi, contains('"t_transaksi"'));
    expect(isi, contains('dari file'));
    expect(
      isi,
      contains('sha256\$'),
      reason: 'hash password ikut terbawa ke file',
    );

    final pesan = tester.widget<Text>(
      find.byKey(const Key('pesan-status-cadangan')),
    );
    expect(pesan.data, contains('hash kata sandi'));
  });

  testWidgets('file rusak ditolak dengan pesan jelas', (tester) async {
    berkas.filePilihan = '{ "format": "moneva-backup", tidak valid';
    await _pumpApp(tester);

    await _tap(tester, find.byKey(const Key('tombol-impor-cadangan')));

    expect(find.byKey(const Key('pesan-galat-impor')), findsOneWidget);
    expect(
      find.textContaining('JSON yang valid'),
      findsWidgets,
      reason: 'pesan harus jelas bilang file-nya rusak',
    );
    expect(find.text('Isi file cadangan'), findsNothing);

    // Data lama tetap utuh.
    expect(await helper.transaksiDao.count(), 2);
  });

  testWidgets('file valid -> pratinjau jumlah baris', (tester) async {
    berkas.filePilihan = fileCadangan;
    await _pumpApp(tester);

    await _tap(tester, find.byKey(const Key('tombol-impor-cadangan')));

    expect(find.text('Isi file cadangan'), findsOneWidget);
    expect(find.byKey(const Key('pratinjau-t_transaksi')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('pratinjau-t_transaksi'))).data,
      '1',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('pratinjau-t_dompet'))).data,
      '1',
    );
    expect(find.byKey(const Key('tombol-mode-ganti')), findsOneWidget);
    expect(find.byKey(const Key('tombol-mode-gabung')), findsOneWidget);

    await _tap(tester, find.text('Batal'));
    expect(find.text('Isi file cadangan'), findsNothing);
    expect(await helper.transaksiDao.count(), 2, reason: 'batal = tanpa ubah');
  });

  testWidgets('mode Ganti: konfirmasi menyebut data hilang, data jadi file',
      (tester) async {
    berkas.filePilihan = fileCadangan;
    await _pumpApp(tester);

    await _tap(tester, find.byKey(const Key('tombol-impor-cadangan')));
    await _tap(tester, find.byKey(const Key('tombol-mode-ganti')));

    // Dialog konfirmasi wajib menyebut jumlah data yang akan hilang.
    expect(find.text('Ganti semua data di HP?'), findsOneWidget);
    expect(find.textContaining('akan hilang'), findsOneWidget);
    expect(find.textContaining('2 transaksi'), findsOneWidget);
    expect(find.textContaining('9 kategori'), findsOneWidget);

    await _tap(tester, find.text('Ganti Data'));

    expect(find.text('Impor selesai'), findsOneWidget);
    expect(find.textContaining('baris'), findsWidgets);

    // Data lama hilang, isi file yang terbaca.
    final transaksi = await helper.transaksiDao.all();
    expect(transaksi.length, 1);
    expect(transaksi.first['deskripsi'], 'dari file');
    expect(
      transaksi.any((t) => t['deskripsi'] == 'data lama'),
      isFalse,
      reason: 'import Ganti = data lama hilang',
    );

    await _tap(tester, find.byKey(const Key('tombol-muat-ulang')));
    expect(find.byType(ShellView), findsOneWidget);
  });

  testWidgets('mode Gabung: id lama tidak ditimpa', (tester) async {
    berkas.filePilihan = fileCadangan;
    await _pumpApp(tester);

    await _tap(tester, find.byKey(const Key('tombol-impor-cadangan')));
    await _tap(tester, find.byKey(const Key('tombol-mode-gabung')));

    expect(find.text('Impor selesai'), findsOneWidget);
    expect(find.textContaining('dilewati'), findsOneWidget);

    // 2 transaksi: id 1 (bentrok, dipertahankan) + id 2 tidak ada di file.
    final transaksi = await helper.transaksiDao.all();
    expect(transaksi.length, 2);
    expect(
      transaksi.map((t) => t['deskripsi']),
      containsAll(<String>['dari file', 'data lama']),
      reason: 'baris lama tidak ditimpa, baris file tidak menabrak id',
    );
  });

  testWidgets('offline strip + penjelasan data mungkin belum terbaru',
      (tester) async {
    await _pumpApp(tester);
    expect(find.byType(OfflineStrip), findsNothing);

    Get.find<ConnectivityController>().offline.value = true;
    await tester.pump();

    expect(find.byType(OfflineStrip), findsOneWidget);
    expect(find.text('Lagi offline, data nyusul.'), findsOneWidget);
    expect(find.text('Data mungkin belum terbaru.'), findsOneWidget);

    Get.find<ConnectivityController>().offline.value = false;
    await tester.pump();
    expect(find.byType(OfflineStrip), findsNothing);
  });

  testWidgets('state kosong: belum ada akun aktif', (tester) async {
    await helper.userDao.tutupSesi();
    // Controller dibuang supaya binding bikin baru dan muat ulang dari DB.
    Get.delete<CadanganController>();
    await _pumpApp(tester);

    expect(find.text('Belum ada akun aktif'), findsOneWidget);
    expect(find.text('Ke Login'), findsOneWidget);
  });

  testWidgets('state error: pesan + tombol Coba lagi', (tester) async {
    Get.delete<CadanganController>();
    Get.delete<DbHelper>();
    await _pumpApp(tester);

    expect(find.text('Data belum bisa dimuat'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('state loading: skeleton sebelum data siap', (tester) async {
    // Controller dibuang supaya binding bikin baru - frame pertama masih
    // loading (status default) sebelum ambilData selesai.
    Get.delete<CadanganController>();
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.build('teal'),
        initialRoute: AppRoutes.cadangan,
        getPages: appPages,
        initialBinding: AppBinding(),
      ),
    );

    expect(find.byType(SkeletonKartu), findsWidgets);

    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(SkeletonKartu), findsNothing);
    expect(find.byKey(const Key('isi-cadangan')), findsOneWidget);
  });
}
