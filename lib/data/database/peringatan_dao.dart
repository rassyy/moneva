import 'base_dao.dart';

/// DAO t_peringatan - kolom persis PRD bagian 5.
/// level: 'waspada' | 'bahaya' | 'lewat'.
///
/// Satu kategori satu bulan = satu baris. Kuncinya [anggaranId] (baris
/// t_anggaran yang unik per user + kategori + periode), jadi refresh
/// berulang ga nambah baris - cuma level/persen yang naik (lihat
/// [WarningAnggaran.terapkan] di features/anggaran/anggaran_model.dart).
class PeringatanDao extends BaseDao {
  PeringatanDao(Database db) : super(db, 't_peringatan');

  Future<List<Map<String, Object?>>> belumDibaca(int userId) => db.query(
    table,
    where: 'user_id = ? AND sudah_dibaca = 0',
    whereArgs: [userId],
    orderBy: 'dibuat_pada DESC',
  );

  /// Semua peringatan user (L12 butuh level tersimpan per kategori).
  Future<List<Map<String, Object?>>> byUser(int userId) => db.query(
    table,
    where: 'user_id = ?',
    whereArgs: [userId],
    orderBy: 'id',
  );

  /// L15 Daftar Peringatan: urut dari paling mendesak
  /// (lewat > bahaya > waspada) lalu terbaru. Level urut pakai CASE supaya
  /// urutannya selesai di SQL, bukan di lapisan UI.
  Future<List<Map<String, Object?>>> urutDesakan(int userId) => db.rawQuery(
    'SELECT * FROM $table WHERE user_id = ? '
    "ORDER BY CASE level WHEN 'lewat' THEN 0 WHEN 'bahaya' THEN 1 "
    "WHEN 'waspada' THEN 2 ELSE 3 END, "
    'persen_pemakaian DESC, dibuat_pada DESC, id DESC',
    [userId],
  );

  /// Jumlah peringatan belum dibaca - badge lonceng L08 + L13 (DESIGN 5.11).
  Future<int> hitungBelumDibaca(int userId) async {
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $table WHERE user_id = ? AND sudah_dibaca = 0',
      [userId],
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  /// Peringatan milik satu baris anggaran (= satu kategori satu bulan).
  Future<Map<String, Object?>?> byAnggaran(int anggaranId) async {
    final rows = await db.query(
      table,
      where: 'anggaran_id = ?',
      whereArgs: [anggaranId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<int> tandaiDibaca(int id) => update(id, {'sudah_dibaca': 1});

  /// Tulis level baru untuk satu baris anggaran (satu baris per kategori per
  /// bulan).
  ///
  /// Insert dan escalation dipisah: [buatKalauBelumAda] satu pernyataan SQL
  /// (INSERT ... WHERE NOT EXISTS) supaya dua [AnggaranController.muat] yang
  /// jalan barengan tidak sama-sama lihat tabel kosong lalu insert dobel.
  /// Kalau baris sudah ada, level di-raise kalau [levelBaru] lebih parah dan
  /// persen selalu ditulis ulang (angka bisa turun kalo transaksi dihapus).
  Future<void> naikLevel({
    required int anggaranId,
    required int userId,
    required int kategoriId,
    required String levelBaru,
    required double persen,
    required String waktu,
  }) async {
    final baru = await db.rawInsert(
      'INSERT INTO $table '
      '(user_id, anggaran_id, kategori_id, level, persen_pemakaian, '
      'sudah_dibaca, dibuat_pada) '
      'SELECT ?, ?, ?, ?, ?, 0, ? '
      'WHERE NOT EXISTS (SELECT 1 FROM $table WHERE anggaran_id = ?)',
      [
        userId,
        anggaranId,
        kategoriId,
        levelBaru,
        persen,
        waktu,
        anggaranId,
      ],
    );

    if (baru > 0) return;

    final ada = await byAnggaran(anggaranId);
    if (ada == null) return;

    final gabungan = gabungLevel(ada['level'] as String?, levelBaru);
    if (gabungan == ada['level'] &&
        (ada['persen_pemakaian'] as num?)?.toDouble() == persen) {
      return;
    }
    await update(
      ada['id']! as int,
      {'level': gabungan, 'persen_pemakaian': persen},
    );
  }

  /// Level yang lebih parah dari dua level. Level `null` berarti belum ada.
  static String gabungLevel(String? lama, String? baru) {
    if (lama == null) return baru ?? 'waspada';
    if (baru == null) return lama;
    return peringkat(lama) >= peringkat(baru) ? lama : baru;
  }

  /// Peringkat level untuk [gabungLevel]: lewat > bahaya > waspada.
  static int peringkat(String? level) => switch (level) {
        'lewat' => 3,
        'bahaya' => 2,
        'waspada' => 1,
        _ => 0,
      };

  Future<int> tandaiSemuaDibaca(int userId) => db.update(
        table,
        {'sudah_dibaca': 1},
        where: 'user_id = ? AND sudah_dibaca = 0',
        whereArgs: [userId],
      );
}