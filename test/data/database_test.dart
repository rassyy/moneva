// T02 - uji skema 9 tabel (persis PRD bagian 5), seed 9 kategori bawaan,
// dan insert + query tiap tabel lewat DAO-nya.

import 'package:flutter_test/flutter_test.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _kolomPrd = <String, List<String>>{
  't_user': [
    'id INTEGER',
    'email TEXT',
    'nama TEXT',
    'status TEXT',
    'tema TEXT',
    'bahasa TEXT',
    'izin_notifikasi INTEGER',
    'dibuat_pada TEXT',
    // auth T03 (PRD 5 + migrasi dbVersion 2)
    'password_hash TEXT',
    'sesi_aktif INTEGER',
  ],
  't_jawaban_kuis': [
    'id INTEGER',
    'user_id INTEGER',
    'kode_pertanyaan TEXT',
    'jawaban_nominal REAL',
    'jawaban_pilihan TEXT',
  ],
  't_profil_keuangan': [
    'id INTEGER',
    'user_id INTEGER',
    'hasil_kmeans TEXT',
    'skor_sensitivitas REAL',
    'batas_aman_per_bulan REAL',
    'target_nabung REAL',
  ],
  't_kategori': [
    'id INTEGER',
    'user_id INTEGER',
    'nama TEXT',
    'warna TEXT',
    'icon_key TEXT',
    'kata_kunci TEXT',
    'is_bawaan INTEGER',
    'is_hidden INTEGER',
  ],
  't_transaksi': [
    'id INTEGER',
    'user_id INTEGER',
    'kategori_id INTEGER',
    'dompet_id INTEGER',
    'jenis TEXT',
    'nominal REAL',
    'deskripsi TEXT',
    'tanggal TEXT',
    'sumber_prediksi TEXT',
    'confidence REAL',
  ],
  't_dompet': [
    'id INTEGER',
    'user_id INTEGER',
    'nama TEXT',
    'saldo_awal REAL',
    'is_default INTEGER',
  ],
  't_anggaran': [
    'id INTEGER',
    'user_id INTEGER',
    'kategori_id INTEGER',
    'periode TEXT',
    'batas_nominal REAL',
  ],
  't_hutang_piutang': [
    'id INTEGER',
    'user_id INTEGER',
    'arah TEXT',
    'nama_pihak TEXT',
    'nominal REAL',
    'dibayar REAL',
    'tanggal_jatuh_tempo TEXT',
    'status TEXT',
  ],
  't_peringatan': [
    'id INTEGER',
    'user_id INTEGER',
    'anggaran_id INTEGER',
    'kategori_id INTEGER',
    'level TEXT',
    'persen_pemakaian REAL',
    'sudah_dibaca INTEGER',
    'dibuat_pada TEXT',
  ],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DbHelper helper;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    helper = await DbHelper.open(path: inMemoryDatabasePath);
  });

  tearDown(() async {
    await helper.close();
  });

  test('kolom 9 tabel persis PRD bagian 5', () async {
    for (final e in _kolomPrd.entries) {
      final info = await helper.db.rawQuery('PRAGMA table_info(${e.key})');
      final kolom = [for (final c in info) '${c['name']} ${c['type']}'];
      expect(kolom, e.value, reason: 'kolom ${e.key} harus persis PRD 5');
    }
  });

  test('seed 9 kategori bawaan jalan saat buka DB', () async {
    final rows = await helper.kategoriDao.bawaan();
    expect(rows.length, 9);
    expect(await helper.kategoriDao.count(), 9);

    final seed = DbHelper.kategoriBawaanSeed;
    expect(seed.length, 9);
    for (var i = 0; i < rows.length; i++) {
      expect(rows[i]['id'], i + 1);
      expect(rows[i]['nama'], seed[i]['nama']);
      expect(rows[i]['warna'], seed[i]['warna']);
      expect(rows[i]['icon_key'], seed[i]['icon_key']);
      expect(rows[i]['user_id'], isNull);
      expect(rows[i]['kata_kunci'], '');
      expect(rows[i]['is_bawaan'], 1);
      expect(rows[i]['is_hidden'], 0);
      expect(
        RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(rows[i]['warna']! as String),
        isTrue,
        reason: 'warna ${rows[i]['nama']} harus hex 6 digit',
      );
    }
  });

  test('t_user insert + query', () async {
    final id = await helper.userDao.insert({
      'email': 'budi@kampus.ac.id',
      'nama': 'Budi',
      'status': 'mahasiswa',
      'tema': 'teal',
      'bahasa': 'id',
      'izin_notifikasi': 1,
      'dibuat_pada': '2026-10-03T10:00:00',
    });
    final row = await helper.userDao.byId(id);
    expect(row?['nama'], 'Budi');
    expect(row?['status'], 'mahasiswa');
    expect(row?['tema'], 'teal');
    expect(row?['bahasa'], 'id');
    expect(row?['izin_notifikasi'], 1);
    expect(await helper.userDao.all(), hasLength(1));
  });

  test('t_jawaban_kuis insert + query', () async {
    final userId = await helper.userDao.insert({
      'nama': 'Ani',
      'status': 'umum',
    });
    final id = await helper.jawabanKuisDao.insert({
      'user_id': userId,
      'kode_pertanyaan': 'Q3',
      'jawaban_nominal': 800000,
      'jawaban_pilihan': 'hemat',
    });
    final row = await helper.jawabanKuisDao.byId(id);
    expect(row?['kode_pertanyaan'], 'Q3');
    expect(row?['jawaban_nominal'], 800000.0);
    expect(row?['jawaban_pilihan'], 'hemat');
    expect(await helper.jawabanKuisDao.byUser(userId), hasLength(1));
  });

  test('t_profil_keuangan insert + query', () async {
    final userId = await helper.userDao.insert({'nama': 'Ani'});
    final id = await helper.profilKeuanganDao.insert({
      'user_id': userId,
      'hasil_kmeans': '{"sensitivity":0.7,"tone":"menengah"}',
      'skor_sensitivitas': 0.7,
      'batas_aman_per_bulan': 1200000,
      'target_nabung': 500000,
    });
    final row = await helper.profilKeuanganDao.byId(id);
    expect(row?['skor_sensitivitas'], 0.7);
    expect(row?['batas_aman_per_bulan'], 1200000.0);
    expect(row?['target_nabung'], 500000.0);
    final profil = await helper.profilKeuanganDao.byUser(userId);
    expect(profil?['hasil_kmeans'], contains('sensitivity'));
  });

  test('t_kategori insert + query kategori custom', () async {
    final id = await helper.kategoriDao.insert({
      'user_id': 1,
      'nama': 'Kopi Senja',
      'warna': '#0EA5E9',
      'icon_key': 'kopi',
      'kata_kunci': 'kopi,ngopi',
      'is_bawaan': 0,
      'is_hidden': 0,
    });
    final row = await helper.kategoriDao.byId(id);
    expect(row?['nama'], 'Kopi Senja');
    expect(row?['warna'], '#0EA5E9');
    expect(row?['kata_kunci'], 'kopi,ngopi');
    expect(await helper.kategoriDao.milikUser(1), hasLength(1));
    expect(await helper.kategoriDao.bawaan(), hasLength(9));
    expect(await helper.kategoriDao.count(), 10);
  });

  test('t_transaksi insert + query', () async {
    final userId = await helper.userDao.insert({'nama': 'Ani'});
    final kategoriId = (await helper.kategoriDao.bawaan()).first['id'] as int;
    final id = await helper.transaksiDao.insert({
      'user_id': userId,
      'kategori_id': kategoriId,
      'dompet_id': 1,
      'jenis': 'keluar',
      'nominal': 25000,
      'deskripsi': 'nasi goreng',
      'tanggal': '2026-10-03T12:30:00',
      'sumber_prediksi': 'model',
      'confidence': 0.82,
    });
    final row = await helper.transaksiDao.byId(id);
    expect(row?['jenis'], 'keluar');
    expect(row?['nominal'], 25000.0);
    expect(row?['kategori_id'], kategoriId);
    expect(row?['sumber_prediksi'], 'model');
    expect(row?['confidence'], 0.82);
    expect(
      await helper.transaksiDao.rentangTanggal(
        userId,
        '2026-10-01',
        '2026-10-31',
      ),
      hasLength(1),
    );
  });

  test('t_dompet insert + query', () async {
    final userId = await helper.userDao.insert({'nama': 'Ani'});
    final id = await helper.dompetDao.insert({
      'user_id': userId,
      'nama': 'Dompet Utama',
      'saldo_awal': 150000,
      'is_default': 1,
    });
    final row = await helper.dompetDao.byId(id);
    expect(row?['nama'], 'Dompet Utama');
    expect(row?['saldo_awal'], 150000.0);
    expect(row?['is_default'], 1);
    expect(await helper.dompetDao.byUser(userId), hasLength(1));
  });

  test('t_anggaran insert + query', () async {
    final userId = await helper.userDao.insert({'nama': 'Ani'});
    final kategoriId = (await helper.kategoriDao.bawaan()).first['id'] as int;
    final id = await helper.anggaranDao.insert({
      'user_id': userId,
      'kategori_id': kategoriId,
      'periode': '2026-10',
      'batas_nominal': 450000,
    });
    final row = await helper.anggaranDao.byId(id);
    expect(row?['periode'], '2026-10');
    expect(row?['batas_nominal'], 450000.0);
    expect(await helper.anggaranDao.periode(userId, '2026-10'), hasLength(1));
    expect(await helper.anggaranDao.periode(userId, '2026-11'), isEmpty);
  });

  test('t_hutang_piutang insert + query', () async {
    final userId = await helper.userDao.insert({'nama': 'Ani'});
    final id = await helper.hutangPiutangDao.insert({
      'user_id': userId,
      'arah': 'hutang',
      'nama_pihak': 'Rina',
      'nominal': 100000,
      'dibayar': 40000,
      'tanggal_jatuh_tempo': '2026-11-01',
      'status': 'berjalan',
    });
    final row = await helper.hutangPiutangDao.byId(id);
    expect(row?['arah'], 'hutang');
    expect(row?['dibayar'], 40000.0);
    expect(row?['status'], 'berjalan');
    expect(await helper.hutangPiutangDao.berjalan(userId), hasLength(1));
  });

  test('t_peringatan insert + query', () async {
    final userId = await helper.userDao.insert({'nama': 'Ani'});
    final kategoriId = (await helper.kategoriDao.bawaan()).first['id'] as int;
    final id = await helper.peringatanDao.insert({
      'user_id': userId,
      'anggaran_id': 1,
      'kategori_id': kategoriId,
      'level': 'waspada',
      'persen_pemakaian': 76.4,
      'sudah_dibaca': 0,
      'dibuat_pada': '2026-10-03T08:00:00',
    });
    final row = await helper.peringatanDao.byId(id);
    expect(row?['level'], 'waspada');
    expect(row?['persen_pemakaian'], 76.4);
    expect(row?['sudah_dibaca'], 0);
    expect(await helper.peringatanDao.belumDibaca(userId), hasLength(1));
  });
}
