// T11 - L12 Anggaran. Semua perhitungan dari baris DB ditulis di sini
// (fungsi murni) supaya bisa diuji tanpa GetX/sqflite - lihat
// test/features/anggaran_test.dart.
//
// Aturan main (PRD bagian 8 + kartu task T11):
//   pemakaian = total t_transaksi jenis 'keluar' pada kategori + periode aktif
//   persen    = pemakaian / batas_nominal
//   ambang    = t_profil_keuangan.skor_sensitivitas, fallback 0.75
//   >= ambang -> 'waspada', >= 0.90 -> 'bahaya', > 1.00 -> 'lewat'
//
// Catatan DESIGN.md bagian 4: persen alert dibulatkan ke BAWAH (92% dari
// 92.4%), jadi display pakai floor(), bukan round().

import '../../core/utils/formatter.dart';

/// Fallback ambang waspada sebelum kuis jalan / profil belum ada
/// (PRD bagian 8: "75% (atau sensitivity)").
const double kAmangWaspadaBawaan = 0.75;

/// Ambang 'bahaya' tetap 90% (DESIGN 3.3 + PRD bagian 8).
const double kAmangBahaya = 0.90;

/// Ambang 'lewat' di atas 100% (DESIGN 5.6 + PRD bagian 8).
const double kAmangLewat = 1.00;

/// Level t_peringatan (kolom TEXT di PRD bagian 5).
const String levelWaspada = 'waspada';
const String levelBahaya = 'bahaya';
const String levelLewat = 'lewat';

/// Urutan level buat escalating (angka lebih besar = lebih parah).
int _bobotLevel(String? level) => switch (level) {
  levelLewat => 3,
  levelBahaya => 2,
  levelWaspada => 1,
  _ => 0,
};

/// Ambang waspada dari t_profil_keuangan.skor_sensitivitas.
/// Null / di luar rentang (0, 0.90) pakai [kAmangWaspadaBawaan].
/// Batas atas 0.90 menjaga level 'bahaya' tetap punya wilayah sendiri.
double ambangWaspada(double? skorSensitivitas) {
  if (skorSensitivitas == null) return kAmangWaspadaBawaan;
  if (skorSensitivitas.isNaN || skorSensitivitas <= 0) {
    return kAmangWaspadaBawaan;
  }
  if (skorSensitivitas >= kAmangBahaya) return kAmangBahaya - 0.01;
  return skorSensitivitas;
}

/// Level untuk satu rasio pemakaian. null = belum sampai ambang.
String? levelUntuk(double rasio, double ambang) {
  if (rasio > kAmangLewat) return levelLewat;
  if (rasio >= kAmangBahaya) return levelBahaya;
  if (rasio >= ambang) return levelWaspada;
  return null;
}

/// Level paling parah dari dua nilai - dipakai escalating supaya level ga
/// turun-turun tiap refresh.
String? levelTerparah(String? a, String? b) {
  if (_bobotLevel(b) > _bobotLevel(a)) return b;
  return a;
}

/// Satu baris anggaran + hasil hitungannya (dipakai kartu L12 butir 3).
class BarisAnggaran {
  const BarisAnggaran({
    required this.anggaranId,
    required this.kategoriId,
    required this.nama,
    required this.warna,
    required this.batas,
    required this.pemakaian,
    this.iconKey = '',
    this.level,
  });

  /// id baris t_anggaran (kunci unik kategori + periode).
  final int anggaranId;
  final int kategoriId;
  final String nama;
  final String warna;
  final String iconKey;

  /// t_anggaran.batas_nominal.
  final double batas;

  /// Total t_transaksi jenis 'keluar' kategori ini di periode aktif.
  final double pemakaian;

  /// Level t_peringatan aktif buat baris ini (null = belum ambang).
  final String? level;

  /// Rasio pemakaian / batas (batas 0 aman, bukan Infinity).
  double get rasio => batas > 0 ? pemakaian / batas : 0;

  /// Persen untuk display, dibulatkan ke bawah (DESIGN bagian 4).
  int get persen => (rasio * 100).floor();

  double get sisa => batas - pemakaian;

  /// Sisa negatif = sudah lewat batas.
  bool get lewat => sisa < 0;

  /// Baris yang lewat batas tampil lebih dulu (DESIGN L12 butir 4),
  /// lalu urutan persen tertinggi.
  static int urut(BarisAnggaran a, BarisAnggaran b) {
    if (a.lewat != b.lewat) return a.lewat ? -1 : 1;
    final selisih = b.rasio.compareTo(a.rasio);
    if (selisih != 0) return selisih;
    return a.nama.compareTo(b.nama);
  }
}

