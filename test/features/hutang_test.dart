// T15 - L16 Hutang Piutang:
// - sisa = nominal - dibayar; kartu ringkasan = total sisa tab aktif
// - tab "Harus Terima" (piutang, default) / "Harus Bayar" (hutang)
// - chip jatuh tempo: <=3 hari `warning`, lewat / hari ini `danger`,
//   lebih jauh netral (DESIGN L16 butir 4)
// - status 'berjalan' | 'lunas'; tandai lunas = dialog -> pindah ke riwayat
// - CRUD: tambah / edit / hapus (hapus lewat dialog)
// - lazy: kartu hutang L08 (T08) ikut sinkron setiap mutasi
// - validasi: nama pihak wajib, nominal > 0, jatuh tempo wajib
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
import 'package:moneva/core/utils/validasi.dart';
import 'package:moneva/core/widgets/main_bottom_nav.dart';
import 'package:moneva/core/widgets/offline_strip.dart';
import 'package:moneva/core/widgets/skeleton.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/home/home_controller.dart';
import 'package:moneva/features/home/home_view.dart';
import 'package:moneva/features/hutang/hutang_controller.dart';
import 'package:moneva/features/hutang/hutang_model.dart';
import 'package:moneva/features/hutang/hutang_view.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late DbHelper helper;

String dua(int n) => n.toString().padLeft(2, '0');

/// Tanggal relatif ke hari ini, format kolom tanggal_jatuh_tempo ('YYYY-MM-DD').
String tgl(int hariDariSekarang) {
  final t = DateTime.now().add(Duration(days: hariDariSekarang));
  return '${t.year}-${dua(t.month)}-${dua(t.day)}';
}

Future<int> _userIdSesi() async =>
    (await helper.userDao.sesiAktif())!['id']! as int;

Future<int> _buat({
  required String arah,
  required String nama,
  required double nominal,
  String? jatuhTempo,
  double dibayar = 0,
  String status = statusBerjalan,
}) async {
  return helper.hutangPiutangDao.insert({
    'user_id': await _userIdSesi(),
    'arah': arah,
    'nama_pihak': nama,
    'nominal': nominal,
    'dibayar': dibayar,
    'tanggal_jatuh_tempo': jatuhTempo,
    'status': status,
  });
}

