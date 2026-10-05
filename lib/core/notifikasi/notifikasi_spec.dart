// T18 - isi notifikasi anggaran (PRD bagian 8).
//
// Murni: tanpa plugin, tanpa DB, tanpa Widget. Isi notifikasi punya tiga
// bagian sesuai kontrak:
//
//   judul = "{nama aplikasi} · {nama kategori}"
//   pesan = "{persen} persen dari batas bulan ini terpakai"
//
// Nama aplikasi ikut di judul supaya tidak bergantung metadata launcher,
// dan android:label di manifest juga diset MONEVA (lihat NotifikasiService).

import 'package:flutter/foundation.dart' show visibleForTesting;

/// Nama aplikasi yang tampil di notifikasi.
const String namaAplikasi = 'MONEVA';

/// Satu notifikasi anggaran yang sudah siap tayang.
class NotifikasiAnggaran {
  const NotifikasiAnggaran({
    required this.kategoriId,
    required this.periode,
    required this.level,
    required this.judul,
    required this.pesan,
  });

  /// id t_kategori (bawaan atau custom).
  final int kategoriId;

  /// 'YYYY-MM' - dipakai untuk id notifikasi yang stabil.
  final String periode;

  /// 'waspada' | 'bahaya' | 'lewat'.
  final String level;

  /// "MONEVA · Makanan & Minuman".
  final String judul;

  /// "92 persen dari batas bulan ini terpakai".
  final String pesan;
}

/// Bangun notifikasi dari data satu baris anggaran.
///
/// [persen] dibulatkan ke bawah supaya sama dengan tampilan L12
/// (DESIGN bagian 4: persen alert floor, bukan round).
@visibleForTesting
NotifikasiAnggaran buatNotifikasiAnggaran({
  required int kategoriId,
  required String periode,
  required String level,
  required String namaKategori,
  required double persen,
}) =>
    NotifikasiAnggaran(
      kategoriId: kategoriId,
      periode: periode,
      level: level,
      judul: '$namaAplikasi · $namaKategori',
      pesan: pesanNotifikasiAnggaran(persen),
    );

/// "{persen} persen dari batas bulan ini terpakai" (persen di-floor).
String pesanNotifikasiAnggaran(double persen) =>
    '${persen.floor()} persen dari batas bulan ini terpakai';