/// Kartu ringkasan 3 kolom L12 butir 2 (Total / Terpakai / Sisa).
class RingkasAnggaran {
  const RingkasAnggaran({
    required this.total,
    required this.terpakai,
    required this.sisa,
    required this.baris,
  });

  static const kosong = RingkasAnggaran(
    total: 0,
    terpakai: 0,
    sisa: 0,
    baris: <BarisAnggaran>[],
  );

  final double total;
  final double terpakai;
  final double sisa;
  final List<BarisAnggaran> baris;

  /// Sisa negatif = angka warna danger + teks "lewat" (DESIGN L12 butir 2).
  bool get lewat => sisa < 0;

  /// Liputan bar: 0..1, dibatasi 1 (bar penuh saat lewat).
  double get liputan => total > 0 ? (terpakai / total).clamp(0.0, 1.0) : 0;

  int get jumlahKategori => baris.length;
}

/// Hitung baris anggaran periode aktif dari baris DB mentah.
///
/// [anggaran]     = hasil AnggaranDao.periode(user, periode)
/// [kategori]     = baris t_kategori (bawaan + milik user) buat nama/warna
/// [transaksi]    = t_transaksi rentang periode (semua jenis; 'masuk' diabaikan)
/// [sensitivitas] = t_profil_keuangan.skor_sensitivitas (null = fallback)
/// [peringatan]   = t_peringatan milik user (level yang sudah tersimpan)
RingkasAnggaran hitungRingkas({
  required List<Map<String, Object?>> anggaran,
  required List<Map<String, Object?>> kategori,
  required List<Map<String, Object?>> transaksi,
  double? sensitivitas,
  List<Map<String, Object?>> peringatan = const [],
}) {
  final ambang = ambangWaspada(sensitivitas);

  // Total 'keluar' per kategori_id (kategori tanpa transaksi = 0).
  final keluar = <int, double>{};
  for (final t in transaksi) {
    if (t['jenis'] != 'keluar') continue;
    final id = (t['kategori_id'] as num?)?.toInt();
    if (id == null) continue;
    keluar[id] = (keluar[id] ?? 0) + ((t['nominal'] as num?) ?? 0).toDouble();
  }

  // Level tersimpan per anggaran_id (sumber kebenaran t_peringatan).
  final levelTersimpan = <int, String?>{};
  for (final p in peringatan) {
    final id = (p['anggaran_id'] as num?)?.toInt();
    if (id != null) levelTersimpan[id] = p['level'] as String?;
  }

  final metaKategori = <int, Map<String, Object?>>{};
  for (final k in kategori) {
    metaKategori[(k['id'] as num?)?.toInt() ?? -1] = k;
  }

  final daftar = <BarisAnggaran>[];
  var total = 0.0;
  var terpakai = 0.0;

  for (final a in anggaran) {
    final anggaranId = (a['id'] as num?)?.toInt() ?? -1;
    final kategoriId = (a['kategori_id'] as num?)?.toInt() ?? -1;
    final batas = ((a['batas_nominal'] as num?) ?? 0).toDouble();
    final pakai = keluar[kategoriId] ?? 0;

    final meta = metaKategori[kategoriId];
    total += batas;
    terpakai += pakai;

    daftar.add(
      BarisAnggaran(
        anggaranId: anggaranId,
        kategoriId: kategoriId,
        nama: (meta?['nama'] as String?) ?? 'Lainnya',
        warna: (meta?['warna'] as String?) ?? '#6B7280',
        iconKey: (meta?['icon_key'] as String?) ?? '',
        batas: batas,
        pemakaian: pakai,
        // Level tersimpan digabung dengan level hitungan sekarang, biar
        // refresh ga menurunkan level yang sudah pernah naik.
        level: levelTerparah(
          levelTersimpan[anggaranId],
          levelUntuk(batas > 0 ? pakai / batas : 0, ambang),
        ),
      ),
    );
  }

  daftar.sort(BarisAnggaran.urut);

  return RingkasAnggaran(
    total: total,
    terpakai: terpakai,
    sisa: total - terpakai,
    baris: daftar,
  );
}

/// Teks kartu baris: "Rp 300.000 / Rp 450.000" (DESIGN L12 butir 3).
String teksPemakaianBaris(BarisAnggaran b) =>
    '${formatRupiah(b.pemakaian)} / ${formatRupiah(b.batas)}';

/// Label strip "Melebihi Rp 12.000" (DESIGN L12 butir 3 + 5.6).
String labelMelebihi(BarisAnggaran b) =>
    'Melebihi ${formatRupiah(b.sisa.abs())}';