/// Data contoh: piutang (telat 2 hari, aman 10 hari, aman 2 hari) + hutang
/// (aman 7 hari, lunas). Satu transaksi supaya L08 tidak kosong.
Future<void> _isiDataContoh() async {
  await helper.transaksiDao.insert({
    'user_id': await _userIdSesi(),
    'kategori_id': 1,
    'dompet_id': null,
    'jenis': 'masuk',
    'nominal': 1500000,
    'deskripsi': 'kiriman bulanan',
    'tanggal': '${DateTime.now().year}-${dua(DateTime.now().month)}-'
        '${dua(DateTime.now().day)}T08:00:00',
    'sumber_prediksi': 'manual',
    'confidence': null,
  });

  await _buat(
    arah: arahPiutang,
    nama: 'Rani',
    nominal: 500000,
    jatuhTempo: tgl(-2),
  );
  await _buat(
    arah: arahPiutang,
    nama: 'Dimas',
    nominal: 250000,
    jatuhTempo: tgl(10),
  );
  await _buat(
    arah: arahPiutang,
    nama: 'Salsa',
    nominal: 75000,
    jatuhTempo: tgl(2),
  );
  await _buat(
    arah: arahHutang,
    nama: 'Bram',
    nominal: 300000,
    jatuhTempo: tgl(7),
  );
  await _buat(
    arah: arahHutang,
    nama: 'Tika',
    nominal: 100000,
    jatuhTempo: tgl(-30),
    status: statusLunas,
    dibayar: 100000,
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

Future<void> _bukaLangsung(WidgetTester tester) async {
  Get.toNamed<void>(AppRoutes.hutang);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump();
}

/// Tutup snackbar toast sebelum tes selesai.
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
    // Di app nyata didaftarkan AppBinding (permanent); unit test tidak punya
    // GetMaterialApp jadi daftar manual.
    Get.put<BadgeBellController>(BadgeBellController());
    await helper.userDao.tamu();
  });

  tearDown(() async {
    await helper.close();
    Get.reset();
  });

  group('model L16', () {
    test('sisa = nominal - dibayar, minimal 0', () {
      const penuh = BarisHutang(
        id: 1,
        arah: arahPiutang,
        namaPihak: 'Rani',
        nominal: 500000,
        dibayar: 0,
        tanggalJatuhTempo: '2026-10-10',
        status: statusBerjalan,
      );
      const sebagian = BarisHutang(
        id: 2,
        arah: arahHutang,
        namaPihak: 'Bram',
        nominal: 300000,
        dibayar: 120000,
        tanggalJatuhTempo: '2026-10-10',
        status: statusBerjalan,
      );
      const lebih = BarisHutang(
        id: 3,
        arah: arahHutang,
        namaPihak: 'Over',
        nominal: 100000,
        dibayar: 150000,
        tanggalJatuhTempo: '2026-10-10',
        status: statusBerjalan,
      );

      expect(penuh.sisa, 500000);
      expect(sebagian.sisa, 180000);
      expect(lebih.sisa, 0, reason: 'sisa tidak boleh minus');
      expect(penuh.sudahLunas, isFalse);
      expect(sebagian.adalahPiutang, isFalse);
    });

    test('hariSisa dihitung dari tengah malam, bukan jam', () {
      BarisHutang dengan(int hari) => BarisHutang(
            id: 1,
            arah: arahPiutang,
            namaPihak: 'Rani',
            nominal: 100000,
            dibayar: 0,
            tanggalJatuhTempo:
                DateTime(2026, 10, hari).toIso8601String().substring(0, 10),
            status: statusBerjalan,
          );

      // Satu helper per tanggal jatuh tempo, satu jam acuan tetap.
      final tgl10 = dengan(10);
      expect(tgl10.hariSisa(sekarang: DateTime(2026, 10, 8, 23, 59)), 2);
      expect(tgl10.hariSisa(sekarang: DateTime(2026, 10, 9)), 1);
      expect(tgl10.hariSisa(sekarang: DateTime(2026, 10, 10)), 0);
      expect(tgl10.hariSisa(sekarang: DateTime(2026, 10, 12)), -2);
      expect(tgl10.hariSisa(sekarang: DateTime(2026, 10, 1)), 9);
    });

    test('hariSisa null kalau tanggal tidak ada / rusak', () {
      const kosong = BarisHutang(
        id: 1,
        arah: arahPiutang,
        namaPihak: 'X',
        nominal: 1,
        dibayar: 0,
        tanggalJatuhTempo: null,
        status: statusBerjalan,
      );
      const rusak = BarisHutang(
        id: 2,
        arah: arahPiutang,
        namaPihak: 'Y',
        nominal: 1,
        dibayar: 0,
        tanggalJatuhTempo: 'bukan tanggal',
        status: statusBerjalan,
      );

      expect(kosong.hariSisa(), isNull);
      expect(rusak.hariSisa(), isNull);
      expect(kosong.chipJatuhTempo().label, 'Tanpa batas waktu');
      expect(kosong.chipJatuhTempo().tone, ChipNada.netral);
    });

    test('chip jatuh tempo per tone (DESIGN L16 butir 4)', () {
      BarisHutang dengan(int hari) => BarisHutang(
            id: 1,
            arah: arahPiutang,
            namaPihak: 'Rani',
            nominal: 100000,
            dibayar: 0,
            tanggalJatuhTempo: '2026-10-10',
            status: statusBerjalan,
          );

      expect(
        dengan(-2).chipJatuhTempo(sekarang: DateTime(2026, 10, 12)),
        const ChipJatuhTempo(label: 'Terlambat 2 hari', tone: ChipNada.danger),
      );
      expect(
        dengan(-1).chipJatuhTempo(sekarang: DateTime(2026, 10, 11)).label,
        'Terlambat 1 hari',
      );
      expect(
        dengan(0).chipJatuhTempo(sekarang: DateTime(2026, 10, 10)),
        const ChipJatuhTempo(
          label: 'Jatuh tempo hari ini',
          tone: ChipNada.danger,
        ),
      );
      expect(
        dengan(1).chipJatuhTempo(sekarang: DateTime(2026, 10, 9)),
        const ChipJatuhTempo(
          label: 'Jatuh tempo 1 hari lagi',
          tone: ChipNada.warning,
        ),
      );
      expect(
        dengan(3).chipJatuhTempo(sekarang: DateTime(2026, 10, 7)).tone,
        ChipNada.warning,
        reason: 'tepat 3 hari masih warning',
      );

      final jauh = dengan(10).chipJatuhTempo(sekarang: DateTime(2026, 9, 30));
      expect(jauh.tone, ChipNada.netral);
      expect(jauh.label, contains('2026'));
    });

    test('urutBaris: terlambat dulu, lunas paling akhir', () {
      final hasil = urutBaris([
        const BarisHutang(
          id: 1,
          arah: arahPiutang,
          namaPihak: 'Aman',
          nominal: 100000,
          dibayar: 0,
          tanggalJatuhTempo: '2026-10-20',
          status: statusBerjalan,
        ),
        const BarisHutang(
          id: 2,
          arah: arahPiutang,
          namaPihak: 'Telat',
          nominal: 100000,
          dibayar: 0,
          tanggalJatuhTempo: '2026-10-01',
          status: statusBerjalan,
        ),
        const BarisHutang(
          id: 3,
          arah: arahPiutang,
          namaPihak: 'Lunas',
          nominal: 100000,
          dibayar: 100000,
          tanggalJatuhTempo: '2026-10-01',
          status: statusLunas,
        ),
      ], sekarang: DateTime(2026, 10, 10));

      expect(hasil.map((b) => b.id), [2, 1, 3]);
    });

    test('hitungHutang: total sisa + hitungan berjalan/lunas', () {
      final hasil = hitungHutang(
        berjalan: [
          {'nominal': 500000, 'dibayar': 0},
          {'nominal': 300000, 'dibayar': 100000},
        ],
        lunas: [
          {'nominal': 100000, 'dibayar': 100000},
        ],
      );

      expect(hasil.totalSisa, 700000);
      expect(hasil.belumLunas, 2);
      expect(hasil.sudahLunas, 1);
      expect(hasil.kosong, isFalse);
      expect(hitungHutang(berjalan: const [], lunas: const []).kosong, isTrue);
    });

    test('validasi: nama wajib, nominal > 0, jatuh tempo wajib', () {
      final jatuh = DateTime(2026, 10, 10);

      expect(
        validasiHutang(nama: '  ', nominal: 1000, jatuhTempo: jatuh),
        'Nama pihak wajib diisi',
      );
      expect(
        validasiHutang(nama: 'Rani', nominal: 0, jatuhTempo: jatuh),
        'Nominal harus lebih dari 0',
      );
      expect(
        validasiHutang(nama: 'Rani', nominal: -5, jatuhTempo: jatuh),
        'Nominal harus lebih dari 0',
      );
      expect(
        validasiHutang(nama: 'Rani', nominal: 1000, jatuhTempo: null),
        'Tanggal jatuh tempo wajib diisi',
      );
      expect(
        validasiHutang(nama: 'Rani', nominal: 1000, jatuhTempo: jatuh),
        isNull,
      );
    });

    test('T19: nama pihak maks 20 karakter (termasuk batasnya)', () {
      final jatuh = DateTime(2026, 10, 10);

      expect(validasiHutang(nama: 'a' * 20, nominal: 1000, jatuhTempo: jatuh),
          isNull, reason: 'tepat 20 sah');
      expect(
        validasiHutang(nama: 'a' * 21, nominal: 1000, jatuhTempo: jatuh),
        'Nama pihak maksimal 20 karakter',
      );
    });

    test('T19: nominal batas atas 2 miliar (termasuk batasnya)', () {
      final jatuh = DateTime(2026, 10, 10);

      expect(validasiHutang(nama: 'Rani', nominal: kMaksNominal, jatuhTempo: jatuh),
          isNull, reason: 'tepat 2 miliar sah');
      expect(
        validasiHutang(
          nama: 'Rani',
          nominal: kMaksNominal + 1,
          jatuhTempo: jatuh,
        ),
        'Nominal maksimal Rp 2 miliar',
      );
    });

    test('T19: jatuh tempo boleh di masa depan (rencana, bukan kejadian)', () {
      expect(
        validasiHutang(
          nama: 'Rani',
          nominal: 1000,
          jatuhTempo: DateTime(2030, 1, 1),
        ),
        isNull,
        reason: 'jatuh tempo memang rencana di masa depan',
      );
    });
  });

  group('DAO hutang piutang', () {
    test('tandaiLunas set status + dibayar = nominal', () async {
      final id = await _buat(
        arah: arahPiutang,
        nama: 'Rani',
        nominal: 500000,
        jatuhTempo: tgl(5),
        dibayar: 100000,
      );

      expect(await helper.hutangPiutangDao.tandaiLunas(id), isTrue);

      final row = await helper.hutangPiutangDao.byId(id);
      expect(row!['status'], statusLunas);
      expect(row['dibayar'], 500000, reason: 'lunas penuh, sisa 0');
      expect(await helper.hutangPiutangDao.tandaiLunas(9999), isFalse);
    });

    test('totalSisaPerArah hanya baris berjalan', () async {
      await _buat(
        arah: arahPiutang,
        nama: 'A',
        nominal: 500000,
        jatuhTempo: tgl(5),
      );
      await _buat(
        arah: arahPiutang,
        nama: 'B',
        nominal: 300000,
        jatuhTempo: tgl(5),
        dibayar: 100000,
      );
      await _buat(
        arah: arahPiutang,
        nama: 'Lunas',
        nominal: 900000,
        jatuhTempo: tgl(5),
        status: statusLunas,
        dibayar: 900000,
      );
      await _buat(
        arah: arahHutang,
        nama: 'D',
        nominal: 120000,
        jatuhTempo: tgl(3),
      );

      final total =
          await helper.hutangPiutangDao.totalSisaPerArah(await _userIdSesi());

      expect(total[arahPiutang], 700000, reason: 'lunas tidak ikut');
      expect(total[arahHutang], 120000);

      final jumlah =
          await helper.hutangPiutangDao.jumlahBerjalanPerArah(await _userIdSesi());
      expect(jumlah[arahPiutang], 2);
      expect(jumlah[arahHutang], 1);
    });

    test('byArah pisah piutang vs hutang, byUser ambil semua', () async {
      final userId = await _userIdSesi();
      await _buat(
        arah: arahPiutang,
        nama: 'P1',
        nominal: 1000,
        jatuhTempo: tgl(5),
      );
      await _buat(
        arah: arahHutang,
        nama: 'H1',
        nominal: 2000,
        jatuhTempo: tgl(5),
      );
      await _buat(
        arah: arahHutang,
        nama: 'H2 lunas',
        nominal: 3000,
        jatuhTempo: tgl(5),
        status: statusLunas,
        dibayar: 3000,
      );

      expect(
        await helper.hutangPiutangDao.byArah(userId, arahPiutang),
        hasLength(1),
      );
      expect(
        await helper.hutangPiutangDao.byArah(userId, arahHutang),
        hasLength(1),
        reason: 'hanya status berjalan',
      );
      expect(
        await helper.hutangPiutangDao.byArah(
          userId,
          arahHutang,
          hanyaBerjalan: false,
        ),
        hasLength(2),
      );
      expect(await helper.hutangPiutangDao.byUser(userId), hasLength(3));
    });

    test('bukaLagi kembalikan status + dibayar', () async {
      final id = await _buat(
        arah: arahHutang,
        nama: 'Bram',
        nominal: 300000,
        jatuhTempo: tgl(5),
        status: statusLunas,
        dibayar: 300000,
      );

      // Defaults: status kembali berjalan + dibayar di-nolkan (bukan utuh
      // nilai nominal yang tertulis waktu tandai lunas).
      await helper.hutangPiutangDao.bukaLagi(id);
      final row = await helper.hutangPiutangDao.byId(id);
      expect(row!['status'], statusBerjalan);
      expect(row['dibayar'], 0, reason: 'sisa balik utuh setelah dibuka lagi');

      await helper.hutangPiutangDao.bukaLagi(id, dibayar: 150000);
      expect((await helper.hutangPiutangDao.byId(id))!['dibayar'], 150000);
    });
  });

  group('controller L16', () {
    test('muat: tab default Harus Terima, hanya piutang', () async {
      await _isiDataContoh();
      final c = HutangController();
      Get.put<HutangController>(c);

      await c.muat();

      expect(c.status.value, PageStatus.siap);
      expect(c.arahAktif, arahPiutang, reason: 'DESIGN L16 butir 2');
      expect(c.labelTabAktif, 'Harus Terima');
      expect(c.daftar, hasLength(3), reason: '3 piutang berjalan');
      expect(c.daftar.map((b) => b.namaPihak), ['Rani', 'Salsa', 'Dimas'],
          reason: 'telat dulu, lalu jatuh tempo terdekat');
      expect(c.ringkas.totalSisa, 825000);
      expect(c.ringkas.belumLunas, 3);
      expect(c.ringkas.sudahLunas, 0);

      c.onClose();
      Get.delete<HutangController>();
    });

    test('pindah tab Harus Bayar: ringkasan + riwayat ikut', () async {
      await _isiDataContoh();
      final c = HutangController();
      Get.put<HutangController>(c);
      await c.muat();

      await c.pilihArah(arahHutang);

      expect(c.arahAktif, arahHutang);
      expect(c.labelTabAktif, 'Harus Bayar');
      expect(c.daftar.map((b) => b.namaPihak), ['Bram']);
      expect(c.ringkas.totalSisa, 300000);
      expect(c.ringkas.belumLunas, 1);
      expect(c.ringkas.sudahLunas, 1, reason: 'Tika sudah lunas');
      expect(c.riwayatLunas.map((b) => b.namaPihak), ['Tika']);

      // Tab yang sama = no-op.
      await c.pilihArah(arahHutang);
      expect(c.arahAktif, arahHutang);

      c.onClose();
      Get.delete<HutangController>();
    });

    test('tanpa data -> state kosong; tanpa sesi -> state kosong', () async {
      final c = HutangController();
      Get.put<HutangController>(c);
      await c.muat();
      expect(c.status.value, PageStatus.kosong);
      c.onClose();
      Get.delete<HutangController>();

      await helper.userDao.tutupSesi();
      final c2 = HutangController();
      Get.put<HutangController>(c2);
      await c2.muat();
      expect(c2.status.value, PageStatus.kosong);
      c2.onClose();
      Get.delete<HutangController>();
    });

    test('simpan: tambah -> edit -> hapus', () async {
      final c = HutangController();
      Get.put<HutangController>(c);
      await c.muat();
      final jatuh = DateTime.now().add(const Duration(days: 5));

      expect(
        await c.simpan(
          arah: arahPiutang,
          nama: 'Rani',
          nominal: 500000,
          jatuhTempo: jatuh,
        ),
        isTrue,
      );
      expect(c.daftar, hasLength(1));
      expect(c.ringkas.totalSisa, 500000);

      final baris = c.daftar.first;
      expect(
        await c.simpan(
          id: baris.id,
          arah: arahPiutang,
          nama: 'Rani Akmal',
          nominal: 800000,
          jatuhTempo: jatuh,
        ),
        isTrue,
      );
      expect(c.daftar.first.namaPihak, 'Rani Akmal');
      expect(c.ringkas.totalSisa, 800000);

      // Kolom tanggal disimpan sebagai tanggal saja (tanpa jam).
      final row = await helper.hutangPiutangDao.byId(baris.id);
      expect(row!['tanggal_jatuh_tempo'], tgl(5));

      expect(await c.hapus(baris.id), isTrue);
      expect(c.daftar, isEmpty);
      expect(c.status.value, PageStatus.kosong);

      c.onClose();
      Get.delete<HutangController>();
    });

    test('edit boleh ganti arah, tab ikut pindah', () async {
      await _isiDataContoh();
      final c = HutangController();
      Get.put<HutangController>(c);
      await c.muat();
      expect(c.arahAktif, arahPiutang);

      final rani = c.daftar.first;
      await c.simpan(
        id: rani.id,
        arah: arahHutang,
        nama: 'Rani',
        nominal: rani.nominal,
        jatuhTempo: DateTime.now().subtract(const Duration(days: 2)),
      );

      expect(c.arahAktif, arahHutang, reason: 'user lihat hasil editnya');
      expect(c.daftar.map((b) => b.namaPihak), contains('Rani'));

      c.onClose();
      Get.delete<HutangController>();
    });

    test('validasi controller ditolak tanpa menulis DB', () async {
      final c = HutangController();
      Get.put<HutangController>(c);
      await c.muat();
      final jatuh = DateTime.now().add(const Duration(days: 5));

      expect(
        await c.simpan(
          arah: arahPiutang,
          nama: '',
          nominal: 1000,
          jatuhTempo: jatuh,
        ),
        isFalse,
      );
      expect(c.pesanValidasi, 'Nama pihak wajib diisi');

      expect(
        await c.simpan(
          arah: arahPiutang,
          nama: 'Rani',
          nominal: 0,
          jatuhTempo: jatuh,
        ),
        isFalse,
      );
      expect(c.pesanValidasi, contains('lebih dari 0'));

      expect(
        await c.simpan(
          arah: arahPiutang,
          nama: 'Rani',
          nominal: 1000,
          jatuhTempo: null,
        ),
        isFalse,
      );
      expect(c.pesanValidasi, contains('jatuh tempo'));

      expect(c.daftar, isEmpty);
      expect(await helper.hutangPiutangDao.byUser(await _userIdSesi()), isEmpty);

      c.onClose();
      Get.delete<HutangController>();
    });

    test('tandai lunas: item pindah ke riwayat, ringkasan ikut', () async {
      await _isiDataContoh();
      final c = HutangController();
      Get.put<HutangController>(c);
      await c.muat();
      expect(c.ringkas.totalSisa, 825000);

      final rani = c.daftar.firstWhere((b) => b.namaPihak == 'Rani');
      expect(await c.tandaiLunas(rani.id), isTrue);

      expect(c.daftar.map((b) => b.namaPihak), ['Salsa', 'Dimas']);
      expect(c.ringkas.totalSisa, 325000);
      expect(c.ringkas.belumLunas, 2);
      expect(c.ringkas.sudahLunas, 1);

      // Buka lagi -> balik ke daftar berjalan.
      await c.bukaLagi(rani.id);
      expect(c.daftar.map((b) => b.namaPihak), ['Rani', 'Salsa', 'Dimas'],
          reason: 'Rani masih paling mendesak (telat)');
      expect(c.ringkas.totalSisa, 825000);
      expect(c.ringkas.sudahLunas, 0);

      c.onClose();
      Get.delete<HutangController>();
    });

    test('tandai lunas baris tidak ada -> false', () async {
      final c = HutangController();
      Get.put<HutangController>(c);
      await c.muat();

      expect(await c.tandaiLunas(9999), isFalse);

      c.onClose();
      Get.delete<HutangController>();
    });

    test('mutasi menyinkronkan kartu hutang L08 (lazy)', () async {
      await _isiDataContoh();
      final beranda = HomeController();
      Get.put<HomeController>(beranda);
      await beranda.muat();

      expect(beranda.harusTerima, 825000);
      expect(beranda.harusBayar, 300000, reason: 'Tika lunas tidak ikut');

      final c = HutangController();
      Get.put<HutangController>(c);
      await c.muat();

      // Tambah piutang dari L16 -> kartu L08 ikut naik.
      await c.simpan(
        arah: arahPiutang,
        nama: 'Bayu',
        nominal: 175000,
        jatuhTempo: DateTime.now().add(const Duration(days: 9)),
      );
      expect(Get.find<HomeController>().harusTerima, 1000000);

      // Tandai lunas dari L16 -> kartu L08 ikut turun.
      final rani = c.daftar.firstWhere((b) => b.namaPihak == 'Rani');
      await c.tandaiLunas(rani.id);
      expect(Get.find<HomeController>().harusTerima, 500000);

      // Hapus dari L16 -> kartu L08 ikut turun lagi.
      final salsa = c.daftar.firstWhere((b) => b.namaPihak == 'Salsa');
      await c.hapus(salsa.id);
      expect(Get.find<HomeController>().harusTerima, 425000);

      c.onClose();
      Get.delete<HutangController>();
      beranda.onClose();
      Get.delete<HomeController>();
    });
  });

  group('state L16', () {
    testWidgets('loading skeleton, lalu isi', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      final c = Get.find<HutangController>();
      c.status.value = PageStatus.loading;
      await tester.pump();

      expect(find.byType(SkeletonBox), findsWidgets);
      expect(find.byKey(const Key('daftar-hutang')), findsNothing);

      c.status.value = PageStatus.siap;
      await tester.pump();

      expect(find.byType(SkeletonBox), findsNothing);
      expect(find.byKey(const Key('daftar-hutang')), findsOneWidget);
    });

    testWidgets('kosong per tab: piutang vs hutang', (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      expect(find.text('Belum ada piutang'), findsOneWidget);
      expect(find.text('Belum ada hutang'), findsNothing);

      await tester.tap(find.text('Harus Bayar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(find.text('Belum ada hutang'), findsOneWidget);
      expect(find.text('Tambah'), findsOneWidget);
    });

    testWidgets('error: DB tak terdaftar + Coba lagi', (tester) async {
      Get.delete<DbHelper>();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      expect(find.text('Data belum bisa dimuat'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
    });

    testWidgets('offline: strip di bawah header L16', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      final strip = find.descendant(
        of: find.byType(HutangView),
        matching: find.byType(OfflineStrip),
      );
      expect(strip, findsNothing);

      Get.find<ConnectivityController>().offline.value = true;
      await tester.pump();

      expect(strip, findsOneWidget);
    });

    testWidgets('stack tanpa bottom nav + back', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      expect(find.byType(HutangView), findsOneWidget);
      expect(find.byType(MonevaBottomNav), findsNothing);
      expect(find.byType(BackButton), findsOneWidget);

      final kembali = await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(kembali, isTrue);
      expect(find.byType(HutangView), findsNothing);
    });
  });

  group('tampilan L16', () {
    testWidgets('segmented + kartu ringkasan + daftar', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      // Butir 2: segmented control.
      expect(find.text('Harus Terima'), findsOneWidget);
      expect(find.text('Harus Bayar'), findsOneWidget);

      // Butir 3: kartu ringkasan.
      expect(find.text('Total harus terima'), findsOneWidget);
      expect(find.text('Rp 825.000'), findsOneWidget);
      expect(find.text('3 belum lunas'), findsOneWidget);

      // Butir 4: daftar + chip jatuh tempo per tone.
      expect(find.text('Rani'), findsOneWidget);
      expect(find.text('Dimas'), findsOneWidget);
      expect(find.text('Salsa'), findsOneWidget);
      expect(find.text('Terlambat 2 hari'), findsOneWidget);
      expect(find.text('Jatuh tempo 2 hari lagi'), findsOneWidget);
      expect(find.text('Rp 500.000'), findsOneWidget);
      expect(find.text('Rp 250.000'), findsOneWidget);
      expect(find.text('Tandai lunas'), findsNWidgets(3));
      expect(find.text('Belum ada yang dibayar'), findsNWidgets(3));

      // Yang telat paling atas.
      expect(
        tester.getTopLeft(find.text('Rani')).dy,
        lessThan(tester.getTopLeft(find.text('Dimas')).dy),
      );
    });

    testWidgets('tab Harus Bayar: tombol + riwayat lunas', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      await tester.tap(find.text('Harus Bayar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(find.text('Total harus bayar'), findsOneWidget);
      expect(find.text('1 belum lunas'), findsOneWidget);
      expect(find.text('Bram'), findsOneWidget);
      // Rp 300.000 muncul dua kali: total kartu ringkasan + nominal baris.
      expect(find.text('Rp 300.000'), findsNWidgets(2));

      // Chip riwayat lunas (butir 4).
      expect(find.byKey(const Key('chip-sudah-lunas')), findsOneWidget);
      expect(find.text('1 sudah lunas'), findsOneWidget);
      expect(find.text('Sudah lunas'), findsOneWidget);
      expect(find.text('Tika'), findsOneWidget);
      expect(find.text('Buka lagi'), findsOneWidget);
    });

    testWidgets('tandai lunas: dialog -> pindah riwayat + toast', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      final c = Get.find<HutangController>();
      final rani = c.daftar.firstWhere((b) => b.namaPihak == 'Rani');

      await tester.tap(find.byKey(Key('tandai-lunas-${rani.id}')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Dialog konfirmasi (bukan langsung hilang).
      expect(find.text('Tandai sudah lunas?'), findsOneWidget);
      expect(
        find.text('Rani - Rp 500.000 sudah lunas? Baris ini pindah ke riwayat.'),
        findsOneWidget,
      );
      expect(find.text('Rani'), findsOneWidget, reason: 'belum dihapus');

      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Tandai Lunas'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(c.daftar.map((b) => b.namaPihak), ['Salsa', 'Dimas']);
      expect(c.ringkas.totalSisa, 325000);
      expect(c.riwayatLunas.map((b) => b.namaPihak), ['Rani']);
      expect(find.byKey(const Key('chip-sudah-lunas')), findsOneWidget);
      expect(find.text('Rp 325.000'), findsOneWidget);
      expect(find.text('Ditandai lunas'), findsOneWidget);

      await _tutupToast(tester);
    });

    testWidgets('tandai lunas batal: baris tetap di daftar', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      final c = Get.find<HutangController>();
      final rani = c.daftar.firstWhere((b) => b.namaPihak == 'Rani');

      await tester.tap(find.byKey(Key('tandai-lunas-${rani.id}')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text('Batal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Tandai sudah lunas?'), findsNothing);
      expect(c.daftar, hasLength(3));
      expect(c.ringkas.totalSisa, 825000);
      expect(
        await helper.hutangPiutangDao
            .byArah(await _userIdSesi(), arahPiutang),
        hasLength(3),
      );
    });

    testWidgets('buka lagi dari riwayat: status kembali berjalan',
        (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      await tester.tap(find.text('Harus Bayar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      await tester.tap(find.text('Buka lagi'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Buka lagi jadi belum lunas?'), findsOneWidget);

      await tester.tap(
        find.descendant(of: find.byType(Dialog), matching: find.text('Buka Lagi')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      final c = Get.find<HutangController>();
      expect(c.daftar.map((b) => b.namaPihak), contains('Tika'));
      expect(c.ringkas.belumLunas, 2);
      expect(c.ringkas.totalSisa, 400000);
    });

    testWidgets('sheet tambah: validasi nama / nominal / jatuh tempo',
        (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      await tester.tap(find.byKey(const Key('tombol-tambah-hutang')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Tambah Hutang Piutang'), findsOneWidget);
      expect(find.text('Piutang'), findsOneWidget);
      expect(find.text('Hutang'), findsOneWidget);

      // Nama kosong -> error, tidak menyimpan apa pun.
      await tester.tap(find.byKey(const Key('tombol-simpan-hutang')));
      await tester.pump();
      expect(find.text('Nama pihak wajib diisi'), findsOneWidget);

      // Nama isi, nominal 0 -> error nominal.
      await tester.enterText(
        find.byKey(const Key('field-nama-pihak')),
        'Rani',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('tombol-simpan-hutang')));
      await tester.pump();
      expect(find.text('Nominal harus lebih dari 0'), findsOneWidget);

      // Nominal isi -> sukses.
      await tester.enterText(
        find.byKey(const Key('field-nominal-hutang')),
        '500000',
      );
      await tester.pump();
      expect(find.text('500.000'), findsOneWidget);

      await tester.tap(find.byKey(const Key('tombol-simpan-hutang')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();
      await _tutupToast(tester);

      final c = Get.find<HutangController>();
      expect(c.daftar, hasLength(1));
      expect(c.daftar.first.namaPihak, 'Rani');
      expect(c.ringkas.totalSisa, 500000);
      expect(find.text('1 belum lunas'), findsOneWidget);
    });

    testWidgets('sheet tambah: ganti jenis ke Hutang', (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      await tester.tap(find.byKey(const Key('tombol-tambah-hutang')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text('Hutang'));
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('field-nama-pihak')),
        'Bram',
      );
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('field-nominal-hutang')),
        '300000',
      );
      await tester.pump();

      await tester.tap(find.byKey(const Key('tombol-simpan-hutang')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();
      await _tutupToast(tester);

      // Controller pindah tab ke arah baris itu.
      final c = Get.find<HutangController>();
      expect(c.arahAktif, arahHutang);
      expect(c.daftar.first.namaPihak, 'Bram');
      expect(find.text('Total harus bayar'), findsOneWidget);
    });

    testWidgets('sheet edit: ubah nama + nominal, lalu hapus via dialog',
        (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaLangsung(tester);

      final c = Get.find<HutangController>();
      final rani = c.daftar.firstWhere((b) => b.namaPihak == 'Rani');

      await tester.tap(find.text('Rani'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Ubah Catatan'), findsOneWidget);
      expect(find.text('Hapus Catatan'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('field-nama-pihak')),
        'Rani Akmal',
      );
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('field-nominal-hutang')),
        '650000',
      );
      await tester.pump();

      await tester.tap(find.byKey(const Key('tombol-simpan-hutang')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();
      await _tutupToast(tester);

      final setelah = Get.find<HutangController>()
          .daftar
          .firstWhere((b) => b.id == rani.id);
      expect(setelah.namaPihak, 'Rani Akmal');
      expect(setelah.nominal, 650000);
      expect(Get.find<HutangController>().ringkas.totalSisa, 975000);

      // Hapus: buka sheet lagi -> dialog.
      await tester.tap(find.text('Rani Akmal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text('Hapus Catatan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Hapus catatan ini?'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(Get.find<HutangController>().daftar, hasLength(3));

      await tester.tap(find.text('Hapus Catatan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(
        find.descendant(of: find.byType(Dialog), matching: find.text('Hapus')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      final c2 = Get.find<HutangController>();
      expect(c2.daftar, hasLength(2));
      expect(c2.ringkas.totalSisa, 325000);
      expect(find.text('Dihapus'), findsOneWidget, reason: 'toast konfirmasi');

      await _tutupToast(tester);
    });

    testWidgets('kartu hutang L08 -> L16, dan mutasi L16 sinkron balik',
        (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);

      // Kartu hutang di L08 (butir 6) dengan angka T08.
      expect(find.text('Harus terima'), findsOneWidget);
      expect(find.text('Harus bayar'), findsOneWidget);
      expect(
        find.descendant(of: find.byType(HomeView), matching: find.text('Rp 825.000')),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(
          of: find.byType(HomeView),
          matching: find.text('Harus terima'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(find.byType(HutangView), findsOneWidget);
      expect(find.text('Rani'), findsOneWidget);

      // Tandai lunas di L16 -> kartu L08 ikut turun.
      final c = Get.find<HutangController>();
      final rani = c.daftar.firstWhere((b) => b.namaPihak == 'Rani');
      await tester.tap(find.byKey(Key('tandai-lunas-${rani.id}')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Tandai Lunas'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();
      await _tutupToast(tester);

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(
        find.descendant(of: find.byType(HomeView), matching: find.text('Rp 325.000')),
        findsOneWidget,
        reason: 'kartu L08 ikut sinkron, tidak perlu refresh manual',
      );
    });
  });
}
