// T08 - kalkulasi ringkasan Beranda (L08). Fungsi murni tanpa GetX/DB biar
// bisa diuji unit test (test/features/home_test.dart).

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Periode bulan berjalan - dipakai buat query teks tanggal
/// t_transaksi ('YYYY-MM-DDTHH:mm:ss').
class PeriodeBulan {
  const PeriodeBulan({
    required this.kunci,
    required this.mulai,
    required this.sampai,
  });

  /// '2026-10' - cocok dengan t_anggaran.periode.
  final String kunci;

  /// '2026-10-01' (inklusif).
  final String mulai;

  /// '2026-10-31T23:59:59' (inklusif, format kolom tanggal ISO).
  final String sampai;

  static PeriodeBulan dari(DateTime t) {
    String dua(int n) => n.toString().padLeft(2, '0');
    final akhir = DateTime(t.year, t.month + 1, 0);
    return PeriodeBulan(
      kunci: '${t.year}-${dua(t.month)}',
      mulai: '${t.year}-${dua(t.month)}-01',
      sampai: '${akhir.year}-${dua(akhir.month)}-${dua(akhir.day)}T23:59:59',
    );
  }
}

/// Warna kategori dari kolom t_kategori.warna ('#F59E0B', seed T02 -
/// DESIGN.md 3.4). Warna kategori FIXED, tidak ikut tema.
Color warnaDariHex(String? hex, {Color fallback = AppColors.lainnya}) {
  final teks = hex?.replaceFirst('#', '');
  if (teks == null || teks.length != 6) return fallback;
  final nilai = int.tryParse(teks, radix: 16);
  if (nilai == null) return fallback;
  return Color(0xFF000000 | nilai);
}

/// Satu kategori di donut / baris top-3.
class BagianKategori {
  const BagianKategori({
    required this.kategoriId,
    required this.nama,
    required this.warna,
    required this.nilai,
    this.iconKey = '',
  });

  final int kategoriId;
  final String nama;
  final Color warna;

  /// Kolom t_kategori.icon_key (pool ikon DESIGN bagian 9).
  final String iconKey;

  /// Total pengeluaran kategori ini di periode berjalan.
  final double nilai;

  /// Persen porsi dari [total] (dipakai bar 5.7 dan legend donut).
  double porsi(num total) => total <= 0 ? 0 : nilai / total * 100;
}

/// Ringkasan bulan berjalan (L08 kartu saldo + alokasi + top-3).
class RingkasBulan {
  const RingkasBulan({
    required this.pemasukan,
    required this.pengeluaran,
    required this.perKategori,
    this.saldoAwal = 0,
  });

  static const kosong = RingkasBulan(
    pemasukan: 0,
    pengeluaran: 0,
    perKategori: <BagianKategori>[],
    saldoAwal: 0,
  );

  /// Jumlah saldo_awal seluruh dompet user (t_dompet).
  final double saldoAwal;

  /// Jumlah jenis 'masuk' di periode berjalan.
  final double pemasukan;

  /// Jumlah jenis 'keluar' di periode berjalan.
  final double pengeluaran;

  /// Semua baris t_kategori dengan total keluar per kategori, urut terbesar
  /// (kategori tanpa transaksi tetap ada, nilainya 0 - 9 kategori bawaan).
  final List<BagianKategori> perKategori;

  /// Total dana tersedia bulan ini = saldo awal dompet + pemasukan bulan ini.
  double get totalDana => saldoAwal + pemasukan;

  /// Sisa saldo = total dana (saldo awal dompet + pemasukan) - pengeluaran.
  double get sisa => totalDana - pengeluaran;

  /// Penyebut bar/donut: total dana tersedia (atau pengeluaran bila dana 0).
  double get dasarDonut => totalDana > 0 ? totalDana : pengeluaran;

  /// Persen sisa dari total dana tersedia.
  double get persenSisa {
    if (dasarDonut <= 0) return 100;
    final nilai = sisa / dasarDonut * 100;
    return nilai.clamp(0, 100).toDouble();
  }

  /// 3 kategori terbesar yang nilainya > 0 (DESIGN L08 butir 5).
  List<BagianKategori> get top3 => [
    for (final b in perKategori)
      if (b.nilai > 0) b,
  ].take(3).toList();

  /// [transaksi] sudah di-filter periode berjalan sama DAO (rentangTanggal).
  /// [kategori] = baris t_kategori bawaan + milik user (buat warna & nama).
  /// [saldoAwal] = total saldo_awal dari t_dompet user (opsional, default 0).
  static RingkasBulan hitung({
    required List<Map<String, Object?>> transaksi,
    required List<Map<String, Object?>> kategori,
    double saldoAwal = 0,
  }) {
    var masuk = 0.0;
    var keluar = 0.0;
    final perId = <int, double>{};

    for (final t in transaksi) {
      final nominal = ((t['nominal'] as num?) ?? 0).toDouble();
      if (t['jenis'] == 'masuk') {
        masuk += nominal;
        continue;
      }
      keluar += nominal;
      final id = (t['kategori_id'] as num?)?.toInt();
      if (id != null) perId[id] = (perId[id] ?? 0) + nominal;
    }

    final daftar = <BagianKategori>[];
    for (final k in kategori) {
      final id = ((k['id'] as num?) ?? -1).toInt();
      daftar.add(
        BagianKategori(
          kategoriId: id,
          nama: (k['nama'] as String?) ?? 'Lainnya',
          warna: warnaDariHex(k['warna'] as String?),
          nilai: perId[id] ?? 0,
          iconKey: (k['icon_key'] as String?) ?? '',
        ),
      );
    }
    daftar.sort((a, b) => b.nilai.compareTo(a.nilai));

    return RingkasBulan(
      saldoAwal: saldoAwal,
      pemasukan: masuk,
      pengeluaran: keluar,
      perKategori: daftar,
    );
  }
}
