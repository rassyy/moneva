import 'base_dao.dart';

/// DAO t_peringatan - kolom persis PRD bagian 5.
/// level: 'waspada' | 'bahaya' | 'lewat'.
class PeringatanDao extends BaseDao {
  PeringatanDao(Database db) : super(db, 't_peringatan');

  Future<List<Map<String, Object?>>> belumDibaca(int userId) => db.query(
    table,
    where: 'user_id = ? AND sudah_dibaca = 0',
    whereArgs: [userId],
    orderBy: 'dibuat_pada DESC',
  );
}
