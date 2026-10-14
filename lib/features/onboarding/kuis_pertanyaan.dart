// L04 - 13 soal kuis onboarding (DESIGN.md bagian 6 L4): Q0 nama, Q1..Q12.
// Tipe: A nominal, B pilihan ganda, C multi-select (Q5), T teks (Q0 nama).
// Conditional (koreksi PRD b7804c2 = ikut DESIGN L4):
//   Q3 tampil kalau Q2 != "Ga ngekos"
//   Q6 tampil kalau Q5 terjawab dan bukan "Ga ada"
//   Q9 tampil kalau Q8 != "Jarang (...)"
//   Q4 dan Q12 selalu tampil (nilai 0 kalau tak dijawab, buat fitur KMeans).

enum KuisTipe { nominal, pilihan, multi, teks }

/// Jawaban tersimpan di t_jawaban_kuis, per kode Q0..Q12 (Q0 nama di kolom
/// jawaban_pilihan - tanpa migrasi skema).

class JawabanKuis {
  const JawabanKuis({this.nominal = const {}, this.pilihan = const {}});

  /// kode -> nominal (tipe A).
  final Map<String, double> nominal;

  /// kode -> teks jawaban; Q5 multi-select disimpan gabung ', '.
  final Map<String, String> pilihan;

  static const kosong = JawabanKuis();

  /// Baca dari baris t_jawaban_kuis (DAO byUser).
  factory JawabanKuis.dariBaris(List<Map<String, Object?>> rows) {
    final nominal = <String, double>{};
    final pilihanMap = <String, String>{};
    for (final r in rows) {
      final kode = r['kode_pertanyaan'] as String?;
      if (kode == null) continue;
      final n = r['jawaban_nominal'] as num?;
      if (n != null) nominal[kode] = n.toDouble();
      final p = r['jawaban_pilihan'] as String?;
      if (p != null) pilihanMap[kode] = p;
    }
    return JawabanKuis(nominal: nominal, pilihan: pilihanMap);
  }

  double? nominalDari(String kode) => nominal[kode];
  String? pilihanDari(String kode) => pilihan[kode];

  List<String> multiDari(String kode) {
    final v = pilihan[kode];
    if (v == null || v.isEmpty) return const [];
    return v.split(', ');
  }
}

class KuisPertanyaan {
  const KuisPertanyaan({
    required this.kode,
    required this.tipe,
    required this.teks,
    this.teksUmum,
    this.helper,
    this.opsi = const [],
    this.opsiUmum,
    this.bolehNol = false,
    this.bisaLewati = false,
    this.tampil,
  });

  final String kode;
  final KuisTipe tipe;
  final String teks;

  /// Teks khusus t_user.status = 'umum' (DESIGN.md L3 konsekuensi pilihan).
  final String? teksUmum;
  final String? helper;
  final List<String> opsi;
  final List<String>? opsiUmum;

  /// Q11 boleh 0; soal wajib lain harus > 0.
  final bool bolehNol;

  /// Link "Lewati (opsional)" cuma buat Q5 dan Q12.
  final bool bisaLewati;

  final bool Function(JawabanKuis jawaban)? tampil;

  int get nomor => int.parse(kode.substring(1));

  bool cocok(JawabanKuis jawaban) => tampil?.call(jawaban) ?? true;

  String teksUntuk(String status) =>
      status == 'umum' && teksUmum != null ? teksUmum! : teks;

  List<String> opsiUntuk(String status) =>
      status == 'umum' && opsiUmum != null ? opsiUmum! : opsi;
}

const opsiQ2 = [
  'Udah, gua yang bayar',
  'Belum, dibayarin orang tua',
  'Ga ngekos',
];

const opsiQ5 = [
  'Streaming',
  'Paket data atau WiFi',
  'Cloud storage',
  'Cicilan HP atau laptop',
  'Lainnya',
  'Ga ada',
];

const opsiQ8 = [
  'Jarang (kurang dari 2x sebulan)',
  'Kadang (1-2x seminggu)',
  'Sering (hampir tiap hari)',
];

const opsiQ10 = ['Nabung dulu', 'Kebutuhan dulu', 'Ga terlalu mikir nabung'];

const opsiQ12 = [
  'Beli laptop atau HP',
  'Bayar cicilan',
  'Liburan',
  'Ga ada',
  'Lainnya',
];

