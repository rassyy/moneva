// MONEVA - K-Means profiling keuangan (4 klaster)
// Dipakai HANYA untuk: (1) sensitivitas peringatan, (2) nada kalimat saran.
// Label klaster TIDAK ditampilkan ke user (keputusan desain).
//
// Asset: assets/model/moneva_kmeans.json
//   - features (10), mean/std (z-score), centroids [4][10],
//     cluster_mapping: cluster -> {sensitivity, tone, internal_name}
//
// Urutan fitur WAJIB sama dengan jawaban kuis yang dikirim ke classify().

import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

class ProfilCluster {
  final double sensitivity; // ambang peringatan, mis. 0.75 = 75%
  final String tone;        // 'santai' | 'menengah' | 'waspada' | 'ketat'
  const ProfilCluster(this.sensitivity, this.tone);
}

class KmeansProfiler {
  KmeansProfiler._(this._mean, this._std, this._centroids, this._mapping);

  final List<double> _mean;
  final List<double> _std;
  final List<List<double>> _centroids;
  final Map<int, Map<String, dynamic>> _mapping;

  static const String _asset = 'assets/model/moneva_kmeans.json';

  static Future<KmeansProfiler> load() async {
    final json = jsonDecode(await rootBundle.loadString(_asset))
        as Map<String, dynamic>;
    final mean = (json['mean'] as List).map((e) => (e as num).toDouble()).toList();
    final std = (json['std'] as List).map((e) => (e as num).toDouble()).toList();
    final centroids = (json['centroids'] as List)
        .map((row) => (row as List).map((e) => (e as num).toDouble()).toList())
        .toList();
    final mapping = <int, Map<String, dynamic>>{};
    final rawMapping = json['cluster_mapping'] as Map<String, dynamic>;
    for (final e in rawMapping.entries) {
      mapping[int.parse(e.key)] = e.value as Map<String, dynamic>;
    }
    return KmeansProfiler._(mean, std, centroids, mapping);
  }

  /// [jawaban] = 10 nilai numerik urut sesuai field 'features' di JSON.
  /// Aman dikasih nilai 0 untuk fitur yang tidak dijawab (conditional question).
  ProfilCluster classify(List<double> jawaban) {
    if (jawaban.length != _mean.length) {
      throw ArgumentError(
          'jumlah fitur ${jawaban.length}, harusnya ${_mean.length}');
    }
    // z-score
    final z = List<double>.filled(_mean.length, 0);
    for (var i = 0; i < _mean.length; i++) {
      final s = _std[i] == 0 ? 1.0 : _std[i];
      z[i] = (jawaban[i] - _mean[i]) / s;
    }
    // centroid terdekat (jarak euclidean kuadrat, tanpa akar = lebih cepat)
    var best = 0;
    var bestD = double.infinity;
    for (var c = 0; c < _centroids.length; c++) {
      var d = 0.0;
      for (var i = 0; i < z.length; i++) {
        final diff = z[i] - _centroids[c][i];
        d += diff * diff;
      }
      if (d < bestD) {
        bestD = d;
        best = c;
      }
    }
    final m = _mapping[best] ?? {'sensitivity': 0.75, 'tone': 'menengah'};
    return ProfilCluster(
      (m['sensitivity'] as num).toDouble(),
      m['tone'] as String,
    );
  }
}
