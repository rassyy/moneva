// L07 - kalkulasi alokasi bulanan dari jawaban kuis.
// Rumus dikonfirmasi pemilik (T07):
//   prediksi pengeluaran bulanan = Q3 + Q7 makan/hari x 30 + Q4 transport x 4
//     + Q6 langganan + Q9 belanja x frekuensi(Q8)
//   target nabung = Q11 (nominal Rp), dipotong duluan dari pemasukan Q1
//   sisa (Q1 - Q11) dibagi proporsional bobot prediksi per kategori;
//   kategori tanpa bobot = Rp 0. Tampil bulanan (DESIGN.md L07).

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatter.dart';
import 'kuis_fitur.dart';
import 'kuis_pertanyaan.dart';

class AlokasiKategori {
  const AlokasiKategori({
    required this.nama,
    required this.iconKey,
    required this.warna,
    required this.alokasi,
  });

  final String nama;
  final String iconKey;
  final Color warna;
  final double alokasi;

  /// Batas harian kategori (DESIGN L07 butir 5: "maks Rp 15.000/hari").
  double get maksHarian => alokasi / 30;
}

class RencanaAlokasi {
  const RencanaAlokasi({
    required this.pemasukan,
    required this.targetNabung,
    required this.pengeluaranTetap,
    required this.prediksiBulanan,
    required this.sisaDialokasikan,
    required this.kategori,
    required this.peringatan,
  });

  final double pemasukan;
  final double targetNabung;

  /// Q3 kos + Q6 langganan (baris "Pengeluaran tetap" DESIGN L07 butir 2).
  final double pengeluaranTetap;

  final double prediksiBulanan;

  /// Q1 - Q11: dana yang dibagi proporsional ke 9 kategori.
  final double sisaDialokasikan;

  /// Urut 9 kategori bawaan (Lainnya dapat 0 dan tak ditampilkan - DESIGN L07).
  final List<AlokasiKategori> kategori;

  /// null kalau kebiasaan muat di budget (DESIGN L07 butir 4).
  final String? peringatan;

  List<AlokasiKategori> get tampil =>
      kategori.where((k) => k.nama != 'Lainnya').toList();
}

/// Hitung alokasi dari jawaban kuis. [kategoriSeed] = 9 kategori bawaan
/// (DbHelper.kategoriBawaanSeed: nama + warna + icon_key).
RencanaAlokasi hitungRencana(
  JawabanKuis jawaban, {
  required List<Map<String, String>> kategoriSeed,
}) {
  final pemasukan = jawaban.nominalDari('Q1') ?? 0;
  final nabung = jawaban.nominalDari('Q11') ?? 0;
  final kos = jawaban.nominalDari('Q3') ?? 0;
  final langganan = jawaban.nominalDari('Q6') ?? 0;
  final makanHarian = jawaban.nominalDari('Q7') ?? 0;
  final transport = (jawaban.nominalDari('Q4') ?? 0) * 4;
  final belanja =
      (jawaban.nominalDari('Q9') ?? 0) * frekBulan(jawaban.pilihanDari('Q8'));

  final makanBulanan = makanHarian * 30;
  final prediksi = makanBulanan + transport + langganan + belanja + kos;
  final sisa = (pemasukan - nabung).clamp(0.0, double.infinity);

  final bobotKategori = <String, double>{
    'Kos & Tempat Tinggal': kos,
    'Makanan & Minuman': makanBulanan,
    'Transportasi': transport,
    'Tagihan & Langganan': langganan,
    'Belanja Online': belanja,
  };
  final totalBobot = bobotKategori.values.fold<double>(0, (a, b) => a + b);

  final kategori = <AlokasiKategori>[];
  for (final seed in kategoriSeed) {
    final nama = seed['nama']!;
    final bobotIni = bobotKategori[nama] ?? 0;
    final alokasi = totalBobot > 0 ? sisa * bobotIni / totalBobot : 0.0;
    kategori.add(
      AlokasiKategori(
        nama: nama,
        iconKey: seed['icon_key'] ?? 'titik-tiga',
        warna: AppColors.kategoriBawaan[nama] ?? AppColors.lainnya,
        alokasi: alokasi,
      ),
    );
  }

  // Panel peringatan (DESIGN L07 butir 4): kebiasaan ga muat sama budget.
  String? peringatan;
  if (prediksi > sisa) {
    final sisaHarianMakan = (sisa - (prediksi - makanBulanan)) / 30;
    final batasHarian = sisaHarianMakan < 0 ? 0 : sisaHarianMakan;
    peringatan =
        'Pola makan kamu ${formatRupiah(makanHarian)}/hari, '
        'padahal budget sisa cuma ${formatRupiah(batasHarian)}/hari.';
  }

  return RencanaAlokasi(
    pemasukan: pemasukan,
    targetNabung: nabung,
    pengeluaranTetap: kos + langganan,
    prediksiBulanan: prediksi,
    sisaDialokasikan: sisa,
    kategori: kategori,
    peringatan: peringatan,
  );
}
