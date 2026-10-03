import 'base_dao.dart';

/// DAO t_anggaran - kolom persis PRD bagian 5 (periode 'YYYY-MM').
class AnggaranDao extends BaseDao {
  AnggaranDao(Database db) : super(db, 't_anggaran');

  Future<List<Map<String, Object?>>> periode(int userId, String periodeBulan) =>
      db.query(
        table,
        where: 'user_id = ? AND periode = ?',
        whereArgs: [userId, periodeBulan],
        orderBy: 'id',
      );
}
