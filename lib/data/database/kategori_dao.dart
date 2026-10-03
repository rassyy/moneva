import 'base_dao.dart';

/// DAO t_kategori - kolom persis PRD bagian 5.
/// 9 baris bawaan (user_id NULL, is_bawaan 1) sudah di-seed DbHelper.
class KategoriDao extends BaseDao {
  KategoriDao(Database db) : super(db, 't_kategori');

  Future<List<Map<String, Object?>>> bawaan() =>
      db.query(table, where: 'is_bawaan = 1', orderBy: 'id');

  Future<List<Map<String, Object?>>> milikUser(int userId) =>
      db.query(table, where: 'user_id = ?', whereArgs: [userId], orderBy: 'id');
}
