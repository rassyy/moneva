// Model L16 Hutang Piutang - hitungan murni, tanpa Widget/DB.
//
// arah: 'hutang' | 'piutang', status: 'berjalan' | 'lunas' (PRD bagian 5).
// Sisa = nominal - dibayar. Kartu ringkasan L16 = total sisa tab aktif.

import '../../core/utils/formatter.dart';
import '../../core/utils/validasi.dart';

const String arahHutang = 'hutang';
const String arahPiutang = 'piutang';

const String statusBerjalan = 'berjalan';
const String statusLunas = 'lunas';

/// Batas panjang nama pihak (T19, sama dengan batas nama dompet/kategori).
const int maksPanjangNamaPihak = 20;

// Sisa tagihan dalam hitungan hari terhadap jatuh tempo (DESIGN L16 butir 4):
// - lebih dari 3 hari : chip netral, cuma tanggal
// - 1..3 hari         : "Jatuh tempo {n} hari lagi" (`warning` 15%)
// - 0                 : "Jatuh tempo hari ini" (`danger` 15%)
// - < 0               : "Terlambat {n} hari" (`danger` 15%)
// Rumusnya di [BarisHutang.chipJatuhTempo].

class BarisHutang {
  const BarisHutang({
    required this.id,
    required this.arah,
    required this.namaPihak,
    required this.nominal,
    required this.dibayar,
    required this.tanggalJatuhTempo,
    required this.status,
  });

  final int id;

  /// 'hutang' (kamu bayar) | 'piutang' (kamu terima).
  final String arah;

  final String namaPihak;
  final double nominal;

  /// Sudah dibayar. Default 0, tapi schema menyediakan kolomnya buat cicilan
  /// nanti; DESIGN L16 sendiri belum punya aksi cicilan.
  final double dibayar;

  /// ISO date dari kolom tanggal_jatuh_tempo (bisa null = ga ada batas).
  final String? tanggalJatuhTempo;

  /// 'berjalan' | 'lunas'.
  final String status;

  bool get sudahLunas => status == statusLunas;
  bool get adalahPiutang => arah == arahPiutang;

  /// Sisa tagihan: nominal - dibayar, minimal 0.
  double get sisa {
    final kurang = nominal - dibayar;
    return kurang < 0 ? 0 : kurang;
  }

  /// Sisa dalam hari terhadap jatuh tempo. null kalau tidak ada tanggal.
  int? hariSisa({DateTime? sekarang}) {
    final iso = tanggalJatuhTempo;
    if (iso == null || iso.isEmpty) return null;
    final jatuh = DateTime.tryParse(iso);
    if (jatuh == null) return null;
    final now = sekarang ?? DateTime.now();
    final a = DateTime(now.year, now.month, now.day);
    final b = DateTime(jatuh.year, jatuh.month, jatuh.day);
    return b.difference(a).inDays;
  }

  /// Chip jatuh tempo (DESIGN L16 butir 4).
  ChipJatuhTempo chipJatuhTempo({DateTime? sekarang}) {
    final hari = hariSisa(sekarang: sekarang);
    if (hari == null) {
      return const ChipJatuhTempo(
        label: 'Tanpa batas waktu',
        tone: ChipNada.netral,
      );
    }
    if (hari < 0) {
      return ChipJatuhTempo(
        label: 'Terlambat ${hari.abs()} hari',
        tone: ChipNada.danger,
      );
    }
    if (hari == 0) {
      return const ChipJatuhTempo(
        label: 'Jatuh tempo hari ini',
        tone: ChipNada.danger,
      );
    }
    if (hari <= 3) {
      return ChipJatuhTempo(
        label: 'Jatuh tempo $hari hari lagi',
        tone: ChipNada.warning,
      );
    }
    return ChipJatuhTempo(
      label: tanggalPendek(tanggalJatuhTempo!),
      tone: ChipNada.netral,
    );
  }
}

enum ChipNada { netral, warning, danger }

class ChipJatuhTempo {
  const ChipJatuhTempo({required this.label, required this.tone});
  final String label;
  final ChipNada tone;

  @override
  bool operator ==(Object other) =>
      other is ChipJatuhTempo && other.label == label && other.tone == tone;

  @override
  int get hashCode => Object.hash(label, tone);
}

/// Ringkasan satu tab (L16 butir 3): total sisa + jumlah belum lunas.
class RingkasHutang {
  /// Ringkasan nol - dipakai sebelum data dimuat.
  static const nol = RingkasHutang(
    totalSisa: 0,
    belumLunas: 0,
    sudahLunas: 0,
  );

  const RingkasHutang({
    required this.totalSisa,
    required this.belumLunas,
    required this.sudahLunas,
  });

  final double totalSisa;
  final int belumLunas;

  /// Berapa baris di tab ini yang sudah lunas (chip di kartu riwayat).
  final int sudahLunas;

  bool get kosong => belumLunas == 0 && sudahLunas == 0;
}

/// Hitung ringkasan + urut daftar dari baris mentah t_hutang_piutang.
/// Urut: yang paling mendesak dulu (terlambat, jatuh tempo terdekat, lalu
/// nominal terbesar). Lunas diurutkan paling akhir.
RingkasHutang hitungHutang({
  required List<Map<String, Object?>> berjalan,
  required List<Map<String, Object?>> lunas,
  DateTime? sekarang,
}) {
  var total = 0.0;
  for (final r in berjalan) {
    final nominal = ((r['nominal'] as num?) ?? 0).toDouble();
    final dibayar = ((r['dibayar'] as num?) ?? 0).toDouble();
    total += nominal - dibayar;
  }

  return RingkasHutang(
    totalSisa: total < 0 ? 0 : total,
    belumLunas: berjalan.length,
    sudahLunas: lunas.length,
  );
}

/// Urutkan baris siap render: belum lunus dulu (paling mendesak di atas),
/// lalu lunas.
List<BarisHutang> urutBaris(List<BarisHutang> masuk, {DateTime? sekarang}) {
  final salinan = List<BarisHutang>.of(masuk);
  salinan.sort((a, b) {
    if (a.sudahLunas != b.sudahLunas) return a.sudahLunas ? 1 : -1;

    final ha = a.hariSisa(sekarang: sekarang);
    final hb = b.hariSisa(sekarang: sekarang);
    if (ha != null && hb != null && ha != hb) return ha.compareTo(hb);
    if (ha != null && hb == null) return -1;
    if (ha == null && hb != null) return 1;

    if (a.sisa != b.sisa) return b.sisa.compareTo(a.sisa);
    return a.id.compareTo(b.id);
  });
  return salinan;
}

/// Validasi input (T19): nama pihak wajib + maks 20 karakter, nominal > 0
/// dan maksimal 2 miliar, tanggal jatuh tempo wajib.
///
/// Batas atas nominal sengaja ikut: t_hutang_piutang.nominal kolom REAL,
/// dan angka 2 miliar aman di sana (lihat test/core/validasi_test.dart).
String? validasiHutang({
  required String nama,
  required double nominal,
  required DateTime? jatuhTempo,
}) {
  final eNama = validasiNama(nama, maks: maksPanjangNamaPihak, noun: 'Nama pihak');
  if (eNama != null) return eNama;

  final eNominal = validasiNominal(nominal);
  if (eNominal != null) return eNominal;

  return validasiJatuhTempo(jatuhTempo);
}
