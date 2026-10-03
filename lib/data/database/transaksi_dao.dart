import 'base_dao.dart';

/// DAO t_transaksi - kolom persis PRD bagian 5.
/// sumber_prediksi: 'model' | 'keyword' | 'manual' (PRD bagian 8).
class TransaksiDao extends BaseDao {
  TransaksiDao(Database db) : super(db, 't_transaksi');

  Future<List<Map<String, Object?>>> rentangTanggal(
    int userId,
    String mulai,
    String sampai,
  ) => db.query(
    table,
    where: 'user_id = ? AND tanggal >= ? AND tanggal <= ?',
    whereArgs: [userId, mulai, sampai],
    orderBy: 'tanggal DESC, id DESC',
  );
}
