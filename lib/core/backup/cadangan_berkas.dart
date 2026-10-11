// MONEVA - akses berkas buat T20: simpan ekspor lewat share sheet (Android
// bisa memilih "Downloads"), baca impor lewat file picker milik user.
//
// Dua kelas di sini dipisah dari CadanganService supaya logika export/import
// bisa dites tanpa plugin (flutter test tidak punya share sheet / file
// picker). UI memanggil [LayananBerkasCadangan] - implementasi aslinya
// [BerkasCadangan], tes memakai fake.

import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';

abstract class LayananBerkasCadangan {
  /// Bagikan file cadangan ke share sheet. Balik [namaFile] kalau sukses,
  /// null kalau user membatalkan / share gagal.
  Future<String?> simpan({required String isi, required String namaFile});

  /// Buka file picker, balik isi file terpilih sebagai teks.
  /// null kalau user membatalkan pilihan.
  Future<String?> pilih();
}

class BerkasCadangan implements LayananBerkasCadangan {
  const BerkasCadangan();

  @override
  Future<String?> simpan({
    required String isi,
    required String namaFile,
  }) async {
    final bytes = Uint8List.fromList(utf8.encode(isi));
    // XFile.fromData hanya menyimpan `name` di metadata; share sheet Android
    // tetap menamai file tujuan UUID acak. fileNameOverrides yang benar-benar
    // dipakai, jadi nama "moneva-backup-YYYYMMDD-HHmm.json" sampai ke user.
    final hasil = await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            bytes,
            mimeType: 'application/json',
            name: namaFile,
          ),
        ],
        fileNameOverrides: [namaFile],
        title: 'Cadangan MONEVA',
        subject: namaFile,
      ),
    );
    // dismissed = user menutup share sheet tanpa memilih tujuan.
    return hasil.status == ShareResultStatus.success ? namaFile : null;
  }

  @override
  Future<String?> pilih() async {
    final hasil = await FilePicker.pickFiles(
      dialogTitle: 'Pilih file cadangan MONEVA',
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (hasil.isEmpty) return null;
    final bytes = await hasil.first.readAsBytes();
    return utf8.decode(bytes, allowMalformed: true);
  }
}
