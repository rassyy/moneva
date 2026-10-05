// T13 - L14 Kelola Dompet:
// - saldo = saldo_awal + (masuk - keluar) dari t_transaksi dompet itu
// - default selalu ada (seed "Dompet Utama"), satu baris is_default = 1
// - CRUD: tambah / ubah nama+saldo awal / set default / hapus + undo
// - hapus dompet: transaksi PINDAH ke dompet default, tidak ikut terhapus
// - guard: total dompet = 1 -> hapus mati ("Dompet utama tidak bisa dihapus")
// - validasi: nama wajib + maks 20 karakter, saldo >= 0
// - 4 state (skeleton / kosong / error / offline) + alur L13 -> L14 -> back

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/connectivity/connectivity_controller.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/state/page_state_controller.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/utils/validasi.dart';
import 'package:moneva/core/widgets/app_button.dart';
import 'package:moneva/core/widgets/main_bottom_nav.dart';
import 'package:moneva/core/widgets/offline_strip.dart';
import 'package:moneva/core/widgets/skeleton.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/dompet/dompet_controller.dart';
import 'package:moneva/features/dompet/dompet_model.dart';
import 'package:moneva/features/dompet/dompet_view.dart';
import 'package:moneva/features/profil/profil_controller.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late DbHelper helper;

Future<int> _userIdSesi() async =>
    (await helper.userDao.sesiAktif())!['id']! as int;

/// Tambah dompet lewat DAO (setup data, bukan yang diuji).
Future<int> _dompet({
  required String nama,
  double saldoAwal = 0,
  bool isDefault = false,
}) async {
  return helper.dompetDao.insert({
    'user_id': await _userIdSesi(),
    'nama': nama,
    'saldo_awal': saldoAwal,
    'is_default': isDefault ? 1 : 0,
  });
}

Future<void> _transaksi({
  required int dompetId,
  required String jenis,
  required double nominal,
}) async {
  await helper.transaksiDao.insert({
    'user_id': await _userIdSesi(),
    'kategori_id': null,
    'dompet_id': dompetId,
    'jenis': jenis,
    'nominal': nominal,
    'deskripsi': 'catatan',
    'tanggal': '2026-10-03T10:00:00',
    'sumber_prediksi': 'manual',
    'confidence': null,
  });
}

