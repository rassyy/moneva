// Model L18 Kelola Kategori - aturan murni tanpa Widget/DB
// (DESIGN.md bagian 6 L18 + PRD bagian 5 t_kategori).
//
// Dua grup di layar: 9 kategori bawaan (is_bawaan = 1, user_id NULL) dan
// kategori custom milik user (maks 20). Kategori bawaan tidak bisa diubah
// atau dihapus, hanya bisa disembunyikan dari picker (DESIGN L18 butir 2).

/// Batas kategori custom (kartu task T16 + DESIGN L18 butir 5).
const int maksKategoriKustom = 20;

/// Batas jumlah kata kunci per kategori custom (DESIGN L18 butir 4).
const int maksKataKunci = 20;

/// Batas panjang satu kata kunci (DESIGN L18 butir 4).
const int maksPanjangKataKunci = 20;

/// Batas panjang nama kategori (DESIGN L18 butir 4, maks 20).
const int maksPanjangNamaKategori = 20;

/// Satu baris kategori siap render di L18.
class BarisKategori {
  const BarisKategori({
    required this.id,
    required this.nama,
    required this.warna,
    required this.iconKey,
    required this.kataKunci,
    required this.isBawaan,
    required this.isHidden,
    required this.jumlahTransaksi,
  });

  final int id;
  final String nama;

  /// Kolom t_kategori.warna, hex atas (#F59E0B).
  final String warna;

  /// Kolom t_kategori.icon_key, kunci pool DESIGN bagian 9.
  final String iconKey;

  /// t_kategori.kata_kunci sudah dipecah jadi daftar kata lowercase.
  final List<String> kataKunci;

  final bool isBawaan;
  final bool isHidden;

  /// Berapa transaksi yang masih nunjuk kategori ini (penentu hapus vs sembunyi).
  final int jumlahTransaksi;
}

/// Hasil hitung daftar L18: dua grup + counter "n dari 20 kategori kustom".
class DaftarKategori {
  const DaftarKategori({required this.bawaan, required this.custom});

  static const DaftarKategori kosong = DaftarKategori(bawaan: [], custom: []);

  final List<BarisKategori> bawaan;
  final List<BarisKategori> custom;

  int get jumlahCustom => custom.length;

  /// DESIGN L18 butir 5: "{n} dari 20 kategori kustom".
  String get counter =>
      '$jumlahCustom dari $maksKategoriKustom kategori kustom';

  bool get batasTercapai => jumlahCustom >= maksKategoriKustom;

  /// Semua nama kategori (bawaan + custom) lowercase, buat cek duplikat.
  Set<String> get namaLower => {
        for (final b in bawaan) b.nama.toLowerCase(),
        for (final c in custom) c.nama.toLowerCase(),
      };
}

/// Gabung baris t_kategori jadi daftar siap render (bawaan + custom).
/// [jumlahTransaksiPerKategori] diisi dari query transaksi per kategori.
DaftarKategori hitungKategori({
  required List<Map<String, Object?>> bawaan,
  required List<Map<String, Object?>> custom,
  Map<int, int> jumlahTransaksiPerKategori = const {},
}) {
  BarisKategori? ubah(Map<String, Object?> k) {
    final id = (k['id'] as num?)?.toInt() ?? 0;
    if (id <= 0) return null;
    return BarisKategori(
      id: id,
      nama: ((k['nama'] as String?) ?? '').trim(),
      warna: ((k['warna'] as String?) ?? '').trim(),
      iconKey: ((k['icon_key'] as String?) ?? '').trim(),
      kataKunci: pecahKataKunci((k['kata_kunci'] as String?) ?? ''),
      isBawaan: (k['is_bawaan'] as num?) == 1,
      isHidden: (k['is_hidden'] as num?) == 1,
      jumlahTransaksi: jumlahTransaksiPerKategori[id] ?? 0,
    );
  }

  return DaftarKategori(
    bawaan: [for (final k in bawaan) ?ubah(k)],
    custom: [for (final k in custom) ?ubah(k)],
  );
}

