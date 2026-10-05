import 'base_dao.dart';

/// DAO t_dompet - kolom persis PRD bagian 5.
/// Columns: user_id, nama, saldo_awal, is_default.
///
/// Aturan L14 (DESIGN.md bagian 6 L14): selalu ada satu dompet default -
/// "Dompet Utama" di-seed saat user pertama punya dompet. Transaksi yang
/// masih nunjuk dompet dihapus pindah ke dompet default, bukan ikut terhapus
/// (lihat [pindahTransaksiKe] di TransaksiDao).
class DompetDao extends BaseDao {
  DompetDao(Database db) : super(db, 't_dompet');

  Future<List<Map<String, Object?>>> byUser(int userId) =>
      db.query(table, where: 'user_id = ?', whereArgs: [userId], orderBy: 'id');

  Future<Map<String, Object?>?> defaultUser(int userId) async {
    final rows = await db.query(
      table,
      where: 'user_id = ? AND is_default = 1',
      whereArgs: [userId],
      orderBy: 'id',
      limit: 1,
    );
    if (rows.isNotEmpty) return rows.first;
    // Tidak ada yang ditandai default: pakai id paling awal biar ui tetap
    // punya rujukan untuk pindahin transaksi.
    final semua = await byUser(userId);
    return semua.isEmpty ? null : semua.first;
  }

  /// Seed "Dompet Utama" kalau user belum punya dompet sama sekali, lalu
  /// pastikan tepat satu baris is_default = 1.
  ///
  /// Cek + tulis dibungkus satu transaksi DB: L14 dipanggil dari [muat] yang
  /// bisa jalan barengan (mis. `onInit` + refresh), tanpa transaksi dua
  /// pemanggilan bisa sama-sama lihat tabel kosong lalu seed dua "Dompet Utama".
  Future<int> pastikanDefault(
    int userId, {
    String nama = 'Dompet Utama',
    double saldoAwal = 0,
  }) {
    return db.transaction<int>((txn) async {
      final semua = await txn.query(
        table,
        where: 'user_id = ?',
        whereArgs: [userId],
        orderBy: 'id',
      );

      if (semua.isEmpty) {
        return txn.insert(table, {
          'user_id': userId,
          'nama': nama,
          'saldo_awal': saldoAwal,
          'is_default': 1,
        });
      }

      if (!semua.any((d) => (d['is_default'] as num?) == 1)) {
        await txn.update(
          table,
          {'is_default': 1},
          where: 'id = ?',
          whereArgs: [semua.first['id']],
        );
      }
      return semua.first['id']! as int;
    });
  }

  Future<int> jumlahMilik(int userId) async {
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $table WHERE user_id = ?',
      [userId],
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  /// Tandai satu dompet jadi default, yang lain dilepas. Satu transaksi DB
  /// biar tidak mungkin ada dua default kalau gagal di tengah.
  Future<void> setDefault({required int userId, required int dompetId}) async {
    await db.transaction((txn) async {
      await txn.update(
        table,
        {'is_default': 0},
        where: 'user_id = ? AND id != ?',
        whereArgs: [userId, dompetId],
      );
      await txn.update(table, {'is_default': 1}, where: 'id = ?', whereArgs: [dompetId]);
    });
  }
}
