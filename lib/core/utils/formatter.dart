// Formatter angka - lebar 720..? pola Rp tanpa desimal (DESIGN.md bagian 4).

/// 450000 -> '450.000' (pemisah titik id, koma en).
String formatRibuan(num nilai, {String pemisah = '.'}) {
  final bulat = nilai.toInt().abs();
  final teks = bulat.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < teks.length; i++) {
    if (i > 0 && (teks.length - i) % 3 == 0) buffer.write(pemisah);
    buffer.write(teks[i]);
  }
  final tanda = nilai < 0 ? '-' : '';
  return '$tanda$buffer';
}

/// 450000 -> 'Rp 450.000', -25000 -> '-Rp 25.000'.
String formatRupiah(num nilai, {String pemisah = '.'}) {
  final tanda = nilai < 0 ? '-' : '';
  return '${tanda}Rp ${formatRibuan(nilai.abs(), pemisah: pemisah)}';
}

/// 'Rp 450.000 / 450.000 / ' -> 450000 (angka saja, 0 kalau tak ada).
int bacaNominal(String teks) =>
    int.tryParse(teks.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

const _bulanPendek = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

const _bulanPanjang = <String>[
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String _dua(int n) => n.toString().padLeft(2, '0');

/// 1..12 -> 'Januari' (kategori chip periode L12).
String namaBulan(int bulan) =>
    (bulan >= 1 && bulan <= 12) ? _bulanPanjang[bulan - 1] : '';

/// '2026-10' -> 'Oktober 2026' (label chip periode L12 butir 1).
String labelPeriode(String kunci) {
  final bagian = kunci.split('-');
  if (bagian.length < 2) return kunci;
  final bulan = int.tryParse(bagian[1]);
  if (bulan == null) return kunci;
  final nama = namaBulan(bulan);
  return nama.isEmpty ? kunci : '$nama ${bagian[0]}';
}

/// DateTime -> '2025-10-03T14:30:00' (format kolom t_transaksi.tanggal).
String isoTanpaZona(DateTime t) =>
    '${t.year}-${_dua(t.month)}-${_dua(t.day)}'
    'T${_dua(t.hour)}:${_dua(t.minute)}:${_dua(t.second)}';

/// '2025-10-03T14:30:00' -> '3 Okt 2025' (DESIGN.md bagian 4).
String tanggalPendek(String iso) {
  final t = DateTime.tryParse(iso);
  if (t == null) return '';
  return '${t.day} ${_bulanPendek[t.month - 1]} ${t.year}';
}

/// '2025-10-03T14:30:00' -> '3 Oktober 2025' (grup daftar L10).
String tanggalPanjang(String iso) {
  final t = DateTime.tryParse(iso);
  if (t == null) return '';
  return '${t.day} ${_bulanPanjang[t.month - 1]} ${t.year}';
}

/// '2025-10-03T14:30:00' -> '14.30' (DESIGN.md bagian 4).
String jamDari(String iso) {
  final t = DateTime.tryParse(iso);
  if (t == null) return '';
  return '${_dua(t.hour)}.${_dua(t.minute)}';
}
