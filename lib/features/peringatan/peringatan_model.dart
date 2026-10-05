// Model L15 Daftar Peringatan - hitungan murni, tanpa Widget/DB.
//
// t_peringatan.level: 'waspada' | 'bahaya' | 'lewat' (PRD bagian 5).
// Urutan L15: paling mendesak dulu (lewat > bahaya > waspada), lalu terbaru.

import '../../core/utils/formatter.dart';

/// Level peringatan dengan nilai urut "makin mendesak makin besar".
const String levelWaspada = 'waspada';
const String levelBahaya = 'bahaya';
const String levelLewat = 'lewat';

/// Peringkat level untuk [ bandingkanUrut] dan ikon/warna di L15.
int peringkatLevel(String? level) => switch (level) {
      levelLewat => 3,
      levelBahaya => 2,
      levelWaspada => 1,
      _ => 0,
    };

class BarisPeringatan {
  const BarisPeringatan({
    required this.id,
    required this.anggaranId,
    required this.kategoriId,
    required this.level,
    required this.persen,
    required this.sudahDibaca,
    required this.dibuatPada,
    required this.namaKategori,
    required this.sisaAnggaran,
  });

  final int id;
  final int? anggaranId;
  final int? kategoriId;

  /// 'waspada' | 'bahaya' | 'lewat'.
  final String level;

  /// Persen pemakaianINTEGER (bulat ke bawah, sama seperti L12).
  final int persen;

  final bool sudahDibaca;

  /// ISO waktu baris dibuat (kolom dibuat_pada).
  final String dibuatPada;

  /// Nama kategori dari t_kategori (biar L15 tidak perlu join ulang).
  final String namaKategori;

  /// Sisa batas anggaran kategori ini (boleh null kalau batasnya hilang).
  final double? sisaAnggaran;

  bool get bahaya => level == levelLewat || level == levelBahaya;

  /// Judul baris: "{Kategori} {persen}% terpakai" (DESIGN L15 butir 2).
  String get judul => '$namaKategori $persen% terpakai';

  /// Subteks: sisa batas, atau "sudah lewat batas".
  String get subteks {
    if (level == levelLewat) return 'sudah lewat batas';
    final sisa = sisaAnggaran;
    if (sisa == null) return 'batas hampir habis';
    return sisa < 0
        ? 'lewat ${formatRupiah(sisa.abs())}'
        : 'sisa ${formatRupiah(sisa)}';
  }
}

/// Urutkan daftar peringatan di lapisan UI juga (dipakai test + jaga kalau
/// data datang dari sumber lain, mis. flush notifikasi T18).
/// Level lebih parah dulu, tie diurutkan persen tertinggi lalu terbaru.
List<BarisPeringatan> urutkanPeringatan(List<BarisPeringatan> masuk) {
  final salinan = List<BarisPeringatan>.of(masuk);
  salinan.sort((a, b) {
    final p = peringkatLevel(b.level).compareTo(peringkatLevel(a.level));
    if (p != 0) return p;
    final q = b.persen.compareTo(a.persen);
    if (q != 0) return q;
    return b.dibuatPada.compareTo(a.dibuatPada);
  });
  return salinan;
}

/// Label waktu relatif buat baris L15: "baru saja" / "2 jam lalu" /
/// "3 hari lalu" / fallback tanggal pendek.
String waktuRelatif(String iso, {DateTime? sekarang}) {
  final t = DateTime.tryParse(iso);
  if (t == null) return '';
  final now = sekarang ?? DateTime.now();
  final beda = now.difference(t);

  if (beda.inMinutes < 1) return 'baru saja';
  if (beda.inMinutes < 60) return '${beda.inMinutes} menit lalu';
  if (beda.inHours < 24) return '${beda.inHours} jam lalu';
  if (beda.inDays < 30) return '${beda.inDays} hari lalu';
  final bulan = beda.inDays ~/ 30;
  return '$bulan bulan lalu';
}
