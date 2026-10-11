import '../../core/date/sekarang.dart';
import '../../core/utils/formatter.dart';

/// Filter daftar L10 (DESIGN.md bagian 6 L10 butir 3 + kartu task T10):
/// chip jenis (semua/masuk/keluar), filter kategori, search deskripsi,
/// plus chip "Hari ini" dan "Semua dompet" (fix Tahap 3 - multi-select
/// bebas, semua filter digabung).
class FilterRiwayat {
  const FilterRiwayat({
    this.jenis = 'semua',
    this.kategoriId,
    this.kata = '',
    this.hariIni = false,
    this.dompetId,
  });

  /// 'semua' | 'masuk' | 'keluar'
  final String jenis;
  final int? kategoriId;
  final String kata;

  /// Chip "Hari ini": hanya transaksi pada hari kalender sekarang.
  final bool hariIni;

  /// Chip "Semua dompet": null = semua dompet.
  final int? dompetId;

  bool get aktif =>
      jenis != 'semua' ||
      kategoriId != null ||
      kata.isNotEmpty ||
      hariIni ||
      dompetId != null;
}

/// Terapkan semua filter ke baris join t_transaksi (urutan tetap dari DAO).
List<Map<String, Object?>> terapkanFilter(
  List<Map<String, Object?>> baris,
  FilterRiwayat filter,
) {
  final kata = filter.kata.trim().toLowerCase();
  final jam = sekarang();
  final hariIni = DateTime(jam.year, jam.month, jam.day);

  return baris.where((b) {
    if (filter.jenis != 'semua' && b['jenis'] != filter.jenis) return false;
    if (filter.kategoriId != null) {
      final id = (b['kategori_id'] as num?)?.toInt();
      if (id != filter.kategoriId) return false;
    }

    if (kata.isNotEmpty) {
      final deskripsi = ((b['deskripsi'] as String?) ?? '').toLowerCase();
      final kategori = ((b['kategori_nama'] as String?) ?? '').toLowerCase();
      if (!deskripsi.contains(kata) && !kategori.contains(kata)) return false;
    }

    if (filter.hariIni) {
      final t = DateTime.tryParse((b['tanggal'] as String?) ?? '');
      if (t == null || DateTime(t.year, t.month, t.day) != hariIni) {
        return false;
      }
    }

    if (filter.dompetId != null) {
      final id = (b['dompet_id'] as num?)?.toInt();
      if (id != filter.dompetId) return false;
    }

    return true;
  }).toList();
}

/// Satu grup hari di daftar L10: label + total di kanan label (butir 6).
class GrupHari {
  const GrupHari({required this.label, required this.total, required this.baris});

  final String label;

  /// Net hari itu: total masuk - total keluar.
  final double total;

  final List<Map<String, Object?>> baris;
}

/// Label grup (DESIGN L10 butir 4): 'Hari Ini' / 'Kemarin' / '12 Oktober 2025'.
///
/// Jam dibaca lewat [sekarang] (bukan DateTime.now) supaya searah dengan
/// filter "Hari ini" dan deterministik di golden test.
String labelGrupTanggal(String iso) {
  final t = DateTime.tryParse(iso);
  if (t == null) return '';
  final now = sekarang();
  final hariIni = DateTime(now.year, now.month, now.day);
  final beda = hariIni.difference(DateTime(t.year, t.month, t.day)).inDays;
  if (beda <= 0) return 'Hari Ini';
  if (beda == 1) return 'Kemarin';
  return tanggalPanjang(iso);
}

/// Kelompokkan baris (sudah urut terbaru dulu) per hari kalender.
List<GrupHari> kelompokPerHari(List<Map<String, Object?>> baris) {
  final grup = <String, GrupHari>{};
  final urutan = <String>[];

  for (final b in baris) {
    final iso = (b['tanggal'] as String?) ?? '';
    final kunci = iso.isEmpty ? '' : iso.substring(0, 10);
    final nominal = ((b['nominal'] as num?) ?? 0).toDouble();
    final masuk = b['jenis'] == 'masuk';
    final delta = masuk ? nominal : -nominal;

    final lama = grup[kunci];
    if (lama == null) {
      urutan.add(kunci);
      grup[kunci] = GrupHari(
        label: labelGrupTanggal(iso),
        total: delta,
        baris: [b],
      );
    } else {
      grup[kunci] = GrupHari(
        label: lama.label,
        total: lama.total + delta,
        baris: [...lama.baris, b],
      );
    }
  }

  return [for (final k in urutan) grup[k]!];
}
