// Task 1a - classifier TFLite OPSIONAL (bug Tahap 3: runtime TFLite gagal
// load model -> seluruh AiService.load() melempar -> keyword kustom ikut
// mati di L09/L18).
//
// Di test host interpreter TFLite tidak tersedia (MissingPluginException)
// - persis skenario classifier gagal di perangkat. Yang diuji:
//   - load() tetap sukses tanpa classifier (service tetap terbentuk)
//   - keyword custom tetap menang: sumber 'keyword', confidence 1.0
//   - tanpa keyword + tanpa model -> sumber 'manual'
//   - K-Means profilDariJawaban tetap jalan (moneva_kmeans.json, non-TFLite)

import 'package:flutter_test/flutter_test.dart';
import 'package:moneva/ai/ai_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('classifier gagal load: AiService tetap terbentuk, tanpa model', () async {
    final ai = await AiService.load();
    // Model TFLite ga ada di test host -> service wajib tetap jalan.
    expect(ai.adaClassifier, isFalse);
    expect(ai.labels, isEmpty);
    ai.close();
  });

  test('classifier gagal: keyword custom tetap menang (sumber keyword)', () async {
    final ai = await AiService.load();
    final hasil = ai.kategorikan('laundry kiloan', {'1337': ['laundry']});
    expect(hasil.sumber, 'keyword');
    expect(hasil.kategoriId, '1337');
    expect(hasil.confidence, 1.0);
    expect(hasil.otomatis, isTrue);
    ai.close();
  });

  test('classifier gagal + tanpa keyword: jatuh ke manual', () async {
    final ai = await AiService.load();
    final hasil = ai.kategorikan('kopi susu', const {});
    expect(hasil.sumber, 'manual');
    expect(hasil.otomatis, isFalse);
    expect(hasil.kategoriId, isNull);
    expect(hasil.kategoriLabel, isNull);
    ai.close();
  });

  test('K-Means profilDariJawaban tetap jalan tanpa classifier TFLite', () async {
    final ai = await AiService.load();
    expect(ai.adaClassifier, isFalse); // classifier gagal di test host
    final profil = ai.profilDariJawaban(List<double>.filled(10, 0));
    expect(profil.sensitivity, greaterThan(0));
    expect(profil.tone, isNotEmpty);
    ai.close();
  });
}
