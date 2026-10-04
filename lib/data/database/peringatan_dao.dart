import 'base_dao.dart';

/// DAO t_peringatan - kolom persis PRD bagian 5.
/// level: 'waspada' | 'bahaya' | 'lewat'.
///
/// Satu kategori satu bulan = satu baris. Kuncinya [anggaranId] (baris
/// t_anggaran yang unik per user + kategori + periode), jadi refresh
/// berulang ga nambah baris - cuma level/persen yang naik (lihat
/// [WarningAnggaran.terapkan] di features/anggaran/anggaran_model.dart).
class PeringatanDao extends BaseDao {
  PeringatanDao(Database db) : super(db, 't_peringatan');

  Future<List<Map<String, Object?>>> belumDibaca(int userId) => db.query(
    table,
    where: 'user_id = ? AND sudah_dibaca = 0',
    whereArgs: [userId],
    orderBy: 'dibuat_pada DESC',
  );

  /// Semua peringatan user (L12 butuh level tersimpan per kategori).
  Future<List<Map<String, Object?>>> byUser(int userId) => db.query(
    table,
    where: 'user_id = ?',
    whereArgs: [userId],
    orderBy: 'id',
  );

  /// Peringatan milik satu baris anggaran (= satu kategori satu bulan).
  Future<Map<String, Object?>?> byAnggaran(int anggaranId) async {
    final rows = await db.query(
      table,
      where: 'anggaran_id = ?',
      whereArgs: [anggaranId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> tandaiDibaca(int id) => update(id, {'sudah_dibaca': 1});

  Future<int> tandaiSemuaDibaca(int userId) =>
      db.update(table, {'sudah_dibaca': 1}, where: 'user_id = ?', whereArgs: [userId]);
}