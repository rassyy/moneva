// T16 - L18 Kelola Kategori:
// - daftar 9 kategori bawaan (is_bawaan = 1, tidak bisa diubah/dihapus) +
//   kategori custom user
// - batas 20 kategori custom (tombol + nonaktif + teks batas tercapai)
// - nama unik case-insensitive terhadap bawaan dan custom lain
// - kata kunci: pemecah koma + lowercase + trim + tanpa spasi ganda, maks 20,
//   tiap kata maks 20 karakter
// - peta kategori_id -> daftar kata hasil simpan diterima AiService/KeywordRule
//   (kontrak PRD bagian 8)
// - hide (is_hidden) untuk bawaan maupun custom; hapus custom tanpa transaksi
//   dihapus, yang sudah dipakai transaksi hanya disembunyikan + diberi tahu
// - 4 state (skeleton / kosong / error / offline) + alur L13 -> L18 -> back

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/ai/keyword_rule.dart';
import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/connectivity/connectivity_controller.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/state/page_state_controller.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/utils/ikon_kategori.dart';
import 'package:moneva/core/widgets/main_bottom_nav.dart';
import 'package:moneva/core/widgets/offline_strip.dart';
import 'package:moneva/core/widgets/skeleton.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/kategori/kategori_controller.dart';
import 'package:moneva/features/kategori/kategori_model.dart';
import 'package:moneva/features/kategori/kategori_view.dart';
import 'package:moneva/features/transaksi/tambah_transaksi_controller.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late DbHelper helper;

Future<int> _userIdSesi() async =>
    (await helper.userDao.sesiAktif())!['id']! as int;

/// Tambah kategori custom lewat DAO (setup data, bukan yang diuji).
Future<int> _kategori({
  required String nama,
  String warna = '#8B5CF6',
  String iconKey = 'hadiah',
  String kataKunci = '',
  bool isHidden = false,
}) async {
  return helper.kategoriDao.insert({
    'user_id': await _userIdSesi(),
    'nama': nama,
    'warna': warna,
    'icon_key': iconKey,
    'kata_kunci': kataKunci,
    'is_bawaan': 0,
    'is_hidden': isHidden ? 1 : 0,
  });
}

Future<void> _transaksi(int kategoriId) async {
  await helper.transaksiDao.insert({
    'user_id': await _userIdSesi(),
    'kategori_id': kategoriId,
    'dompet_id': null,
    'jenis': 'keluar',
    'nominal': 25000,
    'deskripsi': 'catatan',
    'tanggal': '2026-10-03T10:00:00',
    'sumber_prediksi': 'manual',
    'confidence': null,
  });
}

