import 'base_dao.dart';

/// DAO t_kategori - kolom persis PRD bagian 5.
/// 9 baris bawaan (user_id NULL, is_bawaan 1) sudah di-seed DbHelper.
class KategoriDao extends BaseDao {
  KategoriDao(Database db) : super(db, 't_kategori');

  Future<List<Map<String, Object?>>> bawaan() =>
      db.query(table, where: 'is_bawaan = 1', orderBy: 'id');

  Future<List<Map<String, Object?>>> milikUser(int userId) =>
      db.query(table, where: 'user_id = ?', whereArgs: [userId], orderBy: 'id');

  /// Semua kategori: bawaan dulu, lalu custom (L18 dua grup).
  Future<List<Map<String, Object?>>> semua(int userId) async => [
        ...await bawaan(),
        ...await milikUser(userId),
      ];

  /// Jumlah kategori custom user - buat counter "n dari 20" dan batas 20.
  Future<int> jumlahCustom(int userId) async {
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $table WHERE user_id = ? AND is_bawaan = 0',
      [userId],
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  /// Sembunyikan / tampilkan kategori (is_hidden).
  /// Berlaku untuk bawaan dan custom alike (DESIGN L18 butir 2: kategori bawaan
  /// tidak bisa diubah/dihapus, hanya bisa disembunyikan dari picker).
  Future<int> setHidden(int id, bool tersembunyi) => db.update(
        table,
        {'is_hidden': tersembunyi ? 1 : 0},
        where: 'id = ?',
        whereArgs: [id],
      );

  /// Ada kategori lain (bawaan atau custom user) dengan nama yang sama?
  /// Case-insensitive (kartu task T16). [kecualiId] = id yang sedang diedit.
  Future<bool> namaSudahDipakai(
    String nama, {
    required int userId,
    int? kecualiId,
  }) async {
    final bersih = nama.trim().toLowerCase();
    if (bersih.isEmpty) return false;
    final rows = await db.rawQuery(
      'SELECT id FROM $table '
      'WHERE LOWER(TRIM(nama)) = ? AND (user_id IS NULL OR user_id = ?) '
      'AND (? IS NULL OR id != ?)',
      [bersih, userId, kecualiId, kecualiId],
    );
    return rows.isNotEmpty;
  }

  /// Berapa transaksi yang masih menunjuk satu kategori (L18 hapus aman).
  Future<int> jumlahTransaksi(int kategoriId) async {
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM t_transaksi WHERE kategori_id = ?',
      [kategoriId],
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  /// Map kategori_id -> jumlah transaksi, buat semua baris sekaligus
  /// (satu query, bukan N+1 per kategori).
  Future<Map<int, int>> jumlahTransaksiSemua(List<int> kategoriIds) async {
    if (kategoriIds.isEmpty) return const {};
    final placeholders = List.filled(kategoriIds.length, '?').join(', ');
    final rows = await db.rawQuery(
      'SELECT kategori_id, COUNT(*) AS c FROM t_transaksi '
      'WHERE kategori_id IN ($placeholders) GROUP BY kategori_id',
      kategoriIds,
    );
    final hasil = <int, int>{};
    for (final r in rows) {
      final id = (r['kategori_id'] as num?)?.toInt();
      if (id != null) hasil[id] = (r['c'] as int?) ?? 0;
    }
    return hasil;
  }
}