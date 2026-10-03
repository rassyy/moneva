import 'base_dao.dart';

/// DAO t_profil_keuangan - kolom persis PRD bagian 5 (hasil K-Means).
class ProfilKeuanganDao extends BaseDao {
  ProfilKeuanganDao(Database db) : super(db, 't_profil_keuangan');

  Future<Map<String, Object?>?> byUser(int userId) async {
    final rows = await db.query(
      table,
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }
}