/// Isi 2 kategori custom: satu dengan 4 kata kunci (buat chip "+1"), satu
/// yang dipakai transaksi.
Future<void> _isiDataContoh() async {
  await _kategori(
    nama: 'Kopi',
    warna: '#F59E0B',
    iconKey: 'kopi',
    kataKunci: 'kopi, coffee,  espresso ,kopi kenangan',
  );
  final dipakai = await _kategori(
    nama: 'Skincare',
    warna: '#EC4899',
    iconKey: 'kosmetik',
    kataKunci: 'serum, toner',
  );
  await _transaksi(dipakai);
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

/// Masuk L18 lewat alur user asli: L13 -> "Kelola Kategori".
Future<void> _bukaKategori(WidgetTester tester) async {
  await _bukaTabProfil(tester);
  await tester.tap(find.text('Kelola Kategori'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Masuk L18 langsung lewat route.
Future<void> _bukaKategoriLangsung(WidgetTester tester) async {
  Get.toNamed<void>(AppRoutes.kelolaKategori);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump();
}

Finder _barisDiDaftar(String nama) => find.descendant(
      of: find.byKey(const Key('daftar-kategori')),
      matching: find.text(nama),
    );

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

  group('model L18', () {
    test('pecah kata kunci: koma + lowercase + trim + tanpa spasi ganda', () {
      expect(
        pecahKataKunci(' Grab,  gopay ,GOJEK '),
        ['grab', 'gopay', 'gojek'],
      );
      expect(pecahKataKunci(''), isEmpty);
      expect(pecahKataKunci(' , , '), isEmpty, reason: 'semuanya kosong');
      expect(
        pecahKataKunci('kopi,,  ,teh,'),
        ['kopi', 'teh'],
        reason: 'slot kosong dibuang',
      );
      expect(
        pecahKataKunci('Kopi,  kopi ,KOPI'),
        ['kopi'],
        reason: 'duplikat case-insensitive dibuang',
      );
      expect(
        pecahKataKunci('sopa  buntut,   kopi  luwak'),
        ['sopa buntut', 'kopi luwak'],
        reason: 'spasi beruntun jadi satu spasi',
      );
    });

    test('gabung kata kunci: urutan tetap, dipisah koma tanpa spasi', () {
      expect(gabungKataKunci(['kopi', 'teh']), 'kopi,teh');
      expect(gabungKataKunci([]), '');
    });

    test('rapikan kata kunci: lowercase + potong 20 karakter', () {
      expect(rapikanKataKunci('  KoPi  '), 'kopi');
      expect(rapikanKataKunci('a' * 25), 'a' * 20);
      expect(rapikanKataKunci('   '), isNull);
      expect(rapikanKataKunci('SOPA   BUNTUT'), 'sopa buntut');
    });

    test('validasi kata kunci: minimal 1, maksimal 20 kata', () {
      expect(validasiKataKunci([]), 'Minimal 1 kata kunci');
      expect(validasiKataKunci(['kopi']), isNull);
      expect(
        validasiKataKunci(List.filled(maksKataKunci, 'kopi')),
        isNull,
        reason: 'tepat 20 kata boleh',
      );
      expect(
        validasiKataKunci(List.filled(maksKataKunci + 1, 'kopi')),
        'Maksimal $maksKataKunci kata kunci',
      );
      expect(
        validasiKataKunci(['a' * (maksPanjangKataKunci + 1)]),
        contains('20 karakter'),
      );
    });

    test('validasi nama: wajib isi, maks 20 karakter', () {
      final namaDipakai = <String>{'kopi'};
      expect(
        validasiNamaKategori('   ', namaDipakai: namaDipakai, modeEdit: false),
        'Nama kategori wajib diisi',
      );
      expect(
        validasiNamaKategori('a' * 21, namaDipakai: namaDipakai, modeEdit: false),
        contains('maksimal'),
      );
      expect(
        validasiNamaKategori('Teh', namaDipakai: namaDipakai, modeEdit: false),
        isNull,
      );
    });

    test('validasi nama: duplikat case-insensitive ditolak', () {
      expect(
        validasiNamaKategori('KOPI', namaDipakai: {'kopi'}, modeEdit: false),
        'Kategori dengan nama ini sudah ada',
      );
      expect(
        validasiNamaKategori('Kopi', namaDipakai: {'kopi'}, modeEdit: true),
        'Ada kategori lain dengan nama ini',
      );
    });

    test('hitung kategori: dua grup + counter batas 20', () {
      final hasil = hitungKategori(
        bawaan: [
          {
            'id': 1,
            'nama': 'Makanan & Minuman',
            'warna': '#F59E0B',
            'icon_key': 'piring-garpu',
            'is_bawaan': 1,
            'is_hidden': 0,
            'kata_kunci': '',
          },
        ],
        custom: [
          {
            'id': 10,
            'nama': 'Kopi',
            'warna': '#F59E0B',
            'icon_key': 'kopi',
            'is_bawaan': 0,
            'is_hidden': 0,
            'kata_kunci': 'kopi,coffee',
          },
        ],
        jumlahTransaksiPerKategori: const {10: 3},
      );

      expect(hasil.bawaan, hasLength(1));
      expect(hasil.bawaan.first.isBawaan, isTrue);
      expect(hasil.custom, hasLength(1));
      expect(hasil.custom.first.kataKunci, ['kopi', 'coffee']);
      expect(hasil.custom.first.jumlahTransaksi, 3);
      expect(hasil.counter, '1 dari 20 kategori kustom');
      expect(hasil.batasTercapai, isFalse);
      expect(hasil.namaLower, containsAll(['makanan & minuman', 'kopi']));
    });

    test('counter 20 dari 20 = batas tercapai', () {
      final hasil = hitungKategori(
        bawaan: const [],
        custom: [
          for (var i = 0; i < maksKategoriKustom; i++)
            {'id': i + 1, 'nama': 'K$i', 'is_bawaan': 0, 'is_hidden': 0},
        ],
      );

      expect(hasil.counter, '20 dari 20 kategori kustom');
      expect(hasil.batasTercapai, isTrue);
    });

    test('bawaan tidak boleh dihapus, custom boleh', () {
      BarisKategori baris({required bool bawaan}) => BarisKategori(
            id: 1,
            nama: 'X',
            warna: '#000000',
            iconKey: 'kopi',
            kataKunci: const [],
            isBawaan: bawaan,
            isHidden: false,
            jumlahTransaksi: 0,
          );

      expect(bolehHapusKategori(baris(bawaan: true)), isFalse);
      expect(bolehHapusKategori(baris(bawaan: false)), isTrue);
      expect(
        alasanTidakBolehHapus(baris(bawaan: true)),
        contains('tidak bisa dihapus'),
      );
      expect(alasanTidakBolehHapus(baris(bawaan: false)), isNull);
    });

    test('pool ikon: 64 total, custom dapat 64 - 9 bawaan', () {
      expect(poolIkon, hasLength(64));
      expect(ikonBawaan, hasLength(9));
      expect(poolIkonCustom, hasLength(55));
      expect(
        poolIkonCustom.any(ikonBawaan.contains),
        isFalse,
        reason: 'ikon bawaan tidak boleh dipakai ulang (DESIGN bagian 9)',
      );
      expect(
        poolIkonCustom.toSet().length,
        poolIkonCustom.length,
        reason: 'tidak ada ikon dobel',
      );
    });
  });

  group('DAO kategori', () {
    test('jumlahCustom cuma menghitung kategori custom user', () async {
      expect(await helper.kategoriDao.jumlahCustom(await _userIdSesi()), 0);
      await _kategori(nama: 'Kopi');
      expect(await helper.kategoriDao.jumlahCustom(await _userIdSesi()), 1);
    });

    test('namaSudahDipakai: bawaan ikut, case-insensitive, kecualiId', () async {
      final userId = await _userIdSesi();
      final kopi = await _kategori(nama: 'Kopi');

      expect(
        await helper.kategoriDao.namaSudahDipakai('kopi', userId: userId),
        isTrue,
      );
      expect(
        await helper.kategoriDao.namaSudahDipakai(
          'KOPI',
          userId: userId,
          kecualiId: kopi,
        ),
        isFalse,
        reason: 'kecualiId = edit kategori itu sendiri',
      );
      expect(
        await helper.kategoriDao.namaSudahDipakai('Hiburan', userId: userId),
        isTrue,
        reason: 'kategori bawaan ikut terhitung',
      );
      expect(
        await helper.kategoriDao.namaSudahDipakai('Belum Ada', userId: userId),
        isFalse,
      );
    });

    test('setHidden berlaku untuk bawaan dan custom', () async {
      await helper.kategoriDao.setHidden(1, true);
      expect((await helper.kategoriDao.byId(1))!['is_hidden'], 1);

      final kopi = await _kategori(nama: 'Kopi');
      await helper.kategoriDao.setHidden(kopi, true);
      expect((await helper.kategoriDao.byId(kopi))!['is_hidden'], 1);

      await helper.kategoriDao.setHidden(kopi, false);
      expect((await helper.kategoriDao.byId(kopi))!['is_hidden'], 0);
    });

    test('jumlahTransaksiSemua: satu query, kategori tanpa transaksi 0', () async {
      final kopi = await _kategori(nama: 'Kopi');
      await _transaksi(kopi);
      await _transaksi(kopi);

      final jumlah = await helper.kategoriDao.jumlahTransaksiSemua([1, kopi, 999]);

      expect(jumlah[kopi], 2);
      expect(jumlah.length, 1, reason: 'kategori tanpa transaksi tidak masuk');
      // [hitungKategori] yang isi 0 untuk kategori tanpa transaksi.
      expect(jumlah[kopi] ?? 0, 2);
      expect(jumlah[1] ?? 0, 0);
    });
  });

  group('controller L18', () {
    test('muat: 9 bawaan + custom, jumlah transaksi per baris', () async {
      await _isiDataContoh();
      final c = KategoriController();
      Get.put<KategoriController>(c);

      await c.muat();

      expect(c.status.value, PageStatus.siap);
      expect(c.daftar.bawaan, hasLength(9));
      expect(c.daftar.custom, hasLength(2));
      expect(c.daftar.custom.first.nama, 'Kopi');
      expect(c.daftar.custom.first.kataKunci, hasLength(4));
      expect(
        c.daftar.custom.firstWhere((k) => k.nama == 'Skincare').jumlahTransaksi,
        1,
      );
      expect(c.daftar.counter, '2 dari 20 kategori kustom');

      c.onClose();
      Get.delete<KategoriController>();
    });

    test('tanpa sesi user -> state kosong', () async {
      await helper.userDao.tutupSesi();
      final c = KategoriController();
      Get.put<KategoriController>(c);

      await c.muat();

      expect(c.status.value, PageStatus.kosong);
      expect(c.daftar.bawaan, isEmpty);

      c.onClose();
      Get.delete<KategoriController>();
    });

    test('batas 20 kategori custom: simpan ke-21 ditolak', () async {
      for (var i = 0; i < maksKategoriKustom; i++) {
        await _kategori(nama: 'Kategori $i');
      }
      final c = KategoriController();
      Get.put<KategoriController>(c);
      await c.muat();

      expect(c.daftar.jumlahCustom, 20);
      expect(c.daftar.batasTercapai, isTrue);
      expect(c.bolehTambah, isFalse);

      final ok = await c.simpan(
        nama: 'Kelima Belas',
        warna: '#F59E0B',
        iconKey: 'kopi',
        kataKunci: const ['kopi'],
      );

      expect(ok, isFalse);
      expect(c.pesanValidasi, 'Batas $maksKategoriKustom kategori kustom tercapai');
      expect(c.daftar.jumlahCustom, 20, reason: 'tidak ada baris baru');

      c.onClose();
      Get.delete<KategoriController>();
    });

    test('batas 20: edit kategori yang sudah ada tetap boleh', () async {
      for (var i = 0; i < maksKategoriKustom; i++) {
        await _kategori(nama: 'Kategori $i');
      }
      final c = KategoriController();
      Get.put<KategoriController>(c);
      await c.muat();
      final idBaris = c.daftar.custom.first.id;

      expect(
        await c.simpan(
          id: idBaris,
          nama: 'Kategori 0 Baru',
          warna: '#F59E0B',
          iconKey: 'kopi',
          kataKunci: const ['kopi'],
        ),
        isTrue,
      );
      expect(c.daftar.jumlahCustom, 20, reason: 'edit bukan tambah');

      c.onClose();
      Get.delete<KategoriController>();
    });

    test('simpan: nama wajib, maks 20 karakter, tanpa kata kunci', () async {
      final c = KategoriController();
      Get.put<KategoriController>(c);
      await c.muat();

      expect(
        await c.simpan(
          nama: '  ',
          warna: '#F59E0B',
          iconKey: 'kopi',
          kataKunci: const ['kopi'],
        ),
        isFalse,
      );
      expect(c.pesanValidasi, 'Nama kategori wajib diisi');

      expect(
        await c.simpan(
          nama: 'a' * 21,
          warna: '#F59E0B',
          iconKey: 'kopi',
          kataKunci: const ['kopi'],
        ),
        isFalse,
      );
      expect(c.pesanValidasi, contains('maksimal'));

      expect(
        await c.simpan(
          nama: 'Kopi',
          warna: '#F59E0B',
          iconKey: 'kopi',
          kataKunci: const [],
        ),
        isFalse,
      );
      expect(c.pesanValidasi, 'Minimal 1 kata kunci');

      expect(c.daftar.custom, isEmpty);

      c.onClose();
      Get.delete<KategoriController>();
    });

    test('simpan: nama duplikat bawaan ditolak (case-insensitive)', () async {
      final c = KategoriController();
      Get.put<KategoriController>(c);
      await c.muat();

      expect(
        await c.simpan(
          nama: 'hiburan',
          warna: '#8B5CF6',
          iconKey: 'game',
          kataKunci: const ['game'],
        ),
        isFalse,
      );
      expect(c.pesanValidasi, 'Kategori dengan nama ini sudah ada');
      expect(c.daftar.custom, isEmpty);

      c.onClose();
      Get.delete<KategoriController>();
    });

    test('simpan: nama duplikat custom lain ditolak', () async {
      await _kategori(nama: 'Kopi');
      final c = KategoriController();
      Get.put<KategoriController>(c);
      await c.muat();

      expect(
        await c.simpan(
          nama: 'KOPI ',
          warna: '#F59E0B',
          iconKey: 'kopi',
          kataKunci: const ['kopi'],
        ),
        isFalse,
      );
      expect(c.pesanValidasi, 'Kategori dengan nama ini sudah ada');
      expect(c.daftar.custom, hasLength(1));

      c.onClose();
      Get.delete<KategoriController>();
    });

    test('edit: nama sendiri boleh, nama kategori lain tidak', () async {
      await _kategori(nama: 'Kopi');
      await _kategori(nama: 'Teh');
      final c = KategoriController();
      Get.put<KategoriController>(c);
      await c.muat();
      final teh = c.daftar.custom.firstWhere((k) => k.nama == 'Teh');

      // Nama lama sendiri -> boleh.
      expect(
        await c.simpan(
          id: teh.id,
          nama: 'Teh',
          warna: '#F59E0B',
          iconKey: 'teh',
          kataKunci: const ['teh'],
        ),
        isTrue,
      );

      // Nama kategori lain -> ditolak.
      expect(
        await c.simpan(
          id: teh.id,
          nama: 'kopi',
          warna: '#F59E0B',
          iconKey: 'teh',
          kataKunci: const ['teh'],
        ),
        isFalse,
      );
      expect(c.pesanValidasi, 'Ada kategori lain dengan nama ini');

      c.onClose();
      Get.delete<KategoriController>();
    });

    test('simpan: kata kunci dirapikan, warna hex konsisten', () async {
      final c = KategoriController();
      Get.put<KategoriController>(c);
      await c.muat();

      expect(
        await c.simpan(
          nama: 'Kopi',
          warna: 'f59e0b',
          iconKey: 'kopi',
          kataKunci: ['  KOPI ', 'kopi', 'Espresso', 'a' * 25],
        ),
        isTrue,
      );

      final baris = c.daftar.custom.single;
      expect(baris.warna, '#F59E0B');
      expect(
        baris.kataKunci,
        ['kopi', 'espresso', 'a' * 20],
        reason: 'lowercase, duplikat dibuang, potong 20 karakter',
      );

      c.onClose();
      Get.delete<KategoriController>();
    });

    test('simpan: peta kata kunci yang diterima AiService (KeywordRule)',
        () async {
      await _kategori(
        nama: 'Jajan',
        kataKunci: 'Sj crea,  jajan ,sopa buntut ',
      );
      final c = KategoriController();
      Get.put<KategoriController>(c);
      await c.muat();
      final jajan = c.daftar.custom.single;

      // Kontrak PRD bagian 8: kategori_id (string) -> daftar kata lowercase.
      final peta = petaKataKunci([
        {
          'id': jajan.id,
          'kata_kunci': gabungKataKunci(jajan.kataKunci),
        },
      ]);

      expect(peta.keys, ['${jajan.id}']);
      expect(peta['${jajan.id}'], ['sj crea', 'jajan', 'sopa buntut']);

      // KeywordRule yang dipakai AiService.kategorikan() harus bisa match.
      final rule = KeywordRule(peta);
      expect(
        rule.match('bayar Sj crea di minim')?.kategori,
        '${jajan.id}',
      );
      expect(rule.match('makan sopa buntut')?.kategori, '${jajan.id}',
          reason: 'kata kunci dua kata kena sebagai satu frasa');
      expect(
        rule.match('beli kartu kredit')?.kategori,
        isNull,
        reason: 'tidak ada kata kunci yang cocok',
      );

      c.onClose();
      Get.delete<KategoriController>();
    });

test('hide: bawaan dan custom bisa disembunyikan lalu dimunculkan', () async {
 await _kategori(nama: 'Kopi');
 final c = KategoriController();
 Get.put<KategoriController>(c);
 await c.muat();
 final kopi = c.daftar.custom.firstWhere((k) => k.nama == 'Kopi');

      await c.setHidden(kopi.id, true);
      expect(
        c.daftar.custom.firstWhere((k) => k.id == kopi.id).isHidden,
        isTrue,
      );
      await c.setHidden(kopi.id, false);
      expect(
        c.daftar.custom.firstWhere((k) => k.id == kopi.id).isHidden,
        isFalse,
      );

      // Bawaan juga bisa disembunyikan (hanya itu yang boleh).
      await c.setHidden(1, true);
      expect(c.daftar.bawaan.firstWhere((k) => k.id == 1).isHidden, isTrue);

      c.onClose();
      Get.delete<KategoriController>();
    });

    test('hapus custom tanpa transaksi -> dihapus', () async {
      await _kategori(nama: 'Kopi');
      final c = KategoriController();
      Get.put<KategoriController>(c);
      await c.muat();
      final kopi = c.daftar.custom.single;

      expect(await c.hapus(kopi.id), HasilHapusKategori.dihapus);
      expect(c.daftar.custom, isEmpty);
      expect(await helper.kategoriDao.byId(kopi.id), isNull);

      c.onClose();
      Get.delete<KategoriController>();
    });

    test('hapus custom yang dipakai transaksi -> disembunyikan, bukan dihapus',
        () async {
      final dipakai = await _kategori(nama: 'Skincare', kataKunci: 'serum');
      await _transaksi(dipakai);
      final c = KategoriController();
      Get.put<KategoriController>(c);
      await c.muat();
      final skincare = c.daftar.custom.single;

      expect(
        await c.hapus(skincare.id),
        HasilHapusKategori.disembunyikan,
      );

      final baris = await helper.kategoriDao.byId(skincare.id);
      expect(baris, isNotNull, reason: 'kategori tidak dihapus');
      expect(baris!['is_hidden'], 1, reason: 'cuma disembunyikan');
      expect(
        await helper.transaksiDao.byUser(await _userIdSesi()),
        hasLength(1),
        reason: 'transaksi lama tetap aman',
      );
      expect(c.daftar.custom.single.isHidden, isTrue);

      // Aksi "Batalkan" di snackbar mengembalikan kategori.
      expect(await c.batalkanSembunyi(), isTrue);
      expect(c.daftar.custom.single.isHidden, isFalse);

      c.onClose();
      Get.delete<KategoriController>();
    });

    test('hapus kategori bawaan -> ditolak, baris tetap ada', () async {
      final c = KategoriController();
      Get.put<KategoriController>(c);
      await c.muat();

      expect(await c.hapus(1), HasilHapusKategori.ditolak);
      expect(c.daftar.bawaan, hasLength(9));
      expect(await helper.kategoriDao.byId(1), isNotNull);

      c.onClose();
      Get.delete<KategoriController>();
    });

    test('batalkanSembunyi tanpa aksi sebelumnya -> false', () async {
      final c = KategoriController();
      Get.put<KategoriController>(c);
      await c.muat();

      expect(await c.batalkanSembunyi(), isFalse);

      c.onClose();
      Get.delete<KategoriController>();
    });
  });

  group('state L18', () {
    testWidgets('loading: skeleton, lalu isi', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaKategoriLangsung(tester);

      final c = Get.find<KategoriController>();
      c.status.value = PageStatus.loading;
      await tester.pump();
      expect(find.byType(SkeletonBox), findsWidgets);
      expect(find.byKey(const Key('daftar-kategori')), findsNothing);

      c.status.value = PageStatus.siap;
      await tester.pump();
      expect(find.byType(SkeletonBox), findsNothing);
      expect(find.byKey(const Key('daftar-kategori')), findsOneWidget);
    });

    testWidgets('kosong: tombol Ke Login', (tester) async {
      await helper.userDao.tutupSesi();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaKategoriLangsung(tester);

      expect(find.text('Belum ada kategori'), findsOneWidget);
      expect(find.text('Ke Login'), findsOneWidget);
    });

    testWidgets('error: DB tak terdaftar + Coba lagi', (tester) async {
      Get.delete<DbHelper>();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaKategoriLangsung(tester);

      expect(find.text('Data belum bisa dimuat'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
    });

    testWidgets('offline: strip di bawah header L18', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaKategoriLangsung(tester);

      final strip = find.descendant(
        of: find.byType(KategoriView),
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
      await _bukaKategoriLangsung(tester);

      expect(find.byType(MonevaBottomNav), findsNothing);
      expect(find.byType(BackButton), findsOneWidget);
    });
  });

  group('tampilan L18', () {
    testWidgets('dua grup + counter + keterangan bawaan', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaKategori(tester);

      expect(find.byType(KategoriView), findsOneWidget);
      expect(find.text('Kategori bawaan'), findsOneWidget);
      expect(find.text('Kategori kamu'), findsOneWidget);
      expect(find.text('2 dari 20 kategori kustom'), findsOneWidget);
      expect(
        find.text(
          'Kategori bawaan tidak bisa dihapus karena dipakai label analisis '
          'otomatis.',
        ),
        findsOneWidget,
      );

      // 9 bawaan tampil, tidak ada tombol hapus di grup bawaan.
      for (final b in DbHelper.kategoriBawaanSeed) {
        expect(_barisDiDaftar(b['nama']!), findsOneWidget);
      }
      expect(find.byIcon(Icons.delete_outline), findsNWidgets(2),
          reason: 'hanya 2 baris custom yang punya tombol hapus');

      // Baris custom: kata kunci tampil (maks 3 + "+1").
      expect(find.text('kopi'), findsOneWidget);
      expect(find.text('+1'), findsOneWidget);
    });

    testWidgets('toggle bawaan: sembunyikan lalu tampilkan lagi',
        (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaKategori(tester);

      final c = Get.find<KategoriController>();
      final idMakanan = c.daftar.bawaan.first.id;

      await tester.tap(find.byKey(Key('toggle-bawaan-$idMakanan')));
      await _tungguMuat(tester);

      expect(
        c.daftar.bawaan.firstWhere((b) => b.id == idMakanan).isHidden,
        isTrue,
      );
      expect(find.text('Disembunyikan'), findsOneWidget);

      await tester.tap(find.byKey(Key('toggle-bawaan-$idMakanan')));
      await _tungguMuat(tester);

      expect(
        c.daftar.bawaan.firstWhere((b) => b.id == idMakanan).isHidden,
        isFalse,
      );
    });

    testWidgets('sheet tambah: simpan kategori custom', (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaKategori(tester);

      // Grup custom kosong -> tombol aksi.
      expect(find.text('Belum ada kategori kamu'), findsOneWidget);

      await tester.tap(find.byKey(const Key('tombol-tambah-kategori')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Tambah Kategori'), findsOneWidget);
      expect(find.text('Pilih ikon'), findsOneWidget);
      expect(find.text('Warna kategori'), findsOneWidget);
      expect(find.text('Kata kunci'), findsOneWidget);
      expect(find.byKey(const Key('grid-ikon-kategori')), findsOneWidget);
      expect(
        find.byKey(const Key('tombol-simpan-kategori')),
        findsOneWidget,
      );

      // Tombol simpan nonaktif selama nama kosong.
      var tombol = tester.widget<GestureDetector>(
        find.descendant(
          of: find.byKey(const Key('tombol-simpan-kategori')),
          matching: find.byType(GestureDetector),
        ).first,
      );
      expect(tombol.onTap, isNull, reason: 'nama kosong = tombol mati');

      // Nama + ikon + warna + kata kunci.
      await tester.enterText(
        find.byKey(const Key('field-nama-kategori')),
        'Jajan',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('ikon-kopi')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('warna-#F59E0B')));
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('field-kata-kunci')),
        'Sj crea',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('tombol-tambah-kata')));
      await tester.pump();

      expect(find.text('sj crea'), findsOneWidget, reason: 'lowercase');

      await tester.tap(find.byKey(const Key('tombol-simpan-kategori')));
      await tester.pump();
      await _tungguMuat(tester);
      await _tutupToast(tester);

      final c = Get.find<KategoriController>();
      expect(c.daftar.custom, hasLength(1));
      expect(c.daftar.custom.single.nama, 'Jajan');
      expect(c.daftar.custom.single.kataKunci, ['sj crea']);
      expect(c.daftar.custom.single.iconKey, 'kopi');
      expect(c.daftar.custom.single.warna, '#F59E0B');
      expect(find.text('1 dari 20 kategori kustom'), findsOneWidget);
    });

    testWidgets('sheet: nama duplikat ditolak dengan pesan', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaKategori(tester);

      await tester.tap(find.byKey(const Key('tombol-tambah-kategori')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.enterText(
        find.byKey(const Key('field-nama-kategori')),
        'hiburan',
      );
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('field-kata-kunci')),
        'nonton',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('tombol-tambah-kata')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('tombol-simpan-kategori')));
      await tester.pump();
      await _tungguMuat(tester);

      expect(
        find.text('Kategori dengan nama ini sudah ada'),
        findsOneWidget,
      );
      expect(Get.find<KategoriController>().daftar.custom, hasLength(2));
    });

    testWidgets('sheet edit: ubah kata kunci kategori', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaKategori(tester);

      await tester.tap(_barisDiDaftar('Kopi'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Ubah Kategori'), findsOneWidget);
      expect(find.byKey(const Key('chip-kata-kopi')), findsOneWidget);

      // Ketuk ikon X di dalam chip untuk membuang kata kunci (chip-dismissible).
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('chip-kata-coffee')),
          matching: find.byIcon(Icons.close),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('chip-kata-coffee')), findsNothing);

      await tester.tap(find.byKey(const Key('tombol-simpan-kategori')));
      await tester.pump();
      await _tungguMuat(tester);
      await _tutupToast(tester);

      final kopi = Get.find<KategoriController>().daftar.custom.first;
      expect(kopi.kataKunci, isNot(contains('coffee')));
      expect(kopi.kataKunci, contains('espresso'));
    });

    testWidgets('hapus custom dipakai transaksi: disembunyikan + diberi tahu',
        (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaKategori(tester);

      final c = Get.find<KategoriController>();
      final skincare = c.daftar.custom.firstWhere((k) => k.nama == 'Skincare');

      await tester.tap(find.byKey(Key('hapus-kategori-${skincare.id}')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Kategori masih dipakai?'), findsOneWidget);
      expect(
        find.text(
          'Kategori Skincare dipakai 1 transaksi. '
          'Kategori tidak dihapus, cuma disembunyikan dari pilihan.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Sembunyikan'));
      await tester.pump();
      await _tungguMuat(tester);
      await _tutupToast(tester);
      final setelah = c.daftar.custom.firstWhere((k) => k.id == skincare.id);
      expect(setelah.isHidden, isTrue);
      expect(_barisDiDaftar('Skincare'), findsOneWidget);
    });

    testWidgets('hapus custom tanpa transaksi: kategori hilang dari daftar',
        (tester) async {
      await _kategori(nama: 'Kopi');
      final c = KategoriController();
      Get.put<KategoriController>(c);
      await c.muat();

      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaKategori(tester);

      final kopi = Get.find<KategoriController>().daftar.custom.single;
      await tester.tap(find.byKey(Key('hapus-kategori-${kopi.id}')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Hapus kategori?'), findsOneWidget);
      expect(
        find.text('Kategori Kopi akan dihapus. Transaksi kamu tetap aman.'),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(of: find.byType(Dialog), matching: find.text('Hapus')),
      );
      await tester.pump();
      await _tungguMuat(tester);
      await _tutupToast(tester);

      expect(Get.find<KategoriController>().daftar.custom, isEmpty);
      expect(_barisDiDaftar('Kopi'), findsNothing);
    });

    testWidgets('batas 20: tombol tambah nonaktif + teks batas tercapai',
        (tester) async {
      for (var i = 0; i < maksKategoriKustom; i++) {
        await _kategori(nama: 'Kategori $i');
      }
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaKategoriLangsung(tester);

      final c = Get.find<KategoriController>();
      expect(c.daftar.jumlahCustom, 20);

      final tombol = tester.widget<IconButton>(
        find.byKey(const Key('tombol-tambah-kategori')),
      );
      expect(tombol.onPressed, isNull, reason: 'batas tercapai');

      // Teks batas tercapai ada di bawah 20 baris custom - perlu di-scroll.
      await tester.scrollUntilVisible(
        find.byKey(const Key('teks-batas-kategori')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('Batas $maksKategoriKustom kategori kustom tercapai'),
        findsOneWidget,
      );
    });

    testWidgets('alur L13 -> L18 -> back', (tester) async {
      await _isiDataContoh();
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabProfil(tester);

      await tester.tap(find.text('Kelola Kategori'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(KategoriView), findsOneWidget);
      expect(find.text('Kategori bawaan'), findsOneWidget);

      final kembali = await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(kembali, isTrue);
      expect(find.byType(KategoriView), findsNothing);
      expect(find.text('Pengaturan'), findsOneWidget);
    });
  });
}