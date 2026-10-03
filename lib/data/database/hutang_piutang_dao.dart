import 'base_dao.dart';

/// DAO t_hutang_piutang - kolom persis PRD bagian 5.
/// arah: 'hutang' | 'piutang', status default 'berjalan'.
class HutangPiutangDao extends BaseDao {
  HutangPiutangDao(Database db) : super(db, 't_hutang_piutang');

  Future<List<Map<String, Object?>>> berjalan(int userId) => db.query(
    table,
    where: "user_id = ? AND status = 'berjalan'",
    whereArgs: [userId],
    orderBy: 'tanggal_jatuh_tempo',
  );
}
