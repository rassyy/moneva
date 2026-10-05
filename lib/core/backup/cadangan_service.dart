// MONEVA - service export/import data cadangan JSON (T20).
//
// Export : 9 tabel PRD bagian 5 buat user yang sesinya aktif (relasi ikut -
//          kategori bawaan ikut diambil biar kategori_id di t_transaksi tetap
//          ada di HP lain) -> satu file JSON.
// Import : baca file -> validasi (lihat cadangan_format.dart) -> terapkan
//          SATU transaksi DB supaya gagal di tengah = rollback penuh, tidak
//          pernah data lama hilang separuh.
//
// Dua mode impor:
//   - Ganti  : hapus semua data lama, ganti dengan isi file.
//   - Gabung : upsert berdasarkan id; id yang sudah ada dilewatkan (tidak
//              ditimpa), id baru ditambahkan.

import 'package:get/get.dart';

import '../../data/database/db_helper.dart';
import 'cadangan_format.dart';

enum ModeImpor { ganti, gabung }

/// Hasil satu kali impor: berapa baris masuk dan dilewati per tabel.
class HasilImpor {
  const HasilImpor({required this.masuk, required this.dilewati});

  final Map<String, int> masuk;
  final Map<String, int> dilewati;

  int get totalMasuk => masuk.values.fold(0, (a, b) => a + b);

  int get totalDilewati => dilewati.values.fold(0, (a, b) => a + b);
}

class CadanganService {
  CadanganService(this.db);

  final DbHelper db;

  /// Factory dari GetX - dipakai UI tanpa nge-wire DB manual.
  factory CadanganService.dariDb() {
    if (!Get.isRegistered<DbHelper>()) {
      throw StateError('DbHelper belum terdaftar');
    }
    return CadanganService(Get.find<DbHelper>());
  }

  // ---------------------------------------------------------------- Export.

  /// Ambil semua data [userId] dari 9 tabel -> teks JSON siap dibagikan.
  Future<String> ekspor(int userId, {DateTime? waktu}) async {
    final tabel = <String, List<Map<String, Object?>>>{};
    for (final nama in tabelCadangan) {
      tabel[nama] = await _baris(nama, userId);
    }
    return tulisCadangan(tabel, waktu: waktu);
  }

  Future<List<Map<String, Object?>>> _baris(String nama, int userId) async {
    switch (nama) {
      // Akun: cuma user yang sedang login (id aktif).
      case 't_user':
        return db.db.query(nama, where: 'id = ?', whereArgs: [userId]);
      // Kategori bawaan (user_id NULL) ikut - tanpa ini kategori_id di
      // t_transaksi jadi rujukan matang di HP lain.
      case 't_kategori':
        return db.db.query(
          nama,
          where: 'user_id = ? OR user_id IS NULL',
          whereArgs: [userId],
          orderBy: 'id',
        );
      default:
        return db.db.query(
          nama,
          where: 'user_id = ?',
          whereArgs: [userId],
          orderBy: 'id',
        );
    }
  }

  // ---------------------------------------------------------------- Import.

  /// Baca + validasi isi file. Tidak menyentuh DB.
  HasilBaca baca(String teks) => bacaCadangan(teks);

  /// Jumlah baris tiap tabel yang ADA sekarang (semua user) - ditampilkan di
  /// dialog konfirmasi mode Ganti sebagai "data yang akan hilang".
  Future<Map<String, int>> hitungSaatIni() async {
    final hasil = <String, int>{};
    for (final nama in tabelCadangan) {
      final rows = await db.db.rawQuery('SELECT COUNT(*) AS c FROM $nama');
      hasil[nama] = (rows.first['c'] as int?) ?? 0;
    }
    return hasil;
  }

  /// Terapkan isi file ke DB di dalam SATU transaksi.
  /// - Mode [ModeImpor.ganti]  : hapus semua data lama dulu, lalu tulis file.
  /// - Mode [ModeImpor.gabung] : id yang sudah ada dilewati, id baru masuk.
  ///
  /// Kalau ada baris yang gagal ditulis, seluruh transaksi dibatalkan (rollback
  /// lewat exception yang merambat keluar) sehingga data lama tetap utuh.
  Future<HasilImpor> impor({
    required IsiCadangan isi,
    required ModeImpor mode,
  }) {
    return db.db.transaction<HasilImpor>((txn) async {
      if (mode == ModeImpor.ganti) {
        // Anak dulu biar aman walau foreign key lagi mati.
        for (final nama in tabelHapusCadangan) {
          await txn.delete(nama);
        }
      }

      final masuk = <String, int>{};
      final dilewati = <String, int>{};

      for (final nama in tabelCadangan) {
        var nMasuk = 0;
        var nLewat = 0;
        for (final baris in isi.tabel[nama] ?? const <Map<String, Object?>>[]) {
          if (mode == ModeImpor.gabung) {
            // Upsert berdasarkan id: bentrok = dilewatkan, bukan ditimpa.
            final ada = await txn.query(
              nama,
              where: 'id = ?',
              whereArgs: [baris['id']],
              limit: 1,
            );
            if (ada.isNotEmpty) {
              nLewat++;
              continue;
            }
          }
          await txn.insert(nama, baris);
          nMasuk++;
        }
        masuk[nama] = nMasuk;
        dilewati[nama] = nLewat;
      }

      return HasilImpor(masuk: masuk, dilewati: dilewati);
    });
  }

  /// Terapkan dari teks file: validasi dulu, baru tulis. Pesan galat validasi
  /// dilempar apa adanya (HasilBaca.galat) supaya UI bisa nampilin pesan jelas.
  Future<HasilImpor> imporTeks({
    required String teks,
    required ModeImpor mode,
  }) async {
    final hasil = baca(teks);
    if (!hasil.valid || hasil.isi == null) {
      throw FormatException(hasil.galat ?? 'File cadangan tidak valid.');
    }
    return impor(isi: hasil.isi!, mode: mode);
  }
}

/// Ringkas hitung tabel jadi kalimat preview / konfirmasi
/// ("12 transaksi, 3 dompet, ..."). Tabel bernilai 0 tidak disebut.
String ringkasHitung(Map<String, int> hitung) {
  final bagian = <String>[
    for (final nama in tabelCadangan)
      if ((hitung[nama] ?? 0) > 0)
        '${hitung[nama]} ${namaTabel[nama]!.toLowerCase()}',
  ];
  return bagian.isEmpty ? 'tidak ada data' : bagian.join(', ');
}
