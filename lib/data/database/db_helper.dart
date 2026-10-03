// MONEVA - pembuka database, skema 9 tabel, migrasi, seed kategori bawaan.
// Skema SQL persis PRD bagian 5 (nama + tipe kolom tidak boleh berubah),
// kecuali tambahan auth T03 di t_user: password_hash + sesi_aktif.
// Perubahan kolom = tambah versi dbVersion + langkah di _onUpgrade.

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'anggaran_dao.dart';
import 'dompet_dao.dart';
import 'hutang_piutang_dao.dart';
import 'jawaban_kuis_dao.dart';
import 'kategori_dao.dart';
import 'peringatan_dao.dart';
import 'profil_keuangan_dao.dart';
import 'transaksi_dao.dart';
import 'user_dao.dart';

class DbHelper {
  DbHelper._(this.db)
    : userDao = UserDao(db),
      jawabanKuisDao = JawabanKuisDao(db),
      profilKeuanganDao = ProfilKeuanganDao(db),
      kategoriDao = KategoriDao(db),
      transaksiDao = TransaksiDao(db),
      dompetDao = DompetDao(db),
      anggaranDao = AnggaranDao(db),
      hutangPiutangDao = HutangPiutangDao(db),
      peringatanDao = PeringatanDao(db);

  static const int dbVersion = 2;
  static const String dbName = 'moneva.db';

  final Database db;
  final UserDao userDao;
  final JawabanKuisDao jawabanKuisDao;
  final ProfilKeuanganDao profilKeuanganDao;
  final KategoriDao kategoriDao;
  final TransaksiDao transaksiDao;
  final DompetDao dompetDao;
  final AnggaranDao anggaranDao;
  final HutangPiutangDao hutangPiutangDao;
  final PeringatanDao peringatanDao;

  /// Buka DB lama atau buat baru (onCreate sekali: skema + seed kategori).
  /// [path] diisi hanya untuk tes (inMemoryDatabasePath).
  static Future<DbHelper> open({String? path}) async {
    final dbPath = path ?? p.join(await getDatabasesPath(), dbName);
    final db = await openDatabase(
      dbPath,
      version: dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return DbHelper._(db);
  }

  Future<void> close() => db.close();

  static Future<void> _onCreate(Database db, int version) async {
    for (final sql in _skema) {
      await db.execute(sql);
    }
    await _seedKategoriBawaan(db);
  }

  static Future<void> _onUpgrade(Database db, int from, int to) async {
    // T03: auth lokal - hash password + penanda sesi login di t_user.
    if (from < 2) {
      await db.execute('ALTER TABLE t_user ADD COLUMN password_hash TEXT');
      await db.execute(
        'ALTER TABLE t_user ADD COLUMN sesi_aktif INTEGER DEFAULT 0',
      );
    }
  }

  /// 9 kategori bawaan (DESIGN.md 3.4 warna, 9 ikon wajib pool DESIGN.md 9).
  /// is_bawaan = 1, user_id NULL. kata_kunci kosong: kategori bawaan
  /// diprediksi model TFLite, bukan keyword (lihat lib/ai/keyword_rule.dart).
  static const List<Map<String, String>> kategoriBawaanSeed = [
    {
      'nama': 'Makanan & Minuman',
      'warna': '#F59E0B',
      'icon_key': 'piring-garpu',
    },
    {'nama': 'Transportasi', 'warna': '#3B82F6', 'icon_key': 'mobil'},
    {'nama': 'Hiburan', 'warna': '#8B5CF6', 'icon_key': 'film'},
    {'nama': 'Belanja Online', 'warna': '#EC4899', 'icon_key': 'tas'},
    {'nama': 'Kuliah', 'warna': '#6366F1', 'icon_key': 'buku'},
    {'nama': 'Kos & Tempat Tinggal', 'warna': '#14B8A6', 'icon_key': 'rumah'},
    {'nama': 'Tagihan & Langganan', 'warna': '#EF4444', 'icon_key': 'tag'},
    {'nama': 'Kesehatan', 'warna': '#22C55E', 'icon_key': 'pil'},
    {'nama': 'Lainnya', 'warna': '#6B7280', 'icon_key': 'titik-tiga'},
  ];

  static Future<void> _seedKategoriBawaan(Database db) async {
    final jumlah = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM t_kategori'),
    );
    if (jumlah != 0) return;
    for (final k in kategoriBawaanSeed) {
      await db.insert('t_kategori', {
        'user_id': null,
        'nama': k['nama'],
        'warna': k['warna'],
        'icon_key': k['icon_key'],
        'kata_kunci': '',
        'is_bawaan': 1,
        'is_hidden': 0,
      });
    }
  }

  static const List<String> _skema = [
    '''
CREATE TABLE t_user (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  email TEXT, nama TEXT, status TEXT,
  tema TEXT DEFAULT 'teal', bahasa TEXT DEFAULT 'id',
  izin_notifikasi INTEGER DEFAULT 1,
  dibuat_pada TEXT,
  password_hash TEXT, sesi_aktif INTEGER DEFAULT 0
)''',
    '''
CREATE TABLE t_jawaban_kuis (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER, kode_pertanyaan TEXT,
  jawaban_nominal REAL, jawaban_pilihan TEXT,
  FOREIGN KEY (user_id) REFERENCES t_user(id)
)''',
    '''
CREATE TABLE t_profil_keuangan (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER, hasil_kmeans TEXT, skor_sensitivitas REAL,
  batas_aman_per_bulan REAL, target_nabung REAL,
  FOREIGN KEY (user_id) REFERENCES t_user(id)
)''',
    '''
CREATE TABLE t_kategori (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER,
  nama TEXT, warna TEXT, icon_key TEXT,
  kata_kunci TEXT,
  is_bawaan INTEGER DEFAULT 0, is_hidden INTEGER DEFAULT 0
)''',
    '''
CREATE TABLE t_transaksi (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER, kategori_id INTEGER, dompet_id INTEGER,
  jenis TEXT,
  nominal REAL, deskripsi TEXT, tanggal TEXT,
  sumber_prediksi TEXT,
  confidence REAL,
  FOREIGN KEY (user_id) REFERENCES t_user(id)
)''',
    '''
CREATE TABLE t_dompet (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER, nama TEXT, saldo_awal REAL, is_default INTEGER DEFAULT 0
)''',
    '''
CREATE TABLE t_anggaran (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER, kategori_id INTEGER, periode TEXT,
  batas_nominal REAL
)''',
    '''
CREATE TABLE t_hutang_piutang (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER, arah TEXT,
  nama_pihak TEXT, nominal REAL, dibayar REAL DEFAULT 0,
  tanggal_jatuh_tempo TEXT, status TEXT DEFAULT 'berjalan'
)''',
    '''
CREATE TABLE t_peringatan (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER, anggaran_id INTEGER, kategori_id INTEGER,
  level TEXT,
  persen_pemakaian REAL, sudah_dibaca INTEGER DEFAULT 0,
  dibuat_pada TEXT
)''',
  ];
}
