// MONEVA - kategori buatan pengguna (keyword rule)
// Urutan di AiService: keyword custom -> TFLite -> pilihan manual user.
// Keyword dicek per kategori dengan word-boundary (bukan substring),
// supaya "grabfood" tidak kena rule "grab" kategori Transportasi.
//
// Kategori bawaan TIDAK pakai file ini (langsung model).
// Kategori custom: user daftarkan keyword-nya di L17 Kelola Kategori.

class KeywordMatch {
  final String kategori;
  final String kata;
  const KeywordMatch(this.kategori, this.kata);
}

class KeywordRule {
  /// [custom] = kategori_id -> daftar kata kunci (sudah lowercase dari DB)
  final Map<String, List<String>> custom;

  KeywordRule(this.custom);

  /// Cari keyword custom yang cocok di [deskripsi].
  /// Kalau lebih dari satu kategori cocok, menang yang kata paling panjang
  /// (paling spesifik), bukan urutan map.
  KeywordMatch? match(String deskripsi) {
    final text = ' ${deskripsi.toLowerCase()} ';
    KeywordMatch? best;
    var bestLen = 0;
    custom.forEach((kategoriId, kataList) {
      for (final k in kataList) {
        if (k.isEmpty) continue;
        // word-boundary: \b pakai escape biar aman untuk tanda baca
        final re = RegExp(r'(?<![\p{L}\p{N}])' + RegExp.escape(k) + r'(?![\p{L}\p{N}])',
            unicode: true);
        if (re.hasMatch(text) && k.length > bestLen) {
          best = KeywordMatch(kategoriId, k);
          bestLen = k.length;
        }
      }
    });
    return best;
  }
}
