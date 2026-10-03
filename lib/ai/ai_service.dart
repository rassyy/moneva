// MONEVA - fasade AI (satu pintu buat UI)
//
// Urutan keputusan kategori (Tahap 2 bagian 9.4):
//   1. keyword kategori custom  -> sumber 'keyword'
//   2. model TFLite confidence >= 0.60 -> sumber 'model'
//   3. selain itu -> null, UI wajib minta user pilih (sumber 'manual')
//
// Kategori custom diakses lewat [customKategoriId]; kategori bawaan
// memakai nama label persis seperti di dataset (lihat [labels]).
//
// Pemakaian:
//   final ai = await AiService.load();
//   final hasil = ai.kategorikan('grabfood malem2', customKeywordMap);
//   if (hasil.kategoriId != null) { ... } else { ... }

import 'moneva_classifier.dart';
import 'keyword_rule.dart';
import 'kmeans_profiler.dart';

export 'moneva_classifier.dart' show KategoriHasil;
export 'kmeans_profiler.dart' show ProfilCluster;

/// Ambang keyakinan model (DESIGN/Tahap 2): di bawah ini = tanya user.
const double kConfidenceMin = 0.60;

class HasilKategorisasi {
  /// nama label kategori bawaan, null kalau hasilnya custom/manual
  final String? kategoriLabel;

  /// id kategori custom dari DB, null kalau hasilnya model/manual
  final String? kategoriId;

  final double confidence;
  final String sumber; // 'keyword' | 'model' | 'manual'

  const HasilKategorisasi({
    this.kategoriLabel,
    this.kategoriId,
    required this.confidence,
    required this.sumber,
  });

  bool get otomatis => sumber != 'manual';
}

class AiService {
  AiService._(this._clf, this._profiler);

  final MonevaClassifier _clf;
  final KmeansProfiler _profiler;

  static Future<AiService> load() async {
    final clf = await MonevaClassifier.load();
    final profiler = await KmeansProfiler.load();
    return AiService._(clf, profiler);
  }

  /// Label kategori bawaan (9), urutan sama dengan output model.
  List<String> get labels => _clf.labels;

  /// [customKeywordMap] = kategori_id -> kata kunci lowercase dari DB
  /// (tabel t_kategori.kata_kunci, dipisah koma).
  HasilKategorisasi kategorikan(
    String deskripsi,
    Map<String, List<String>> customKeywordMap,
  ) {
    // 1. keyword custom menang duluan (user paling tahu kosakatanya)
    if (customKeywordMap.isNotEmpty) {
      final m = KeywordRule(customKeywordMap).match(deskripsi);
      if (m != null) {
        return HasilKategorisasi(
          kategoriId: m.kategori,
          confidence: 1.0,
          sumber: 'keyword',
        );
      }
    }

    // 2. model TFLite
    final KategoriHasil hasil = _clf.predict(deskripsi);
    if (hasil.confidence >= kConfidenceMin) {
      return HasilKategorisasi(
        kategoriLabel: hasil.kategori,
        confidence: hasil.confidence,
        sumber: 'model',
      );
    }

    // 3. yakinan rendah -> serahkan ke user
    return const HasilKategorisasi(confidence: 0, sumber: 'manual');
  }

  /// Profil alert dari jawaban kuis (10 fitur numerik, urutan = field
  /// 'features' di moneva_kmeans.json). Sensitivitas dipakai L12 Anggaran
  /// buat ngubah ambang strip (default 0.75), tone buat nada kalimat tips.
  ProfilCluster profilDariJawaban(List<double> jawaban) =>
      _profiler.classify(jawaban);

  void close() => _clf.close();
}
