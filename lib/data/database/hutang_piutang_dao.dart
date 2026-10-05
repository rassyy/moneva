import 'base_dao.dart';

/// Kolom t_hutang_piutang yang punya dua nilai tetap (PRD bagian 5).
/// Dideklarasi di sini supaya features/hutang ikut pakai nilai yang sama.
const String statusBerjalan = 'berjalan';
const String statusLunas = 'lunas';

/// DAO t_hutang_piutang - kolom persis PRD bagian 5.
/// arah: 'hutang' | 'piutang', status default 'berjalan'.
///
/// Sisa tagihan = nominal - dibayar (kartu task T15: "nominal + sisa").
/// L16 (DESIGN bagian 6 L16) menandai lunas lewat [tandaiLunas], bukan lewat
/// hapus, supaya riwayat lunas masih kelihatan di kartu ringkasan.
class HutangPiutangDao extends BaseDao {
  HutangPiutangDao(Database db) : super(db, 't_hutang_piutang');

  Future<List<Map<String, Object?>>> berjalan(int userId) => db.query(
    table,
    where: "user_id = ? AND status = '$statusBerjalan'",
    whereArgs: [userId],
    orderBy: 'tanggal_jatuh_tempo',
  );

  /// Semua baris user (berjalan + lunas) - buat kartu ringkasan L16 butir 3.
  Future<List<Map<String, Object?>>> byUser(int userId) => db.query(
    table,
    where: 'user_id = ?',
    whereArgs: [userId],
    orderBy: 'tanggal_jatuh_tempo, id',
  );

  /// Baris berjalan satu arah ('hutang' | 'piutang') - tab L16.
  Future<List<Map<String, Object?>>> byArah(
    int userId,
    String arah, {
    bool hanyaBerjalan = true,
  }) =>
      db.query(
        table,
        where: hanyaBerjalan
            ? "user_id = ? AND arah = ? AND status = '$statusBerjalan'"
            : 'user_id = ? AND arah = ?',
        whereArgs: [userId, arah],
        orderBy: 'tanggal_jatuh_tempo, id',
      );

  /// Tandai lunas: set status 'lunas' + dibayar = nominal (sisa jadi 0).
  /// Ambil nominal dulu supaya satu baris yang sebagian sudah dibayar ikut
  /// lunas penuh - DESIGN L16 cuma ada aksi "Tandai lunas", tidak ada cicilan.
  Future<bool> tandaiLunas(int id) async {
    final row = await byId(id);
    if (row == null) return false;

    await update(id, {
      'status': statusLunas,
      'dibayar': (row['nominal'] as num?)?.toDouble() ?? 0,
    });
    return true;
  }

  /// Buka lagi baris lunas: status kembali 'berjalan' dan [dibayar] di-nolkan,
/// jadi tagihannya utuh lagi dari awal.
  ///
  /// Default 0, bukan "biarkan nilai lama" - kalau dibayar dibiarkan di
  /// nominal (nilai yang ditulis [tandaiLunas]), sisa tetap 0 dan baris ini
  /// akan muncul di daftar berjalan tapi seolah sudah lunas.
  Future<int> bukaLagi(int id, {double dibayar = 0}) => update(id, {
        'status': statusBerjalan,
        'dibayar': dibayar,
      });

  /// Total sisa per arah untuk baris berjalan - kartu L08 (T08) + kartu
  /// ringkasan L16. Satu query, bukan jumlah di Dart.
  Future<Map<String, double>> totalSisaPerArah(int userId) async {
    final rows = await db.rawQuery(
      'SELECT arah, SUM(nominal - COALESCE(dibayar, 0)) AS sisa '
      "FROM $table WHERE user_id = ? AND status = '$statusBerjalan' "
      'GROUP BY arah',
      [userId],
    );

    final hasil = <String, double>{'hutang': 0, 'piutang': 0};
    for (final r in rows) {
      final arah = r['arah'] as String?;
      if (arah == null) continue;
      hasil[arah] = (r['sisa'] as num?)?.toDouble() ?? 0;
    }
    return hasil;
  }

  /// Jumlah baris berjalan per arah (untuk "{n} belum lunas" L16 butir 3).
  Future<Map<String, int>> jumlahBerjalanPerArah(int userId) async {
    final rows = await db.rawQuery(
      'SELECT arah, COUNT(*) AS c FROM $table '
      "WHERE user_id = ? AND status = '$statusBerjalan' GROUP BY arah",
      [userId],
    );

    final hasil = <String, int>{'hutang': 0, 'piutang': 0};
    for (final r in rows) {
      final arah = r['arah'] as String?;
      if (arah == null) continue;
      hasil[arah] = (r['c'] as num?)?.toInt() ?? 0;
    }
    return hasil;
  }
}
