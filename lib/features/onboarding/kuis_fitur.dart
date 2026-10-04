// 10 nilai numerik kuis, urut persis field 'features' di
// assets/model/moneva_kmeans.json (file itu JANGAN diubah):
//   pemasukan, kos, transport, langganan, makan_per_hari, frek_belanja,
//   prioritas_belanja, target_nabung_persen, pengeluaran_besar, frek_makan_luar
// Dipakai AiService.profilDariJawaban() di T18 - task ini cuma menyiapkan
// urutannya, tanpa memanggil model.

import 'kuis_pertanyaan.dart';

/// Ambang pemetaan pilihan tipe B/C ke angka.
const _frekBelanja = <String, double>{
  'Jarang (kurang dari 2x sebulan)': 1,
  'Kadang (1-2x seminggu)': 6,
  'Sering (hampir tiap hari)': 25,
};

/// Frekuensi belanja per bulan dari pilihan Q8 (0 kalau belum dijawab).
/// Dipakai juga L07 buat Q9 x frekuensi.
double frekBulan(String? pilihanQ8) {
  if (pilihanQ8 == null) return 0;
  return _frekBelanja[pilihanQ8] ?? 0;
}

const _prioritas = <String, double>{
  'Nabung dulu': 5,
  'Kebutuhan dulu': 3,
  'Ga terlalu mikir nabung': 1,
};

const _pengeluaranBesar = <String, double>{
  'Beli laptop atau HP': 7000000,
  'Bayar cicilan': 1500000,
  'Bayar cicilan SPP/UKT': 1500000,
  'Liburan': 2000000,
  'Lainnya': 500000,
  'Ga ada': 0,
};

/// Urutan wajib - dicek test terhadap field 'features' di moneva_kmeans.json.
const urutanFitur = [
  'pemasukan',
  'kos',
  'transport',
  'langganan',
  'makan_per_hari',
  'frek_belanja',
  'prioritas_belanja',
  'target_nabung_persen',
  'pengeluaran_besar',
  'frek_makan_luar',
];

double _fiturDari(
  String? kode,
  Map<String, double> peta, [
  double fallback = 0,
]) {
  if (kode == null) return fallback;
  return peta[kode] ?? fallback;
}

/// [jawaban] = 10 nilai urut sesuai field 'features'.
/// Fitur dari soal conditional yang tak tampil diisi 0
/// (lihat catatan classify() di lib/ai/kmeans_profiler.dart).
List<double> fiturKmeans(JawabanKuis jawaban) {
  final pemasukan = jawaban.nominalDari('Q1') ?? 0;
  final q4 = jawaban.nominalDari('Q4') ?? 0;

  // frek_makan_luar: tidak ada soalnya di kuesioner (Q1..Q12) - dikirim 0.
  // Nilai konstan untuk semua user, jadi tak menggeser pilihan klaster.
  return [
    pemasukan, // pemasukan
    jawaban.nominalDari('Q3') ?? 0, // kos
    q4 * 4, // transport: soal per minggu -> bulanan
    jawaban.nominalDari('Q6') ?? 0, // langganan
    jawaban.nominalDari('Q7') ?? 0, // makan_per_hari
    _fiturDari(jawaban.pilihanDari('Q8'), _frekBelanja), // frek_belanja
    _fiturDari(jawaban.pilihanDari('Q10'), _prioritas), // prioritas_belanja
    pemasukan > 0
        ? ((jawaban.nominalDari('Q11') ?? 0) / pemasukan) * 100
        : 0, // target_nabung_persen
    _fiturDari(
      jawaban.pilihanDari('Q12'),
      _pengeluaranBesar,
    ), // pengeluaran_besar
    0, // frek_makan_luar
  ];
}