/// Pecah t_kategori.kata_kunci (satu string, dipisah koma) jadi daftar kata.
/// Aturan kontrak AI (PRD bagian 8): lowercase + trim + buang spasi ganda.
/// Input user juga boleh "kopi,  teh ,kopi" -> ['kopi', 'teh'] (duplikat
/// ikut dibuang supaya baris kategori tidak menampilkan kata yang sama 2x).
List<String> pecahKataKunci(String mentah) {
  final hasil = <String>[];
  final dilihat = <String>{};
  for (final bagian in mentah.split(',')) {
    // Spasi beruntun jadi satu spasi (kategori custom bisa dua kata: "sopa buntut").
    final kata = bagian.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    if (kata.isEmpty) continue;
    if (dilihat.add(kata)) hasil.add(kata);
  }
  return hasil;
}

/// Kebalikan [pecahKataKunci] - disimpan ke t_kategori.kata_kunci.
String gabungKataKunci(List<String> kata) => kata.join(',');

/// Bersihkan input kata kunci dari user: satu kata (Enter/koma) dari teks.
/// Batas panjang 20 karakter, spasi beruntun dirapatkan, huruf kecil.
String? rapikanKataKunci(String mentah) {
  final kata = mentah.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  if (kata.isEmpty) return null;
  return kata.length > maksPanjangKataKunci
      ? kata.substring(0, maksPanjangKataKunci)
      : kata;
}

/// Validasi nama kategori custom.
/// - wajib diisi, maksimal 20 karakter (DESIGN L18 butir 4)
/// - tidak boleh sama dengan kategori bawaan atau custom lain (case-insensitive)
/// - [kecualiId] dipakai waktu edit supaya nama lamanya tidak dianggap duplikat
String? validasiNamaKategori(
  String nama, {
  required Set<String> namaDipakai,
  int? kecualiId,
  required bool modeEdit,
}) {
  final bersih = nama.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (bersih.isEmpty) return 'Nama kategori wajib diisi';
  if (bersih.length > maksPanjangNamaKategori) {
    return 'Nama kategori maksimal $maksPanjangNamaKategori karakter';
  }
  final kunci = bersih.toLowerCase();
  if (namaDipakai.contains(kunci)) {
    return modeEdit
        ? 'Ada kategori lain dengan nama ini'
        : 'Kategori dengan nama ini sudah ada';
  }
  return null;
}

/// Validasi daftar kata kunci kategori custom (DESIGN L18 butir 4 + T19).
String? validasiKataKunci(List<String> kata) {
  if (kata.isEmpty) return 'Minimal 1 kata kunci';
  if (kata.length > maksKataKunci) {
    return 'Maksimal $maksKataKunci kata kunci';
  }
  for (final k in kata) {
    if (k.length > maksPanjangKataKunci) {
      return 'Satu kata kunci maksimal $maksPanjangKataKunci karakter';
    }
  }
  return null;
}

/// Hasil aksi hapus kategori custom (kartu task T16):
/// - belum dipakai transaksi -> benar-benar dihapus
/// - sudah dipakai -> TIDAK dihapus, disembunyikan dari picker
enum HasilHapusKategori { dihapus, disembunyikan, ditolak }

/// Boleh hapus kategori custom? Kategori bawaan tidak punya jalur hapus sama
/// sekali (DESIGN L18 butir 2: tidak ada tombol hapus).
bool bolehHapusKategori(BarisKategori baris) => !baris.isBawaan;

/// Alasan kategori tidak bisa dihapus - dipakai pesan di dialog.
String? alasanTidakBolehHapus(BarisKategori baris) {
  if (baris.isBawaan) {
    return 'Kategori bawaan tidak bisa dihapus karena dipakai label analisis otomatis';
  }
  return null;
}