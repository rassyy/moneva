// T20 - Export/import data JSON + strip offline (PRD bagian 5, 6, 11):
// - round-trip: export -> import Ganti menghasilkan jumlah baris identik
//   per 9 tabel
// - hash password ikut terbawa di file dan di DB hasil impor
// - file JSON rusak / bukan cadangan / versi format salah -> ditolak dengan
//   pesan jelas, DB tidak tersentuh
// - import Ganti: data lama hilang, diganti isi file
// - import Gabung: id lama dilewati, id baru masuk
// - transaksional: gagal di tengah -> rollback, data lama tetap utuh
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:moneva/core/backup/cadangan_format.dart';
import 'package:moneva/core/backup/cadangan_service.dart';
import 'package:moneva/core/utils/password_hash.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Dua DB "in-memory" pada sqflite memakai path yang sama (':memory:'), jadi
/// tes ini pakai file temp terpisah per instance biar HP "asal" dan "tujuan"
/// benar-benar beda database.
final Directory _temp = Directory.systemTemp.createTempSync('moneva_cadangan');
var _urutBerkas = 0;

Future<DbHelper> _buka() async {
  final nama = 'moneva_${_urutBerkas++}.db';
  final h = await DbHelper.open(
    path: '${_temp.path}${Platform.pathSeparator}$nama',
  );
  await h.userDao.tamu();
  return h;
}

Future<int> _userId(DbHelper h) async =>
    (await h.userDao.sesiAktif())!['id']! as int;

/// Data contoh yang MENYENTUH semua 9 tabel + relasinya.
Future<void> _isiContoh(DbHelper h) async {
  final uid = await _userId(h);
  await h.userDao.update(uid, {
    'email': 'rani@kampus.ac.id',
    'nama': 'Rani',
    'status': 'mahasiswa',
    'password_hash': PasswordHash.hash('rahasia123'),
  });

  await h.jawabanKuisDao.simpan(uid, 'Q1', nominal: 1500000);
  await h.jawabanKuisDao.simpan(uid, 'Q2', pilihan: 'Ngekos');
  await h.profilKeuanganDao.simpan(
    userId: uid,
    hasilKmeans: 'waspada',
    skorSensitivitas: 0.8,
    batasAmanPerBulan: 600000,
    targetNabung: 400000,
  );

  final kategoriCustom = await h.kategoriDao.insert({
    'user_id': uid,
    'nama': 'Jajan',
    'warna': '#22C55E',
    'icon_key': 'cup',
    'kata_kunci': 'kopi,susu',
    'is_bawaan': 0,
    'is_hidden': 0,
  });

  final dompetUtama = await h.dompetDao.pastikanDefault(uid, saldoAwal: 5000);
  final dompetLain = await h.dompetDao.insert({
    'user_id': uid,
    'nama': 'GoPay',
    'saldo_awal': 75000,
    'is_default': 0,
  });

  await h.transaksiDao.insert({
    'user_id': uid,
    'kategori_id': kategoriCustom,
    'dompet_id': dompetUtama,
    'jenis': 'keluar',
    'nominal': 25000,
    'deskripsi': 'kopi susu',
    'tanggal': '2026-10-03T09:00:00',
    'sumber_prediksi': 'keyword',
    'confidence': 0.91,
  });
  await h.transaksiDao.insert({
    'user_id': uid,
    'kategori_id': 1,
    'dompet_id': dompetLain,
    'jenis': 'keluar',
    'nominal': 15000,
    'deskripsi': 'angkot',
    'tanggal': '2026-10-04T08:00:00',
    'sumber_prediksi': 'model',
    'confidence': 0.77,
  });

  final anggaran = await h.anggaranDao.simpanBatas(
    userId: uid,
    kategoriId: kategoriCustom,
    periodeBulan: '2026-10',
    batasNominal: 200000,
  );
  await h.peringatanDao.naikLevel(
    anggaranId: anggaran,
    userId: uid,
    kategoriId: kategoriCustom,
    levelBaru: 'waspada',
    persen: 80,
    waktu: '2026-10-05T10:00:00',
  );

  await h.hutangPiutangDao.insert({
    'user_id': uid,
    'arah': 'piutang',
    'nama_pihak': 'Dewi',
    'nominal': 100000,
    'dibayar': 20000,
    'tanggal_jatuh_tempo': '2026-11-01',
    'status': 'berjalan',
  });
}

