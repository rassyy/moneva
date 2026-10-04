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

  /// Tambah atau perbarui profil keuangan user (dipakai T18 K-Means, dan
  /// "Ulangi Kuis" di L13 buat nyimpen hasil baru).
  Future<int> simpan({
    required int userId,
    required String hasilKmeans,
    required double skorSensitivitas,
    required double batasAmanPerBulan,
    required double targetNabung,
  }) async {
    final lama = await byUser(userId);
    final baris = <String, Object?>{
      'hasil_kmeans': hasilKmeans,
      'skor_sensitivitas': skorSensitivitas,
      'batas_aman_per_bulan': batasAmanPerBulan,
      'target_nabung': targetNabung,
    };
    if (lama == null) return insert({'user_id': userId, ...baris});
    final id = lama['id']! as int;
    await update(id, baris);
    return id;
  }

  /// Buang profil keuangan user (dipakai "Ulangi Kuis" di L13).
  Future<int> hapus(int userId) => db.delete(
    table,
    where: 'user_id = ?',
    whereArgs: [userId],
  );
}