/// Urut Q0 (nama, wajib, tanpa opsi, tak bisa dilewati), lalu Q1..Q12.
final List<KuisPertanyaan> kuisSemua = [
  const KuisPertanyaan(
    kode: 'Q0',
    tipe: KuisTipe.teks,
    teks: 'Nama kamu siapa?',
  ),
  const KuisPertanyaan(
    kode: 'Q1',
    tipe: KuisTipe.nominal,
    teks: 'Pemasukan bulanan kamu berapa?',
  ),
  const KuisPertanyaan(
    kode: 'Q2',
    tipe: KuisTipe.pilihan,
    teks: 'Udah include biaya kos/tempat tinggal belum?',
    opsi: opsiQ2,
  ),
  KuisPertanyaan(
    kode: 'Q3',
    tipe: KuisTipe.nominal,
    teks: 'Biaya tempat tinggal per bulan berapa?',
    teksUmum: 'Tempat tinggal per bulan berapa?',
    tampil: (j) {
      final v = j.pilihanDari('Q2');
      return v != null && v != 'Ga ngekos';
    },
  ),
  const KuisPertanyaan(
    kode: 'Q4',
    tipe: KuisTipe.nominal,
    teks: 'Transportasi per minggu habis berapa?',
    teksUmum: 'Transportasi kerja per minggu habis berapa?',
    helper: 'Boleh perkiraan aja, nanti bisa diubah.',
  ),
  const KuisPertanyaan(
    kode: 'Q5',
    tipe: KuisTipe.multi,
    teks: 'Ada langganan rutin?',
    opsi: opsiQ5,
    bisaLewati: true,
  ),
  KuisPertanyaan(
    kode: 'Q6',
    tipe: KuisTipe.nominal,
    teks: 'Total langganan per bulan berapa?',
    tampil: (j) {
      final v = j.pilihanDari('Q5');
      if (v == null || v.isEmpty) return false;
      return !v.split(', ').contains('Ga ada');
    },
  ),
  const KuisPertanyaan(
    kode: 'Q7',
    tipe: KuisTipe.nominal,
    teks: 'Makan sehari habis berapa?',
  ),
  const KuisPertanyaan(
    kode: 'Q8',
    tipe: KuisTipe.pilihan,
    teks: 'Sering belanja online ga?',
    opsi: opsiQ8,
  ),
  KuisPertanyaan(
    kode: 'Q9',
    tipe: KuisTipe.nominal,
    teks: 'Rata-rata sekali belanja online habis berapa?',
    tampil: (j) {
      final v = j.pilihanDari('Q8');
      return v != null && !v.startsWith('Jarang');
    },
  ),
  const KuisPertanyaan(
    kode: 'Q10',
    tipe: KuisTipe.pilihan,
    teks: 'Prioritas keuangan kamu?',
    opsi: opsiQ10,
  ),
  const KuisPertanyaan(
    kode: 'Q11',
    tipe: KuisTipe.nominal,
    teks: 'Target nabung per bulan berapa?',
    bolehNol: true,
  ),
  const KuisPertanyaan(
    kode: 'Q12',
    tipe: KuisTipe.pilihan,
    teks: 'Ada rencana pengeluaran besar?',
    opsi: opsiQ12,
    opsiUmum: [
      'Beli laptop atau HP',
      'Bayar cicilan SPP/UKT',
      'Liburan',
      'Ga ada',
      'Lainnya',
    ],
    bisaLewati: true,
  ),
];

KuisPertanyaan pertanyaanDari(String kode) =>
    kuisSemua.firstWhere((p) => p.kode == kode);

/// Soal yang tampil untuk kombinasi jawaban ini, urut Q0..Q12.
List<KuisPertanyaan> kuisTampil(JawabanKuis jawaban) =>
    kuisSemua.where((p) => p.cocok(jawaban)).toList();

/// Soal sudah punya baris jawaban. Q0 (nama) dan Q5/Q12 yang dilewati
/// tetap tersimpan di jawaban_pilihan dan dihitung terjawab - lihat
/// KuisController.lewati.
bool sudahDijawab(KuisPertanyaan p, JawabanKuis jawaban) =>
    p.tipe == KuisTipe.nominal
        ? jawaban.nominal.containsKey(p.kode)
        : jawaban.pilihan.containsKey(p.kode);

/// Kuis onboarding lengkap untuk kombinasi jawaban ini: semua soal yang
/// tampil (ikut conditional Q3/Q6/Q9) sudah terjawab. Dipakai splash
/// guard (fix Tahap 3) supaya force-stop di tengah kuis dilanjutkan,
/// bukan dilempar ke Beranda.
bool kuisLengkap(JawabanKuis jawaban) {
  final tampil = kuisTampil(jawaban);
  return tampil.isNotEmpty && tampil.every((p) => sudahDijawab(p, jawaban));
}