/// Jumlah baris semua 9 tabel - pembanding round-trip.
Future<Map<String, int>> _hitung(DbHelper h) async {
  final hasil = <String, int>{};
  for (final nama in tabelCadangan) {
    final rows = await h.db.rawQuery('SELECT COUNT(*) AS c FROM $nama');
    hasil[nama] = (rows.first['c'] as int?) ?? 0;
  }
  return hasil;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  tearDownAll(() {
    if (_temp.existsSync()) _temp.deleteSync(recursive: true);
  });

  group('export', () {
    test('bawa 9 tabel + relasi user aktif, format dan nama file sesuai',
        () async {
      final db = await _buka();
      addTearDown(db.close);
      await _isiContoh(db);

      final teks = await CadanganService(db).ekspor(
        await _userId(db),
        waktu: DateTime(2026, 10, 5, 14, 30),
      );

      expect(namaBerkasCadangan(DateTime(2026, 10, 5, 14, 30)),
          'moneva-backup-20261005-1430.json');

      final hasil = CadanganService(db).baca(teks);
      expect(hasil.valid, isTrue, reason: hasil.galat);
      final isi = hasil.isi!;

      // Semua 9 tabel ikut, termasuk relasi: kategori bawaan + custom.
      for (final nama in tabelCadangan) {
        expect(isi.tabel.containsKey(nama), isTrue, reason: 'tabel $nama');
      }
      expect(isi.jumlah('t_user'), 1);
      expect(isi.jumlah('t_jawaban_kuis'), 2);
      expect(isi.jumlah('t_profil_keuangan'), 1);
      expect(isi.jumlah('t_kategori'), 10, reason: '9 bawaan + 1 custom');
      expect(isi.jumlah('t_transaksi'), 2);
      expect(isi.jumlah('t_dompet'), 2);
      expect(isi.jumlah('t_anggaran'), 1);
      expect(isi.jumlah('t_hutang_piutang'), 1);
      expect(isi.jumlah('t_peringatan'), 1);

      // Kategori yang dirujuk transaksi harus ikut terbawa.
      final kategoriId =
          isi.tabel['t_transaksi']!.first['kategori_id']! as int;
      expect(
        isi.tabel['t_kategori']!.any((k) => k['id'] == kategoriId),
        isTrue,
        reason: 'kategori_id di file harus menunjuk baris yang ikut terbawa',
      );
    });

    test('hash password ikut terbawa di file ekspor', () async {
      final db = await _buka();
      addTearDown(db.close);
      await _isiContoh(db);
      final uid = await _userId(db);
      final hash = (await db.userDao.byId(uid))!['password_hash']! as String;

      final teks = await CadanganService(db).ekspor(uid);

      expect(teks.contains(hash), isTrue,
          reason: 'file export wajib memuat hash password');
      expect(hash, startsWith('sha256\$'));
    });
  });

  group('round-trip export -> import Ganti', () {
    test('jumlah baris identik per 9 tabel', () async {
      final asal = await _buka();
      addTearDown(asal.close);
      await _isiContoh(asal);
      final teks = await CadanganService(asal).ekspor(await _userId(asal));
      final sebelum = await _hitung(asal);

      // HP "baru": DB kosong kecuali seed 9 kategori bawaan.
      final tujuan = await _buka();
      addTearDown(tujuan.close);
      await tujuan.dompetDao.pastikanDefault(await _userId(tujuan));
      await tujuan.transaksiDao.insert({
        'user_id': await _userId(tujuan),
        'kategori_id': null,
        'dompet_id': null,
        'jenis': 'keluar',
        'nominal': 1,
        'deskripsi': 'data lama',
        'tanggal': '2026-01-01T00:00:00',
        'sumber_prediksi': 'manual',
        'confidence': null,
      });

      final hasil = CadanganService(tujuan).baca(teks);
      expect(hasil.valid, isTrue, reason: hasil.galat);
      await CadanganService(tujuan).impor(
        isi: hasil.isi!,
        mode: ModeImpor.ganti,
      );

      final sesudah = await _hitung(tujuan);
      expect(
        sesudah,
        sebelum,
        reason: 'setiap 9 tabel harus identik: $sebelum vs $sesudah',
      );
    });

    test('data lama hilang, isi file yang terbaca', () async {
      final asal = await _buka();
      addTearDown(asal.close);
      await _isiContoh(asal);
      final teks = await CadanganService(asal).ekspor(await _userId(asal));
      final hashAsal =
          (await asal.userDao.byId(await _userId(asal)))!['password_hash']
              ! as String;

      final tujuan = await _buka();
      addTearDown(tujuan.close);
      final uid2 = await _userId(tujuan);
      await tujuan.userDao.update(uid2, {'email': 'lama@hp.local'});
      await tujuan.transaksiDao.insert({
        'user_id': uid2,
        'kategori_id': null,
        'dompet_id': null,
        'jenis': 'keluar',
        'nominal': 99999,
        'deskripsi': 'data lama harus hilang',
        'tanggal': '2026-02-02T00:00:00',
        'sumber_prediksi': 'manual',
        'confidence': null,
      });
      expect(await tujuan.transaksiDao.count(), 1);

      final hasil = CadanganService(tujuan).baca(teks);
      await CadanganService(tujuan).impor(
        isi: hasil.isi!,
        mode: ModeImpor.ganti,
      );

      final transaksi = await tujuan.transaksiDao.all();
      expect(transaksi.length, 2);
      expect(
        transaksi.any((t) => t['deskripsi'] == 'data lama harus hilang'),
        isFalse,
        reason: 'data lama harus hilang di mode Ganti',
      );

      // Email lama juga hilang, diganti akun dari file + hash-nya utuh.
      final users = await tujuan.userDao.all();
      expect(users.length, 1);
      expect(users.first['email'], 'rani@kampus.ac.id');
      expect(users.first['password_hash'], hashAsal,
          reason: 'hash password harus ikut terbawa');
      expect(users.first['sesi_aktif'], 1, reason: 'sesi pindah ke akun file');
    });
  });

  group('validasi file', () {
    test('file JSON rusak ditolak dengan pesan jelas', () async {
      final db = await _buka();
      addTearDown(db.close);
      final service = CadanganService(db);

      final rusak = service.baca('{ "format": "moneva-backup", tidak valid');
      expect(rusak.valid, isFalse);
      expect(rusak.galat, contains('JSON yang valid'));

      final kosong = service.baca('   ');
      expect(kosong.valid, isFalse);
      expect(kosong.galat, contains('kosong'));

      final teks = service.baca('halo dunia');
      expect(teks.valid, isFalse);
      expect(teks.galat, contains('JSON yang valid'));

      final daftar = service.baca('[]');
      expect(daftar.valid, isFalse);
      expect(daftar.galat, contains('bukan objek JSON'));
    });

    test('bukan cadangan MONEVA / versi format salah ditolak', () async {
      final db = await _buka();
      addTearDown(db.close);
      final service = CadanganService(db);

      final asing = service.baca('{"format":"backup-lain","tabel":{}}');
      expect(asing.valid, isFalse);
      expect(asing.galat, contains('bukan cadangan MONEVA'));

      final tanpaVersi = service.baca('{"format":"moneva-backup"}');
      expect(tanpaVersi.valid, isFalse);
      expect(tanpaVersi.galat, contains('Versi format'));

      final nol = service.baca('{"format":"moneva-backup","versi_format":0}');
      expect(nol.valid, isFalse);
      expect(nol.galat, contains('Versi format'));

      final masaDepan = service.baca(
        '{"format":"moneva-backup","versi_format":99}',
      );
      expect(masaDepan.valid, isFalse);
      expect(masaDepan.galat, contains('v99'));
      expect(masaDepan.galat, contains('v$versiCadangan'));
    });

    test('tabel hilang / field wajib hilang ditolak', () async {
      final db = await _buka();
      addTearDown(db.close);
      await _isiContoh(db);
      final teks = await CadanganService(db).ekspor(await _userId(db));

      // Tabel hilang.
      final objek = _uraikan(teks);
      (objek['tabel']! as Map).remove('t_peringatan');
      final tanpaTabel = CadanganService(db).baca(_json(objek));
      expect(tanpaTabel.valid, isFalse);
      expect(tanpaTabel.galat, contains('t_peringatan'));

      // Field wajib hilang.
      final objek2 = _uraikan(teks);
      final barisTransaksi =
          (objek2['tabel']! as Map)['t_transaksi']! as List;
      (barisTransaksi.first! as Map).remove('tanggal');
      final tanpaField = CadanganService(db).baca(_json(objek2));
      expect(tanpaField.valid, isFalse);
      expect(tanpaField.galat, contains('field wajib'));
      expect(tanpaField.galat, contains('tanggal'));

      // id bukan angka.
      final objek3 = _uraikan(teks);
      ((objek3['tabel']! as Map)['t_user']! as List).first['id'] = 'abc';
      final idRusak = CadanganService(db).baca(_json(objek3));
      expect(idRusak.valid, isFalse);
      expect(idRusak.galat, contains('id yang valid'));
    });

    test('galat validasi TIDAK menyentuh data yang ada', () async {
      final db = await _buka();
      addTearDown(db.close);
      await _isiContoh(db);
      final sebelum = await _hitung(db);

      final hasil = CadanganService(db).baca('{rusak total');
      expect(hasil.valid, isFalse);
      expect(await _hitung(db), sebelum);
    });
  });

  group('mode Gabung', () {
    test('id lama dilewati, id baru masuk', () async {
      final asal = await _buka();
      addTearDown(asal.close);
      await _isiContoh(asal);
      final teks = await CadanganService(asal).ekspor(await _userId(asal));

      final tujuan = await _buka();
      addTearDown(tujuan.close);
      final uid2 = await _userId(tujuan);
      // id 1 sudah terpakai dompet default di HP tujuan.
      final dompetLama = await tujuan.dompetDao.pastikanDefault(uid2);
      expect(dompetLama, 1);

      final hasil = CadanganService(tujuan).baca(teks);
      final impor = await CadanganService(tujuan).impor(
        isi: hasil.isi!,
        mode: ModeImpor.gabung,
      );

      expect(impor.dilewati['t_dompet'], 1,
          reason: 'id dompet 1 sudah terpakai di HP tujuan');
      expect(impor.masuk['t_dompet'], 1, reason: 'id dompet 2 (GoPay) masuk');
      expect(impor.dilewati['t_user'], 1, reason: 'id 1 sudah dipakai');
      expect(impor.masuk['t_user'], 0);

      final users = await tujuan.userDao.all();
      expect(users.length, 1, reason: 'id bentrok = baris lama dipertahankan');
      expect(users.first['email'], isNull, reason: 'akun lama tetap di HP');

      // Kategori bawaan id 1..9 juga bentrok -> dilewati, custom tetap masuk.
      expect(impor.dilewati['t_kategori'], 9);
      expect(impor.masuk['t_kategori'], 1);
      expect(await tujuan.kategoriDao.jumlahCustom(uid2), 1);
    });
  });

  group('transaksional', () {
    test('gagal di tengah -> rollback, data lama utuh', () async {
      final db = await _buka();
      addTearDown(db.close);
      await _isiContoh(db);
      final sebelum = await _hitung(db);

      final teks = await CadanganService(db).ekspor(await _userId(db));
      final hasil = CadanganService(db).baca(teks);
      expect(hasil.valid, isTrue, reason: hasil.galat);

      // Sisipkan nilai yang tidak bisa di-bind SQLite di baris TERAKHIR -
      // lolos validasi skema tapi bikin insert gagal di tengah transaksi.
      final isi = hasil.isi!;
      isi.tabel['t_peringatan']!.first['level'] = <String, Object?>{'x': 1};

      await expectLater(
        CadanganService(db).impor(isi: isi, mode: ModeImpor.ganti),
        throwsA(anything),
      );

      expect(
        await _hitung(db),
        sebelum,
        reason: 'rollback penuh: tidak boleh ada setengah data',
      );
      // Data utama tetap terbaca normal.
      final transaksi = await db.transaksiDao.all();
      expect(transaksi.any((t) => t['deskripsi'] == 'kopi susu'), isTrue);
    });
  });
}

/// util: decode + encode JSON buat memanipulasi isi file di tes.
Map<String, Object?> _uraikan(String teks) =>
    Map<String, Object?>.from(jsonDecode(teks) as Map);

String _json(Map<String, Object?> objek) => jsonEncode(objek);
