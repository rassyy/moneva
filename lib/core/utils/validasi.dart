// T19 - Validasi input terpusat.
//
// Semua aturan validasi form tinggal di sini, satu sumber untuk semua layar
// (L02, L09/L11, L12, L14, L16, L18). Fungsi mengembalikan String? - null
// berarti lolos.
//
// Prinsip: pesan ditulis dalam bahasa manusia, bukan kode error. Dipakai
// inline di bawah field (AppTextField.errorText), bukan snackbar - DESIGN
// bagian 5.2FIELD INPUT: "pesan error tampil inline di bawah field".

/// Batas atas nominal: 2 miliar (kartu task T19).
///
/// Dipakai juga sebagai batas kolom REAL sqflite yang aman - 2e9 jauh di bawah
/// batas presisi double, jadi nominal aman sampai nilai ini tanpa overflow
/// maupun pembulatan yang merusak (lihat test validasi_test.dart).
const double kMaksNominal = 2000000000; // Rp 2.000.000.000

/// Batas desimal nominal (kartu task T19). Lebih dari 2 desimal ditolak.
const int kMaksDesimal = 2;

/// Panjang minimum kata sandi (DESIGN L02).
const int kMinSandi = 6;

/// Batas panjang nama umum - DESIGN L14 butir 4 + L18 butir 4 sama-sama 20.
const int kMaksNama = 20;

/// Format email pragmatic: ada @, ada domain, ada titik di domain.
/// Tidakceivercek semua RFC 5322 - cukup tolak yang jelas-jelas salah.
final RegExp _polaEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Email wajib + format benar.
String? validasiEmail(String email, {required bool wajib}) {
  final mail = email.trim();
  if (mail.isEmpty) return wajib ? 'Email wajib diisi' : null;
  if (!_polaEmail.hasMatch(mail)) return 'Format email belum benar';
  return null;
}

/// Kata sandi wajib + minimal 6 karakter.
String? validasiSandi(String sandi, {required bool wajib}) {
  if (sandi.isEmpty) return wajib ? 'Kata sandi wajib diisi' : null;
  if (sandi.length < kMinSandi) return 'Minimal $kMinSandi karakter';
  return null;
}

/// Nama wajib diisi + maksimal [maks] karakter (default [kMaksNama]).
///
/// [noun] customizing nama field supaya pesan tetap berbunyi ala layarnya:
/// 'Nama pihak' (L16), 'Deskripsi' (L09), default 'Nama'.
String? validasiNama(String nama, {int maks = kMaksNama, String noun = 'Nama'}) {
  final bersih = nama.trim();
  if (bersih.isEmpty) return '$noun wajib diisi';
  if (bersih.length > maks) return '$noun maksimal $maks karakter';
  return null;
}

/// Nominal wajib > 0, maksimal [kMaksNominal], maksimal [kMaksDesimal] desimal.
///
/// [label] customizing kata di pesan, mis. 'Batas' di L12 supaya pesan
/// berbunyi "Batas harus lebih dari 0", bukan "Nominal ...".
String? validasiNominal(
  double nilai, {
  String label = 'Nominal',
  bool wajib = true,
  bool bolehNol = false,
}) {
  if (nilai.isNaN || nilai.isInfinite) return '$label tidak valid';

  // Untuk nilai opsional yang boleh nol (saldo awal L14), minus punya pesan
  // sendiri - "tidak boleh minus" lebih jujur daripada "harus lebih dari 0"
  // karena 0 di situ memang sah. Field wajib (transaksi, anggaran, hutang)
  // tetap pakai kalimat "harus lebih dari 0" yang dikunci DESIGN.
  if (nilai < 0) {
    return bolehNol ? '$label tidak boleh minus' : '$label harus lebih dari 0';
  }

  if (nilai == 0) {
    if (bolehNol || !wajib) return null;
    return '$label harus lebih dari 0';
  }
  if (nilai > kMaksNominal) {
    return '$label maksimal Rp 2 miliar';
  }
  if (_desimalLebih(nilai)) {
    return '$label maksimal $kMaksDesimal angka di belakang koma';
  }
  return null;
}

/// Jumlah digit di belakang koma, dihitung dari teks representasi double
/// supaya 1.005 yang tersimpan sebagai 1.00499999 tidak lolos diam-diam.
bool _desimalLebih(double nilai) {
  final teks = nilai.toString();
  final titik = teks.indexOf('.');
  if (titik < 0) return false;
  // Notasi eksponensial (1e+21) tidak mungkin sampai batas 2 miliar.
  if (teks.contains('e') || teks.contains('E')) return false;
  return teks.length - titik - 1 > kMaksDesimal;
}

/// Tanggal tidak boleh di masa depan - transaksi dan jatuh tempo terjadi
/// sudah atau sedang terjadi, bukan rencana.
///
/// Perbandingan sampai granularity HARI: transaksi jam 23.00 hari ini tetap
/// sah walau [sekarang] (yang dipakai buat validasi) lebih awal di hari itu.
bool tanggalDiMasaDepan(DateTime? tanggal, {DateTime? sekarang}) {
  if (tanggal == null) return false;
  final now = sekarang ?? DateTime.now();
  final a = DateTime(tanggal.year, tanggal.month, tanggal.day);
  final b = DateTime(now.year, now.month, now.day);
  return a.isAfter(b);
}

/// Pesan untuk tanggal di masa depan.
String? validasiTanggal(
  DateTime? tanggal, {
  required bool wajib,
  bool bolehMasaDepan = false,
  DateTime? sekarang,
}) {
  if (tanggal == null) return wajib ? 'Tanggal wajib diisi' : null;
  if (!bolehMasaDepan &&
      tanggalDiMasaDepan(tanggal, sekarang: sekarang)) {
    return 'Tanggal tidak boleh di masa depan';
  }
  return null;
}

/// Tanggal jatuh tempo hutang wajib diisi (DESIGN L16 butir 5) dan boleh
/// di masa depan - jatuh tempo memang rencana, bukan kejadian lampau.
String? validasiJatuhTempo(DateTime? jatuhTempo) =>
    jatuhTempo == null ? 'Tanggal jatuh tempo wajib diisi' : null;