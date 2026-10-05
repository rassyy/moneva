// Model L14 Kelola Dompet - hitungan murni, tanpa Widget/DB (DESIGN bagian 6 L14).
//
// Saldo dompet = saldo_awal + (transaksi masuk - transaksi keluar) pada dompet
// itu. Kartu ringkasan "Total semua dompet" = jumlah saldo seluruh dompet.

import '../../core/utils/validasi.dart';

/// Batas nama dompet (DESIGN L14 butir 4: maks 20 karakter).
const int maksPanjangNamaDompet = 20;

class BarisDompet {
  const BarisDompet({
    required this.id,
    required this.nama,
    required this.saldoAwal,
    required this.isDefault,
    required this.gerak,
    required this.jumlahTransaksi,
  });

  final int id;
  final String nama;
  final double saldoAwal;
  final bool isDefault;

  /// Masuk - keluar dari t_transaksi (0 kalau belum ada transaksi).
  final double gerak;

  /// Berapa transaksi yang masih nunjuk dompet ini (dialog hapus L14 butir 5).
  final int jumlahTransaksi;

  /// Saldo berjalan: saldo awal + gerak.
  double get saldo => saldoAwal + gerak;

  /// Dompet default = tujuan pindah transaksi waktu dompet lain dihapus.
  bool get adalahDefault => isDefault;
}

/// Satu baris dompet siap render + hasil hitung daftar.
class RingkasDompet {
  const RingkasDompet({required this.baris, required this.totalSaldo});

  final List<BarisDompet> baris;

  /// Jumlah saldo semua dompet (butir 2 kartu ringkasan).
  final double totalSaldo;

  static const RingkasDompet kosong = RingkasDompet(baris: [], totalSaldo: 0);

  int get jumlah => baris.length;

  BarisDompet? get defaultDompet {
    for (final b in baris) {
      if (b.isDefault) return b;
    }
    return baris.isEmpty ? null : baris.first;
  }
}

/// Gabung t_dompet + gerak per dompet jadi baris siap render.
/// Dompet default selalu jadi baris pertama (DESIGN L14 butir 3).
RingkasDompet hitungDompet({
  required List<Map<String, Object?>> dompet,
  required Map<int, double> gerak,
  Map<int, int> jumlahTransaksi = const {},
}) {
  final baris = <BarisDompet>[];

  for (final d in dompet) {
    final id = (d['id'] as num?)?.toInt() ?? 0;
    if (id <= 0) continue;
    baris.add(
      BarisDompet(
        id: id,
        nama: ((d['nama'] as String?) ?? '').trim(),
        saldoAwal: (d['saldo_awal'] as num?)?.toDouble() ?? 0,
        isDefault: (d['is_default'] as num?) == 1,
        gerak: gerak[id] ?? 0,
        jumlahTransaksi: jumlahTransaksi[id] ?? 0,
      ),
    );
  }

  baris.sort((a, b) {
    if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
    return a.id.compareTo(b.id);
  });

  var total = 0.0;
  for (final b in baris) {
    total += b.saldo;
  }
  return RingkasDompet(baris: baris, totalSaldo: total);
}

/// Boleh hapus dompet ini? (kartu task T13 + DESIGN L14 state kosong)
/// Satu-satunya dompet tidak boleh dihapus - tidak ada lagi tempat transaksi
/// pindah kalau dompetnya hilang.
bool bolehHapusDompet({required int jumlahDompet, required bool isDefault}) =>
    jumlahDompet > 1;

/// Alasan dompet tidak bisa dihapus, buat teks di sheet edit.
String alasanTidakBisaHapus({required int jumlahDompet}) => jumlahDompet <= 1
    ? 'Dompet utama tidak bisa dihapus'
    : 'Dompet ini bisa dihapus';

/// Validasi nama dompet: wajib diisi dan maksimal 20 karakter (DESIGN L14 butir 4).
/// Memakai aturan yang sama dengan semua form (T19).
String? validasiNamaDompet(String nama) {
  final bersih = nama.trim();
  if (bersih.isEmpty) return 'Nama dompet wajib diisi';
  if (bersih.length > maksPanjangNamaDompet) {
    return 'Nama dompet maksimal $maksPanjangNamaDompet karakter';
  }
  return null;
}

/// Validasi saldo awal (T19): boleh 0, tidak boleh minus, maksimal 2 miliar.
/// Memakai aturan nominal yang sama dengan transaksi/anggaran.
String? validasiSaldoAwal(double nilai) => validasiNominal(
      nilai,
      label: 'Saldo awal',
      wajib: false,
      bolehNol: true,
    );
