// T03 - uji auth lokal di t_user lewat UserDao:
// daftar (hash, bukan password polos), masuk (cocokkan hash), tamu, sesi.

import 'package:flutter_test/flutter_test.dart';
import 'package:moneva/core/utils/password_hash.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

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

  test('daftar simpan hash, bukan password polos', () async {
    final hash = PasswordHash.hash('rahasia123');
    final id = await helper.userDao.daftar(
      email: 'budi@kampus.ac.id',
      passwordHash: hash,
    );

    final row = await helper.userDao.byEmail('budi@kampus.ac.id');
    expect(row?['id'], id);
    expect(row?['password_hash'], hash);
    expect((row?['password_hash'] as String).contains('rahasia123'), isFalse);
    expect(PasswordHash.cocok('rahasia123', row!['password_hash']! as String), isTrue);
    expect(PasswordHash.cocok('salah', row['password_hash']! as String), isFalse);
  });

  test('satu sesi aktif: login kedua mematikan sesi pertama', () async {
    final userDao = helper.userDao;
    final a = await userDao.daftar(email: 'a@x.id', passwordHash: PasswordHash.hash('aaaaaa'));
    expect(await userDao.sesiAktifId(), a);

    final b = await userDao.daftar(email: 'b@x.id', passwordHash: PasswordHash.hash('bbbbbb'));
    expect(await userDao.sesiAktifId(), b);

    await userDao.bukaSesi(a);
    expect(await userDao.sesiAktifId(), a);

    await userDao.tutupSesi();
    expect(await userDao.sesiAktifId(), isNull);
  });

  test('tamu bikin user_id tanpa email', () async {
    final id = await helper.userDao.tamu();
    final row = await helper.userDao.byId(id);
    expect(row?['email'], isNull);
    expect(row?['password_hash'], isNull);
    expect(row?['dibuat_pada'], isNotNull);
    expect(await helper.userDao.sesiAktifId(), id);
    expect(await helper.userDao.byEmail('budi@kampus.ac.id'), isNull);
  });

  test('migrasi v1 -> v2 nambah kolom auth di DB lama', () async {
    // Skema v1 (tanpa kolom auth) dibuat manual, lalu dibuka ulang dengan versi 2.
    final path = 'test_migrasi_v2.db';
    await databaseFactory.deleteDatabase(path);
    final lama = await openDatabase(
      path,
      version: 1,
      onCreate: (db, _) => db.execute('''
CREATE TABLE t_user (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  email TEXT, nama TEXT, status TEXT,
  tema TEXT DEFAULT 'teal', bahasa TEXT DEFAULT 'id',
  izin_notifikasi INTEGER DEFAULT 1,
  dibuat_pada TEXT
)'''),
    );
    await lama.insert('t_user', {'email': 'lama@x.id'});
    await lama.close();

    final helperV2 = await DbHelper.open(path: path);
    final info = await helperV2.db.rawQuery('PRAGMA table_info(t_user)');
    final kolom = [for (final c in info) c['name']];
    expect(kolom, contains('password_hash'));
    expect(kolom, contains('sesi_aktif'));
    final row = await helperV2.userDao.byEmail('lama@x.id');
    expect(row?['password_hash'], isNull);
    expect(row?['sesi_aktif'], 0);
    await helperV2.close();
    await databaseFactory.deleteDatabase(path);
  });
}
