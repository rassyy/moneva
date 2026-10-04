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

/// 450000 -> 'Rp 450.000'.
String formatRupiah(num nilai, {String pemisah = '.'}) =>
    'Rp ${formatRibuan(nilai, pemisah: pemisah)}';

/// 'Rp 450.000 / 450.000 / ' -> 450000 (angka saja, 0 kalau tak ada).
int bacaNominal(String teks) =>
    int.tryParse(teks.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
