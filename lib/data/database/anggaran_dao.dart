import 'base_dao.dart';

/// DAO t_anggaran - kolom persis PRD bagian 5 (periode 'YYYY-MM').
/// Satu baris per (user, kategori, periode): dipakai L12 Anggaran (T11).
class AnggaranDao extends BaseDao {
  AnggaranDao(Database db) : super(db, 't_anggaran');

  Future<List<Map<String, Object?>>> periode(int userId, String periodeBulan) =>
      db.query(
        table,
        where: 'user_id = ? AND periode = ?',
        whereArgs: [userId, periodeBulan],
        orderBy: 'id',
      );

  /// Satu baris anggaran untuk satu kategori pada satu periode.
  Future<Map<String, Object?>?> byKategori(
    int userId,
    int kategoriId,
    String periodeBulan,
  ) async {
    final rows = await db.query(
      table,
      where: 'user_id = ? AND kategori_id = ? AND periode = ?',
      whereArgs: [userId, kategoriId, periodeBulan],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  /// Batas kategori di periode itu sudah ada? (biar ga dobel baris).
  Future<bool> sudahAda(int userId, int kategoriId, String periodeBulan) async =>
      await byKategori(userId, kategoriId, periodeBulan) != null;

  /// Simpan batas: insert kalau baru, update kalau barisnya udah ada.
  /// Return id baris t_anggaran (dipakai t_peringatan.anggaran_id).
  Future<int> simpanBatas({
    required int userId,
    required int kategoriId,
    required String periodeBulan,
    required double batasNominal,
  }) async {
    final lama = await byKategori(userId, kategoriId, periodeBulan);
    if (lama == null) {
      return insert({
        'user_id': userId,
        'kategori_id': kategoriId,
        'periode': periodeBulan,
        'batas_nominal': batasNominal,
      });
    }
    final id = lama['id']! as int;
    await update(id, {'batas_nominal': batasNominal});
    return id;
  }

  /// Hapus batas satu kategori (dipakai tombol "Hapus batas" di sheet L12).
  Future<int> hapusBatas(int id) => delete(id);

  /// Hapus semua anggaran user pada satu periode (dipakai saat periode kosong).
  Future<int> hapusPeriode(int userId, String periodeBulan) => db.delete(
    table,
    where: 'user_id = ? AND periode = ?',
    whereArgs: [userId, periodeBulan],
  );
}