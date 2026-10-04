import 'base_dao.dart';

/// DAO t_transaksi - kolom persis PRD bagian 5.
/// sumber_prediksi: 'model' | 'keyword' | 'manual' (PRD bagian 8).
class TransaksiDao extends BaseDao {
  TransaksiDao(Database db) : super(db, 't_transaksi');

  /// Semua transaksi user, terbaru dulu (L08 kartu "Terakhir" + cek kosong).
  Future<List<Map<String, Object?>>> byUser(int userId) => db.query(
    table,
    where: 'user_id = ?',
    whereArgs: [userId],
    orderBy: 'tanggal DESC, id DESC',
  );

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

  /// Kolom t_transaksi buat tulis balik (insert undo / update) - kolom join
  /// (kategori_nama, warna, ...) ga ikut.
  static const List<String> kolomAsli = [
    'id',
    'user_id',
    'kategori_id',
    'dompet_id',
    'jenis',
    'nominal',
    'deskripsi',
    'tanggal',
    'sumber_prediksi',
    'confidence',
  ];

  static const String _join =
      'LEFT JOIN t_kategori k ON k.id = t.kategori_id '
      'LEFT JOIN t_dompet d ON d.id = t.dompet_id';

  /// L10 Riwayat: transaksi + nama/warna/icon kategori + nama dompet.
  Future<List<Map<String, Object?>>> riwayat(int userId) => db.rawQuery(
    'SELECT t.*, k.nama AS kategori_nama, k.warna AS kategori_warna, '
    'k.icon_key AS kategori_icon_key, d.nama AS dompet_nama '
    'FROM $table t $_join '
    'WHERE t.user_id = ? ORDER BY t.tanggal DESC, t.id DESC',
    [userId],
  );

  /// L11 Detail: satu baris + nama/warna kategori + nama dompet.
  Future<Map<String, Object?>?> detail(int id) async {
    final rows = await db.rawQuery(
      'SELECT t.*, k.nama AS kategori_nama, k.warna AS kategori_warna, '
      'k.icon_key AS kategori_icon_key, d.nama AS dompet_nama '
      'FROM $table t $_join WHERE t.id = ? LIMIT 1',
      [id],
    );
    return rows.isEmpty ? null : rows.first;
  }
}
