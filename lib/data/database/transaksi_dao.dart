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

  /// Gerak bersih per dompet (L14): masuk dikurangi keluar. Dompet tanpa
  /// transaksi tidak muncul di hasil, jadi saldo = saldo_awal + gerak.
  Future<Map<int, double>> gerakPerDompet(int userId) async {
    final rows = await db.rawQuery(
      'SELECT dompet_id, '
      "SUM(CASE WHEN jenis = 'masuk' THEN nominal ELSE -nominal END) AS gerak "
      'FROM $table WHERE user_id = ? AND dompet_id IS NOT NULL '
      'GROUP BY dompet_id',
      [userId],
    );

    final hasil = <int, double>{};
    for (final r in rows) {
      final id = (r['dompet_id'] as num?)?.toInt();
      if (id == null) continue;
      hasil[id] = (r['gerak'] as num?)?.toDouble() ?? 0;
    }
    return hasil;
  }

  /// Jumlah transaksi yang masih nunjuk dompet ini - buat dialog hapus L14.
  Future<int> jumlahDiDompet(int dompetId) async {
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $table WHERE dompet_id = ?',
      [dompetId],
    );
    return (rows.first['c'] as int?) ?? 0;
  }

/// Pindahkan SEMUA transaksi satu dompet ke dompet lain. Dipakai L14 waktu
  /// dompet dihapus: transaksinya tidak ikut terhapus, cuma pindah ke dompet
  /// default (kartu task T13).
  Future<int> pindahSemuaKeDompet({
    required int dariDompetId,
    required int keDompetId,
  }) =>
      db.update(
        table,
        {'dompet_id': keDompetId},
        where: 'dompet_id = ?',
        whereArgs: [dariDompetId],
      );

  /// Id transaksi satu dompet - disimpan sebelum hapus biar aksi undo di toast
  /// bisa mengembalikan transaksi itu ke dompet yang dikembalikan
  /// (DESIGN 5.15: toast dengan aksi undo).
  Future<List<int>> idDiDompet(int dompetId) async {
    final rows = await db.rawQuery(
      'SELECT id FROM $table WHERE dompet_id = ? ORDER BY id',
      [dompetId],
    );
    return rows.map((r) => r['id']! as int).toList();
  }

  /// Kembalikan daftar transaksi tertentu ke dompet (undo hapus dompet L14).
  Future<void> kembalikanKeDompet({
    required List<int> transaksiIds,
    required int dompetId,
  }) async {
    if (transaksiIds.isEmpty) return;
    final placeholders = List.filled(transaksiIds.length, '?').join(', ');
    await db.rawUpdate(
      'UPDATE $table SET dompet_id = ? WHERE id IN ($placeholders)',
[dompetId, ...transaksiIds],
    );
  }
}