/// Data contoh: Dompet Utama (default) + GoPay, transaksi di dua dompet.
Future<void> _isiDataContoh() async {
  final utama = await _dompet(
    nama: 'Dompet Utama',
    saldoAwal: 1500000,
    isDefault: true,
  );
  final gopay = await _dompet(nama: 'GoPay', saldoAwal: 250000);

  await _transaksi(dompetId: utama, jenis: 'keluar', nominal: 400000);
  await _transaksi(dompetId: utama, jenis: 'masuk', nominal: 300000);
  await _transaksi(dompetId: gopay, jenis: 'keluar', nominal: 75000);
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

/// Masuk L14 lewat alur user asli: L13 -> "Kelola Dompet" (T12 shortcut).
Future<void> _bukaDompet(WidgetTester tester) async {
  await _bukaTabProfil(tester);
  await tester.tap(find.text('Kelola Dompet'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Masuk L14 langsung lewat route - buat tes state yang L13-nya ikut bermasalah
/// (sesi ditutup / DB hilang).
Future<void> _bukaDompetLangsung(WidgetTester tester) async {
  Get.toNamed<void>(AppRoutes.dompet);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump();
}

/// Baris dompet di daftar L14 (bukan teks yang sama di sheet / dialog).
Finder _barisDiDaftar(String nama) => find.descendant(
      of: find.byKey(const Key('daftar-dompet')),
      matching: find.text(nama),
    );

/// Tutup snackbar toast sebelum tes selesai (biar ticker overlay selesai).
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

  group('model L14', () {
    test('saldo = saldo awal + masuk - keluar per dompet', () {
      final hasil = hitungDompet(
        dompet: [
          {
            'id': 1,
            'nama': 'Dompet Utama',
            'saldo_awal': 1500000,
            'is_default': 1,
          },
          {'id': 2, 'nama': 'GoPay', 'saldo_awal': 250000, 'is_default': 0},
        ],
        gerak: const {1: -100000, 2: -75000},
      );

      expect(hasil.baris, hasLength(2));
      expect(hasil.baris.first.nama, 'Dompet Utama');
      expect(hasil.baris.first.saldo, 1400000);
      expect(hasil.baris[1].saldo, 175000);
      expect(hasil.totalSaldo, 1575000);
      expect(hasil.jumlah, 2);
      expect(hasil.defaultDompet!.id, 1);
    });

    test('dompet default selalu baris pertama', () {
      final hasil = hitungDompet(
        dompet: [
          {'id': 5, 'nama': 'A', 'saldo_awal': 0, 'is_default': 0},
          {'id': 6, 'nama': 'B', 'saldo_awal': 0, 'is_default': 1},
        ],
        gerak: const {},
      );

      expect(hasil.baris.first.id, 6, reason: 'default di paling atas');
      expect(hasil.defaultDompet!.id, 6);
    });

    test('saldo negatif tetap dihitung (bukan di-clamp)', () {
      final hasil = hitungDompet(
        dompet: [
          {'id': 1, 'nama': 'A', 'saldo_awal': 50000, 'is_default': 1},
        ],
        gerak: const {1: -90000},
      );

      expect(hasil.baris.first.saldo, -40000);
      expect(hasil.totalSaldo, -40000);
    });

    test('hanya boleh hapus kalau lebih dari satu dompet', () {
      expect(bolehHapusDompet(jumlahDompet: 1, isDefault: true), isFalse);
      expect(bolehHapusDompet(jumlahDompet: 1, isDefault: false), isFalse);
      expect(bolehHapusDompet(jumlahDompet: 2, isDefault: true), isTrue);
      expect(bolehHapusDompet(jumlahDompet: 2, isDefault: false), isTrue);
      expect(
        alasanTidakBisaHapus(jumlahDompet: 1),
        'Dompet utama tidak bisa dihapus',
      );
    });

    test('validasi nama: wajib isi, maks 20 karakter', () {
      expect(validasiNamaDompet(''), 'Nama dompet wajib diisi');
      expect(validasiNamaDompet('   '), 'Nama dompet wajib diisi');
      expect(validasiNamaDompet('BCA'), isNull);
      expect(validasiNamaDompet('a' * 20), isNull);
      expect(validasiNamaDompet('a' * 21), contains('maksimal'));
    });

    test('validasi saldo awal: tidak boleh minus', () {
      expect(validasiSaldoAwal(0), isNull);
      expect(validasiSaldoAwal(500000), isNull);
      expect(validasiSaldoAwal(-1), 'Saldo awal tidak boleh minus');
    });

    test('T19: saldo awal batas atas 2 miliar (termasuk batasnya)', () {
      expect(validasiSaldoAwal(kMaksNominal), isNull, reason: 'tepat batas sah');
      expect(
        validasiSaldoAwal(kMaksNominal + 1),
        'Saldo awal maksimal Rp 2 miliar',
      );
      expect(validasiSaldoAwal(kMaksNominal - 1), isNull);
    });
  });

  group('DAO dompet', () {
    test('pastikanDefault seed Dompet Utama saat belum ada dompet', () async {
      final userId = await _userIdSesi();

      final id = await helper.dompetDao.pastikanDefault(userId);

      final rows = await helper.dompetDao.byUser(userId);
      expect(rows, hasLength(1));
      expect(rows.first['id'], id);
      expect(rows.first['nama'], 'Dompet Utama');
      expect(rows.first['is_default'], 1);
    });

    test('setDefault menandai tepat satu dompet', () async {
      final userId = await _userIdSesi();
      final a = await _dompet(nama: 'A', isDefault: true);
      await _dompet(nama: 'B');
      final b = (await helper.dompetDao.byUser(userId))[1]['id']! as int;

      await helper.dompetDao.setDefault(userId: userId, dompetId: b);

      final rows = await helper.dompetDao.byUser(userId);
      final defaultSekarang =
          rows.where((d) => d['is_default'] == 1).toList();
      expect(defaultSekarang, hasLength(1));
      expect(defaultSekarang.first['id'], b);
      expect(a != b, isTrue);
    });

    test('pastikanDefault menandai default kalau ada yang belum ditandai',
        () async {
      final userId = await _userIdSesi();
      await _dompet(nama: 'A', isDefault: false);
      await _dompet(nama: 'B', isDefault: false);

      await helper.dompetDao.pastikanDefault(userId);

      final defaultSekarang =
          (await helper.dompetDao.byUser(userId))
              .where((d) => d['is_default'] == 1)
              .toList();
      expect(defaultSekarang, hasLength(1));
    });

    test('gerakPerDompet: masuk positif, keluar negatif', () async {
      final userId = await _userIdSesi();
      final a = await _dompet(nama: 'A', isDefault: true);
      final b = await _dompet(nama: 'B');

      await _transaksi(dompetId: a, jenis: 'masuk', nominal: 500000);
      await _transaksi(dompetId: a, jenis: 'keluar', nominal: 120000);
      await _transaksi(dompetId: b, jenis: 'keluar', nominal: 30000);
      // Tanpa dompet_id tidak ikut terhitung.
      await _transaksi(dompetId: 0, jenis: 'keluar', nominal: 999);

      final gerak = await helper.transaksiDao.gerakPerDompet(userId);
      expect(gerak[a], 380000);
      expect(gerak[b], -30000);
      expect(await helper.transaksiDao.jumlahDiDompet(a), 2);
      expect(await helper.transaksiDao.jumlahDiDompet(b), 1);
    });
  });

  group('controller L14', () {
    test('muat: daftar + saldo + total, default pertama', () async {
      await _isiDataContoh();
      final c = DompetController();
      Get.put<DompetController>(c);

      await c.muat();

      expect(c.status.value, PageStatus.siap);
      expect(c.ringkas.jumlah, 2);
      expect(c.ringkas.baris.first.nama, 'Dompet Utama');
      expect(c.ringkas.baris.first.isDefault, isTrue);
      expect(c.ringkas.baris.first.saldo, 1400000);
      expect(c.ringkas.baris.first.jumlahTransaksi, 2);
      expect(c.ringkas.baris[1].saldo, 175000);
      expect(c.ringkas.totalSaldo, 1575000);

      c.onClose();
      Get.delete<DompetController>();
    });

    test('tanpa dompet: Dompet Utama otomatis dibuat', () async {
      final c = DompetController();
      Get.put<DompetController>(c);

      await c.muat();

      expect(c.status.value, PageStatus.siap);
      expect(c.ringkas.jumlah, 1);
      expect(c.ringkas.baris.first.nama, 'Dompet Utama');
      expect(c.ringkas.baris.first.isDefault, isTrue);

      c.onClose();
      Get.delete<DompetController>();
    });

    test('tanpa sesi user -> state kosong', () async {
      await helper.userDao.tutupSesi();
      final c = DompetController();
      Get.put<DompetController>(c);

      await c.muat();

      expect(c.status.value, PageStatus.kosong);
      expect(c.ringkas.baris, isEmpty);

      c.onClose();
      Get.delete<DompetController>();
    });

    test('CRUD: tambah -> ubah -> set default -> hapus', () async {
      final c = DompetController();
      Get.put<DompetController>(c);
      final userId = await _userIdSesi();
      await c.muat();
      final utamaId = c.ringkas.baris.first.id;

      // Tambah.
      expect(await c.simpan(nama: 'BCA', saldoAwal: 750000), isTrue);
      expect(c.ringkas.jumlah, 2);
      expect(c.ringkas.baris[1].nama, 'BCA');
      expect(c.ringkas.baris[1].saldoAwal, 750000);
      expect(c.ringkas.baris[1].isDefault, isFalse);

      // Ubah nama + saldo awal dompet kedua.
      final bca = c.ringkas.baris[1];
      expect(
        await c.simpan(
          id: bca.id,
          nama: 'BCA Tabungan',
          saldoAwal: 900000,
        ),
        isTrue,
      );
      expect(c.ringkas.baris[1].nama, 'BCA Tabungan');
      expect(c.ringkas.baris[1].saldo, 900000);

      // Set default berganti ke dompet BCA.
      await c.jadikanDefault(bca.id);
      expect(c.ringkas.defaultDompet!.id, bca.id);
      expect(c.ringkas.baris.first.id, bca.id, reason: 'default jadi baris 1');

      // Hapus dompet lama (bukan default lagi) - boleh.
      expect(await c.hapus(utamaId), isTrue);
      expect(c.ringkas.jumlah, 1);
      expect(c.ringkas.baris.first.nama, 'BCA Tabungan');
      expect(
        (await helper.dompetDao.byUser(userId)).map((d) => d['nama']),
        ['BCA Tabungan'],
      );

      // Sisa satu dompet -> hapus ditolak.
      expect(await c.hapus(bca.id), isFalse);
      expect(c.ringkas.jumlah, 1);

      c.onClose();
      Get.delete<DompetController>();
    });

    test('validasi controller: nama kosong / kepanjangan / saldo minus',
        () async {
      final c = DompetController();
      Get.put<DompetController>(c);
      await c.muat();

      expect(await c.simpan(nama: '  ', saldoAwal: 1000), isFalse);
      expect(c.pesanValidasi, 'Nama dompet wajib diisi');

      expect(await c.simpan(nama: 'a' * 21, saldoAwal: 1000), isFalse);
      expect(c.pesanValidasi, contains('maksimal'));

      expect(await c.simpan(nama: 'BCA', saldoAwal: -5), isFalse);
      expect(c.pesanValidasi, contains('minus'));

      expect(c.ringkas.jumlah, 1, reason: 'tidak ada baris baru');

      c.onClose();
      Get.delete<DompetController>();
    });

    test('hapus dompet: transaksi pindah ke default, tidak terhapus',
        () async {
      await _isiDataContoh();
      final c = DompetController();
      Get.put<DompetController>(c);
      await c.muat();

      final gopay = c.ringkas.baris.firstWhere((b) => b.nama == 'GoPay');
      final utamaId = c.ringkas.defaultDompet!.id;
      expect(gopay.jumlahTransaksi, 1);

      final totalTransaksiSebelum =
          (await helper.transaksiDao.byUser(await _userIdSesi())).length;
      expect(totalTransaksiSebelum, 3);

      expect(await c.hapus(gopay.id), isTrue);

      // Transaksi utuh, cuma dompet_id yang berubah.
      final semua = await helper.transaksiDao.byUser(await _userIdSesi());
      expect(semua, hasLength(3), reason: 'transaksi tidak dihapus');
      expect(semua.where((t) => t['dompet_id'] == utamaId), hasLength(3));

// Saldo GoPay (175.000) tidak ikut pindah - yang pindah transaksinya.
      // Dompet Utama: 1.400.000 + (-75.000 dari GoPay) = 1.325.000.
      expect(c.ringkas.baris.first.saldo, 1325000);
      expect(c.ringkas.jumlah, 1);
      expect(c.ringkas.baris.first.isDefault, isTrue);
      expect(c.ringkas.baris.first.jumlahTransaksi, 3);

      c.onClose();
      Get.delete<DompetController>();
    });

    test('undo hapus: dompet + transaksi balik ke posisi semula', () async {
      await _isiDataContoh();
      final c = DompetController();
      Get.put<DompetController>(c);
      await c.muat();

      final gopay = c.ringkas.baris.firstWhere((b) => b.nama == 'GoPay');
      expect(await c.hapus(gopay.id), isTrue);
      expect(c.ringkas.jumlah, 1);

      expect(await c.undoHapus(), isTrue);

      expect(c.ringkas.jumlah, 2);
      final kembali = c.ringkas.baris.firstWhere((b) => b.nama == 'GoPay');
      expect(kembali.saldo, 175000);
      expect(kembali.jumlahTransaksi, 1);
      expect(kembali.isDefault, isFalse);
      expect(c.ringkas.totalSaldo, 1575000);

      c.onClose();
      Get.delete<DompetController>();
    });

    test('hapus dompet default: default lain otomatis dipilih', () async {
      final c = DompetController();
      Get.put<DompetController>(c);
      await c.muat();
      await c.simpan(nama: 'BCA', saldoAwal: 100000);
      final utamaId = c.ringkas.defaultDompet!.id;

      expect(await c.hapus(utamaId), isTrue);

      expect(c.ringkas.jumlah, 1);
      expect(c.ringkas.defaultDompet!.nama, 'BCA',
          reason: 'tidak boleh tanpa default');

      c.onClose();
      Get.delete<DompetController>();
    });

    test('hapus dompet tanpa transaksi tidak mengubah saldo lain', () async {
      final c = DompetController();
      Get.put<DompetController>(c);
      await c.muat();
      await c.simpan(nama: 'BCA', saldoAwal: 100000);
      final bca = c.ringkas.baris.firstWhere((b) => b.nama == 'BCA');
      final totalSebelum = c.ringkas.totalSaldo;

      expect(await c.hapus(bca.id), isTrue);

      expect(c.ringkas.jumlah, 1);
      expect(c.ringkas.totalSaldo, totalSebelum - 100000);

      c.onClose();
      Get.delete<DompetController>();
    });

    test('undo tanpa hapus sebelumnya -> false', () async {
      final c = DompetController();
      Get.put<DompetController>(c);
      await c.muat();

      expect(await c.undoHapus(), isFalse);

      c.onClose();
      Get.delete<DompetController>();
    });

    test('ringkasan L13 ikut sinkron setelah CRUD dompet', () async {
      final profil = ProfilController();
      Get.put<ProfilController>(profil);
      await profil.muat();
      expect(profil.jumlahDompet.value, 0);

      final c = DompetController();
      Get.put<DompetController>(c);
      await c.muat();
      await c.simpan(nama: 'BCA', saldoAwal: 400000);

      expect(
        Get.find<ProfilController>().jumlahDompet.value,
        2,
        reason: 'Dompet Utama + BCA',
      );
      expect(Get.find<ProfilController>().totalDompet.value, 400000);

      c.onClose();
      Get.delete<DompetController>();
      profil.onClose();
      Get.delete<ProfilController>();
    });
  });

group('state L14', () {
    testWidgets('loading: skeleton, lalu isi', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaDompetLangsung(tester);

      final c = Get.find<DompetController>();
      c.status.value = PageStatus.loading;
      await tester.pump();

      expect(find.byType(SkeletonBox), findsWidgets);
      expect(find.byKey(const Key('daftar-dompet')), findsNothing);

      c.status.value = PageStatus.siap;
      await tester.pump();

      expect(find.byType(SkeletonBox), findsNothing);
      expect(find.byKey(const Key('daftar-dompet')), findsOneWidget);
    });

    testWidgets('kosong: tombol Buat Dompet Utama', (tester) async {
      await helper.userDao.tutupSesi();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaDompetLangsung(tester);

      expect(find.text('Belum ada dompet'), findsOneWidget);
      expect(find.text('Buat Dompet Utama'), findsOneWidget);
    });

    testWidgets('error: DB tak terdaftar + Coba lagi', (tester) async {
      Get.delete<DbHelper>();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaDompetLangsung(tester);

      expect(find.text('Data belum bisa dimuat'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
    });

    testWidgets('offline: strip di bawah header L14', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaDompetLangsung(tester);

      final strip = find.descendant(
        of: find.byType(DompetView),
        matching: find.byType(OfflineStrip),
      );
      expect(strip, findsNothing);

      Get.find<ConnectivityController>().offline.value = true;
      await tester.pump();

      expect(strip, findsOneWidget);
    });

    testWidgets('tanpa bottom nav + affordance back', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaDompetLangsung(tester);

      expect(find.byType(MonevaBottomNav), findsNothing,
          reason: 'L14 stack screen, tanpa bottom nav');
      expect(find.byType(BackButton), findsOneWidget);
    });
  });

  group('tampilan L14', () {
    testWidgets('kartu ringkasan + daftar dompet + badge Aktif', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaDompet(tester);

      // Butir 2: kartu ringkasan.
      expect(find.text('Total semua dompet'), findsOneWidget);
      expect(find.text('Rp 1.575.000'), findsOneWidget);
      expect(find.text('2 dompet aktif'), findsOneWidget);

      // Butir 3: daftar dompet, default di baris pertama + badge "Aktif".
      expect(find.text('Dompet Utama'), findsOneWidget);
      expect(find.text('GoPay'), findsOneWidget);
      expect(find.text('Aktif'), findsOneWidget);
      expect(find.text('Rp 1.400.000'), findsOneWidget);
      expect(find.text('Rp 175.000'), findsOneWidget);
      expect(find.text('2 transaksi'), findsOneWidget);
      expect(find.text('1 transaksi'), findsOneWidget);
      expect(find.text('Saldo awal Rp 250.000'), findsOneWidget);
    });

    testWidgets('sheet tambah: validasi nama kosong, lalu simpan',
        (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaDompet(tester);

      await tester.tap(find.byKey(const Key('tombol-tambah-dompet')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

// Judul sheet + tombol (label tombol sama-sama "Tambah Dompet").
      expect(
        find.widgetWithText(AppButton, 'Tambah Dompet'),
        findsOneWidget,
      );
      expect(find.text('Saldo awal'), findsOneWidget);

      // Simpan tanpa nama -> error inline.
      await tester.tap(find.byKey(const Key('tombol-simpan-dompet')));
      await tester.pump();
      expect(find.text('Nama dompet wajib diisi'), findsOneWidget);

      // Isi nama + saldo, jadi default sekalian.
      await tester.enterText(
        find.byKey(const Key('field-nama-dompet')),
        'BCA',
      );
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('field-saldo-awal')),
        '800000',
      );
      await tester.pump();
      expect(find.text('800.000'), findsOneWidget);

      await tester.tap(find.byKey(const Key('tombol-simpan-dompet')));
      await tester.pump();
      await _tungguMuat(tester);
      await _tutupToast(tester);

final c = Get.find<DompetController>();
      expect(c.ringkas.jumlah, 3);
      expect(c.ringkas.defaultDompet!.nama, 'Dompet Utama',
          reason: 'sheet tambah tidak otomatis jadikan default');
      expect(
        c.ringkas.baris.any((b) => b.nama == 'BCA' && b.saldoAwal == 800000),
        isTrue,
      );
      expect(find.text('Rp 800.000'), findsOneWidget);
    });

    testWidgets('sheet edit: ubah nama + saldo awal', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaDompet(tester);

      // Tap baris GoPay -> sheet edit.
      await tester.tap(find.text('GoPay'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Ubah Dompet'), findsOneWidget);
      expect(find.text('Jadikan default'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('field-nama-dompet')),
        'GoPay Saldo',
      );
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('field-saldo-awal')),
        '500000',
      );
      await tester.pump();

      await tester.tap(find.byKey(const Key('tombol-simpan-dompet')));
      await tester.pump();
      await _tungguMuat(tester);
      await _tutupToast(tester);

      final c = Get.find<DompetController>();
      final gopay = c.ringkas.baris.firstWhere((b) => b.nama == 'GoPay Saldo');
      expect(gopay.saldoAwal, 500000);
      expect(gopay.saldo, 425000, reason: '500.000 - 75.000 keluar');
    });

    testWidgets('sheet edit: jadikan dompet lain default', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaDompet(tester);

      await tester.tap(find.text('GoPay'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.byKey(const Key('switch-default')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('tombol-simpan-dompet')));
      await tester.pump();
      await _tungguMuat(tester);
      await _tutupToast(tester);

      final c = Get.find<DompetController>();
      expect(c.ringkas.defaultDompet!.nama, 'GoPay');
      expect(c.ringkas.baris.first.nama, 'GoPay');
    });

    testWidgets('satu dompet: tombol hapus nonaktif + alasan', (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaDompet(tester);

      expect(find.text('Dompet Utama'), findsOneWidget);

      await tester.tap(find.text('Dompet Utama'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Dompet utama tidak bisa dihapus'), findsOneWidget);
      final tombolHapus = tester.widget<AppButton>(
        find.widgetWithText(AppButton, 'Hapus Dompet'),
      );
      expect(tombolHapus.onPressed, isNull, reason: 'hapus mati');
    });

    testWidgets('hapus dompet tanpa transaksi: dialog + kartu hilang',
        (tester) async {
      final c = DompetController();
      Get.put<DompetController>(c);
      await c.muat();
      await c.simpan(nama: 'BCA', saldoAwal: 100000);

      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaDompet(tester);

      await tester.tap(find.text('BCA'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text('Hapus Dompet'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Hapus dompet?'), findsOneWidget);
      expect(
        find.text('Dompet BCA akan dihapus. Transaksi kamu tetap aman.'),
        findsOneWidget,
      );

await tester.tap(find.text('Batal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      // Sheet tetap terbuka (batal = batal hapus), baris BCA masih di daftar.
      expect(_barisDiDaftar('BCA'), findsOneWidget);

      // Ulangi, konfirmasi hapus.
      await tester.tap(find.text('Hapus Dompet'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      // Dialog konfirmasi juga tombol "Hapus" - ketuk yang di dalam dialog.
      await tester.tap(
        find.descendant(of: find.byType(Dialog), matching: find.text('Hapus')),
      );
      await tester.pump();
      await _tungguMuat(tester);
      await _tutupToast(tester);

expect(Get.find<DompetController>().ringkas.jumlah, 1);
      expect(_barisDiDaftar('BCA'), findsNothing);
      expect(find.text('Dompet utama tidak bisa dihapus'), findsNothing);
    });

    testWidgets('hapus dompet bertransaksi: dialog jelas soal pemindahan',
        (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaDompet(tester);

      await tester.tap(find.text('GoPay'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text('Hapus Dompet'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Dompet masih dipakai?'), findsOneWidget);
      expect(
        find.text(
          'Dompet ini punya 1 transaksi. '
          'Transaksinya dipindah ke Dompet Utama sebelum dihapus?',
        ),
        findsOneWidget,
      );
    });

    testWidgets('alur L13 -> L14 -> back', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabProfil(tester);

      expect(find.text('2 dompet aktif'), findsOneWidget);

      await tester.tap(find.text('Kelola Dompet'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(DompetView), findsOneWidget);
      expect(find.text('Total semua dompet'), findsOneWidget);

      final kembali = await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(kembali, isTrue);
      expect(find.byType(DompetView), findsNothing);
      expect(find.text('Pengaturan'), findsOneWidget);
    });
  });
}
