// T24 - logika rencana kuis di lapisan data (tanpa GetX):
// - hitungSaranKuis: baca t_jawaban_kuis, hitung rencana, mapping nama -> id
// - pasangRencana: tulis saran ke t_anggaran tanpa menimpa baris lama
// Rumus T07 tetap di rencana_alokasi.dart, tidak diduplikasi.

import '../features/onboarding/kuis_pertanyaan.dart';
import '../features/onboarding/rencana_alokasi.dart';
import 'database/db_helper.dart';

/// Hitung saran per kategori: baca t_jawaban_kuis lalu hitungRencana
/// (rumus T07 di rencana_alokasi.dart - tidak diduplikasi), mapping
/// nama -> id dari [kategoriOpsi] (bawaan + kustom). Hanya alokasi > 0
/// yang masuk, kategori tanpa pasangan nama dilewati.
Future<Map<int, double>> hitungSaranKuis(
  DbHelper db,
  int userId,
  List<Map<String, Object?>> kategoriOpsi,
) async {
  final rows = await db.jawabanKuisDao.byUser(userId);
  final rencana = hitungRencana(
    JawabanKuis.dariBaris(rows),
    kategoriSeed: DbHelper.kategoriBawaanSeed,
  );

  final idDariNama = <String, int>{};
  for (final k in kategoriOpsi) {
    final nama = k['nama']! as String;
    final id = (k['id'] as num?)?.toInt();
    if (id == null) continue;
    idDariNama.putIfAbsent(nama, () => id);
  }

  final saran = <int, double>{};
  for (final kat in rencana.kategori) {
    if (kat.alokasi <= 0) continue;
    final id = idDariNama[kat.nama];
    if (id == null) continue;
    saran[id] = kat.alokasi;
  }
  return saran;
}

/// Isi t_anggaran satu periode dari [saran]: INSERT kategori yang belum
/// punya baris di periode itu. Baris yang sudah ada tidak pernah ditimpa,
/// jadi nilai batas buatan user aman. Return jumlah baris terinsert.
Future<int> pasangRencana(
  DbHelper db,
  int userId,
  String periode,
  Map<int, double> saran,
) async {
  var terisi = 0;
  for (final saranKategori in saran.entries) {
    final kategoriId = saranKategori.key;
    if (await db.anggaranDao.sudahAda(userId, kategoriId, periode)) {
      continue;
    }
    await db.anggaranDao.insert({
      'user_id': userId,
      'kategori_id': kategoriId,
      'periode': periode,
      'batas_nominal': saranKategori.value.toInt().toDouble(),
    });
    terisi++;
  }
  return terisi;
}
