import 'base_dao.dart';

/// DAO t_jawaban_kuis - kolom persis PRD bagian 5 (kuis 12 soal, Q1..Q12).
class JawabanKuisDao extends BaseDao {
  JawabanKuisDao(Database db) : super(db, 't_jawaban_kuis');

  Future<List<Map<String, Object?>>> byUser(int userId) =>
      db.query(table, where: 'user_id = ?', whereArgs: [userId], orderBy: 'id');

  /// Simpan bertahap per soal (upsert): satu baris per user + kode pertanyaan.
  Future<void> simpan(
    int userId,
    String kode, {
    double? nominal,
    String? pilihan,
  }) async {
    final lama = await db.query(
      table,
      where: 'user_id = ? AND kode_pertanyaan = ?',
      whereArgs: [userId, kode],
      limit: 1,
    );
    if (lama.isEmpty) {
      await insert({
        'user_id': userId,
        'kode_pertanyaan': kode,
        'jawaban_nominal': nominal,
        'jawaban_pilihan': pilihan,
      });
    } else {
      await db.update(
        table,
        {'jawaban_nominal': nominal, 'jawaban_pilihan': pilihan},
        where: 'id = ?',
        whereArgs: [lama.first['id']],
      );
    }
  }

  /// Buang jawaban (dipakai "Lewati" dan ganti jawaban jadi kosong).
  Future<void> hapus(int userId, String kode) => db.delete(
    table,
    where: 'user_id = ? AND kode_pertanyaan = ?',
    whereArgs: [userId, kode],
  );

  Future<void> hapusSemua(int userId) =>
      db.delete(table, where: 'user_id = ?', whereArgs: [userId]);
}
