import 'base_dao.dart';

/// DAO t_user - kolom persis PRD bagian 5, plus auth T03:
/// `password_hash` (format sha256$salt$hex, lihat core/utils/password_hash.dart)
/// dan `sesi_aktif` (penanda user yang sedang login lokal).
class UserDao extends BaseDao {
  UserDao(Database db) : super(db, 't_user');

  Future<Map<String, Object?>?> byEmail(String email) async {
    final rows = await db.query(
      table,
      where: 'email = ?',
      whereArgs: [email],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  /// id user yang sesinya aktif (dipakai Splash buat skip ke Beranda),
  /// null kalau belum ada yang login.
  Future<int?> sesiAktifId() async {
    final rows = await db.query(table, where: 'sesi_aktif = 1', limit: 1);
    return rows.isEmpty ? null : rows.first['id'] as int?;
  }

  /// Baris user yang sesinya aktif (L03 baca status onboarding), null kalau
  /// belum ada yang login.
  Future<Map<String, Object?>?> sesiAktif() async {
    final rows = await db.query(table, where: 'sesi_aktif = 1', limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  /// Simpan pilihan L03 ke t_user.status ('mahasiswa' | 'umum').
  Future<int> simpanStatus(int userId, String status) =>
      update(userId, {'status': status});

  /// Preferensi L05 (t_user.tema: teal/navy/pink).
  Future<int> simpanTema(int userId, String tema) =>
      update(userId, {'tema': tema});

  /// Preferensi L06 (t_user.bahasa: id-santai/id-formal/en).
  Future<int> simpanBahasa(int userId, String bahasa) =>
      update(userId, {'bahasa': bahasa});

  /// Preferensi L13 (t_user.izin_notifikasi, default 1 = on).
  Future<int> simpanNotifikasi(int userId, bool diizinkan) =>
      update(userId, {'izin_notifikasi': diizinkan ? 1 : 0});

  /// Daftar akun email + hash, langsung buka sesi. Return id user.
  Future<int> daftar({
    required String email,
    required String passwordHash,
    String? nama,
  }) async {
    await tutupSesi();
    return insert({
      'email': email,
      'nama': nama,
      'password_hash': passwordHash,
      'sesi_aktif': 1,
      'dibuat_pada': DateTime.now().toIso8601String(),
    });
  }

  /// Mode tamu: buat user_id tanpa email dan tanpa password.
  Future<int> tamu() async {
    await tutupSesi();
    return insert({
      'email': null,
      'password_hash': null,
      'sesi_aktif': 1,
      'dibuat_pada': DateTime.now().toIso8601String(),
    });
  }

  /// Buka sesi untuk login (satu sesi aktif saja, sisanya dimatikan).
  Future<void> bukaSesi(int userId) async {
    await tutupSesi();
    await update(userId, {'sesi_aktif': 1});
  }

  Future<void> tutupSesi() => db.update(table, {'sesi_aktif': 0});
}
