// MONEVA - auto kategorisasi transaksi
// Model: LogisticRegression (TF-IDF unigram) diekspor ke TFLite
// Asset yang dibutuhkan di assets/:
//   - model/moneva_classifier.tflite  (5.256 byte)
//   - model/moneva_tokenizer.json     (11.960 byte, 414 token + idf)
//
// Pakai di pubspec.yaml:
//   dependencies:
//     tflite_flutter: ^0.11.0
//   assets:
//     - assets/model/moneva_classifier.tflite
//     - assets/model/moneva_tokenizer.json

import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart' show rootBundle;
import 'package:tflite_flutter/tflite_flutter.dart';

class KategoriHasil {
  final String kategori;
  final double confidence;
  const KategoriHasil(this.kategori, this.confidence);
  @override
  String toString() => '$kategori ($confidence)';
}

class MonevaClassifier {
  MonevaClassifier._(this._labels, this._tokens, this._idf, this._vocabSize);

  final List<String> _labels;
  final Map<String, int> _tokens; // token -> index
  final List<double> _idf; // index -> idf
  final int _vocabSize;

  late final Interpreter _interpreter;
  late final Tensor _input;

  static Future<MonevaClassifier> load() async {
    final raw = await rootBundle
        .loadString('assets/model/moneva_tokenizer.json');
    final json = jsonDecode(raw) as Map<String, dynamic>;

    final labels = (json['labels'] as List).cast<String>();
    final vocabSize = json['vocab_size'] as int;
    final tokensRaw = json['tokens'] as Map<String, dynamic>;

    final tokens = <String, int>{};
    final idf = List<double>.filled(vocabSize, 0);
    for (final e in tokensRaw.entries) {
      final v = e.value as List;
      final idx = v[0] as int;
      tokens[e.key] = idx;
      idf[idx] = v[1].toDouble();
    }

    final cls = MonevaClassifier._(labels, tokens, idf, vocabSize);
    final options = InterpreterOptions()..threads = 1;
    cls._interpreter = await Interpreter.fromAsset(
      'assets/model/moneva_classifier.tflite',
      options: options,
    );
    cls._input = cls._interpreter.getInputTensor(0);
    return cls;
  }

  List<String> get labels => _labels;

  /// tokenizer: lowercase + regex \b\w\w+\b (sama persis dengan sklearn)
  List<String> tokenize(String text) =>
      RegExp(r'\b\w\w+\b').allMatches(text.toLowerCase()).map((m) => m.group(0)!).toList();

  /// TF-IDF: sublinear tf (1 + ln(count)) x idf, lalu normalisasi L2.
  /// Dilakukan di Dart karena preprocessing teks bukan bagian graph TFLite.
  List<double> vectorize(String text) {
    final vec = List<double>.filled(_vocabSize, 0);
    final counts = <int, int>{};
    for (final t in tokenize(text)) {
      final i = _tokens[t];
      if (i == null) continue;
      counts[i] = (counts[i] ?? 0) + 1;
    }
    if (counts.isEmpty) return vec;
    var sumSq = 0.0;
    for (final e in counts.entries) {
      final v = (1.0 + log(e.value)) * _idf[e.key];
      vec[e.key] = v;
      sumSq += v * v;
    }
    final norm = sqrt(sumSq);
    if (norm > 0) {
      for (var i = 0; i < _vocabSize; i++) {
        vec[i] /= norm;
      }
    }
    return vec;
  }

  /// prediksi 1 baris deskripsi -> [kategori, confidence]
  KategoriHasil predict(String deskripsi) {
    final input = [vectorize(deskripsi)];
    final output = [List<double>.filled(_labels.length, 0)];
    _interpreter.run(input, output);
    final probs = output[0];

    var best = 0;
    for (var i = 1; i < probs.length; i++) {
      if (probs[i] > probs[best]) best = i;
    }
    return KategoriHasil(_labels[best], probs[best]);
  }

  void close() => _interpreter.close();
}
