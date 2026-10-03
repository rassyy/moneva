import 'base_dao.dart';

/// DAO t_jawaban_kuis - kolom persis PRD bagian 5 (kuis 12 soal, Q1..Q12).
class JawabanKuisDao extends BaseDao {
  JawabanKuisDao(Database db) : super(db, 't_jawaban_kuis');

  Future<List<Map<String, Object?>>> byUser(int userId) =>
      db.query(table, where: 'user_id = ?', whereArgs: [userId], orderBy: 'id');
}
