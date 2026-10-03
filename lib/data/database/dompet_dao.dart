import 'base_dao.dart';

/// DAO t_dompet - kolom persis PRD bagian 5.
class DompetDao extends BaseDao {
  DompetDao(Database db) : super(db, 't_dompet');

  Future<List<Map<String, Object?>>> byUser(int userId) =>
      db.query(table, where: 'user_id = ?', whereArgs: [userId], orderBy: 'id');
}
