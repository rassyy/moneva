// MONEVA - format file cadangan JSON (T20 export/import).
//
// Satu file = satu backup, isi semua data user aktif dari 9 tabel PRD bagian 5
// beserta relasinya (kategori bawaan ikut keluar biar kategori_id di
// t_transaksi tetap ada waktu dibaca di HP lain).
//
// Struktur file:
//   {
//     "format": "moneva-backup",
//     "versi_format": 1,
//     "dibuat_pada": "2026-10-05T14:30:00.000",
//     "tabel": { "t_user": [ {...} ], ..., "t_peringatan": [ {...} ] }
//   }
//
// Validasi selalu jalan SEBELUM ada tulis ke DB (lihat CadanganService.impor)
// supaya file rusak ditolak tanpa menyentuh data lama.

import 'dart:convert';

/// Penanda format - beda dari format lain (mis. file tempahan) ditolak.
const String formatCadangan = 'moneva-backup';

/// Versi skema isi file. Naik kalau kolom/tabel berubah; file versi lama di
/// bawah ini tetap boleh dibaca selama kolom wajibnya masih ada.
const int versiCadangan = 1;

/// Urutan tabel saat MENULIS (induk dulu) dan saat menghapus (dibalik, anak
/// dulu) - t_user terakhir dihapus biar baris anak tidak jadi yatim walau
/// foreign key lagi mati (sqflite default).
const List<String> tabelCadangan = [
  't_user',
  't_jawaban_kuis',
  't_profil_keuangan',
  't_kategori',
  't_transaksi',
  't_dompet',
  't_anggaran',
  't_hutang_piutang',
  't_peringatan',
];

/// Urutan hapus mode Ganti (kebalikan [tabelCadangan]).
const List<String> tabelHapusCadangan = [
  't_peringatan',
  't_anggaran',
  't_hutang_piutang',
  't_dompet',
  't_transaksi',
  't_jawaban_kuis',
  't_profil_keuangan',
  't_kategori',
  't_user',
];

/// Nama tampilan tiap tabel buat dialog preview / pesan error.
const Map<String, String> namaTabel = {
  't_user': 'Akun',
  't_jawaban_kuis': 'Jawaban kuis',
  't_profil_keuangan': 'Profil keuangan',
  't_kategori': 'Kategori',
  't_transaksi': 'Transaksi',
  't_dompet': 'Dompet',
  't_anggaran': 'Anggaran',
  't_hutang_piutang': 'Hutang piutang',
  't_peringatan': 'Peringatan',
};

/// Kolom yang WAJIB ada di tiap baris file (persis CREATE TABLE PRD bagian 5
/// + kolom auth T03 di t_user). Nilainya boleh null, yang tidak boleh
/// hilang adalah kunci fieldnya.
const Map<String, List<String>> kolomWajib = {
  't_user': [
    'id',
    'email',
    'nama',
    'status',
    'tema',
    'bahasa',
    'izin_notifikasi',
    'dibuat_pada',
    'password_hash',
    'sesi_aktif',
  ],
  't_jawaban_kuis': [
    'id',
    'user_id',
    'kode_pertanyaan',
    'jawaban_nominal',
    'jawaban_pilihan',
  ],
  't_profil_keuangan': [
    'id',
    'user_id',
    'hasil_kmeans',
    'skor_sensitivitas',
    'batas_aman_per_bulan',
    'target_nabung',
  ],
  't_kategori': [
    'id',
    'user_id',
    'nama',
    'warna',
    'icon_key',
    'kata_kunci',
    'is_bawaan',
    'is_hidden',
  ],
  't_transaksi': [
    'id',
    'user_id',
    'kategori_id',
    'dompet_id',
    'jenis',
    'nominal',
    'deskripsi',
    'tanggal',
    'sumber_prediksi',
    'confidence',
  ],
  't_dompet': ['id', 'user_id', 'nama', 'saldo_awal', 'is_default'],
  't_anggaran': ['id', 'user_id', 'kategori_id', 'periode', 'batas_nominal'],
  't_hutang_piutang': [
    'id',
    'user_id',
    'arah',
    'nama_pihak',
    'nominal',
    'dibayar',
    'tanggal_jatuh_tempo',
    'status',
  ],
  't_peringatan': [
    'id',
    'user_id',
    'anggaran_id',
    'kategori_id',
    'level',
    'persen_pemakaian',
    'sudah_dibaca',
    'dibuat_pada',
  ],
};

/// Isi file cadangan yang lolos validasi.
class IsiCadangan {
  const IsiCadangan(this.tabel);

  final Map<String, List<Map<String, Object?>>> tabel;

  int jumlah(String nama) => tabel[nama]?.length ?? 0;

  /// Total baris semua tabel - buat pesan konfirmasi mode Ganti.
  int get total => tabelCadangan.fold(0, (sum, t) => sum + jumlah(t));
}

/// Hasil baca + validasi file: [galat] null berarti [isi] terisi.
class HasilBaca {
  const HasilBaca.benar(this.isi) : galat = null;

  const HasilBaca.salah(this.galat) : isi = null;

  /// Pesan jelas buat user (selalu berbahasa Indonesia, siap ditampilkan).
  final String? galat;

  final IsiCadangan? isi;

  bool get valid => galat == null;
}

/// Baca file JSON + validasi skema. File rusak / bukan cadangan MONEVA /
/// versi format tidak dikenal semuanya balik [HasilBaca.salah] dengan pesan
/// yang bisa langsung dibaca user.
HasilBaca bacaCadangan(String teks) {
  if (teks.trim().isEmpty) {
    return const HasilBaca.salah(
      'File kosong - pilih file cadangan MONEVA yang benar.',
    );
  }
  Object? terurai;
  try {
    terurai = jsonDecode(teks);
  } on FormatException {
    return const HasilBaca.salah(
      'File bukan JSON yang valid - file mungkin rusak atau bukan cadangan '
      'MONEVA.',
    );
  }
  return validasiCadangan(terurai);
}

/// Validasi objek JSON yang sudah di-decode (dipisah dari [bacaCadangan]
/// biar bisa dites tanpa lewat teks).
HasilBaca validasiCadangan(Object? terurai) {
  if (terurai is! Map) {
    return const HasilBaca.salah(
      'Isi file bukan objek JSON - file ini bukan cadangan MONEVA.',
    );
  }

  final peta = terurai.map((k, v) => MapEntry(k.toString(), v));

  final format = peta['format'];
  if (format != formatCadangan) {
    final isiFormat = (format ?? 'kosong').toString();
    return HasilBaca.salah(
      'File ini bukan cadangan MONEVA (format "$isiFormat" tidak dikenal). '
      'Pilih file moneva-backup-*.json.',
    );
  }

  final versi = peta['versi_format'];
  if (versi is! int || versi < 1) {
    return const HasilBaca.salah(
      'Versi format di file tidak ada atau tidak valid - file mungkin rusak.',
    );
  }
  if (versi > versiCadangan) {
    return HasilBaca.salah(
      'File memakai format v$versi, sedangkan aplikasi ini baru mendukung '
      'v$versiCadangan. Perbarui MONEVA dulu.',
    );
  }

  final tabel = peta['tabel'];
  if (tabel is! Map) {
    return const HasilBaca.salah(
      'Bagian "tabel" tidak ada di file - file cadangan tidak lengkap.',
    );
  }

  final isi = <String, List<Map<String, Object?>>>{};
  for (final nama in tabelCadangan) {
    if (!tabel.containsKey(nama)) {
      return HasilBaca.salah(
        'Tabel "$nama" tidak ada di file - file cadangan tidak lengkap.',
      );
    }
    final baris = tabel[nama];
    if (baris is! List) {
      return HasilBaca.salah('Tabel "$nama" bukan daftar baris.');
    }
    final wajib = kolomWajib[nama] ?? const <String>[];
    final bersih = <Map<String, Object?>>[];

    for (var i = 0; i < baris.length; i++) {
      final baris1 = baris[i];
      if (baris1 is! Map) {
        return HasilBaca.salah('Baris ke-${i + 1} tabel $nama bukan objek.');
      }

      final row = <String, Object?>{};
      for (final kolom in wajib) {
        if (!baris1.containsKey(kolom)) {
          return HasilBaca.salah(
            'Baris ke-${i + 1} tabel $nama tidak punya field wajib "$kolom".',
          );
        }
        row[kolom] = baris1[kolom];
      }

      final id = row['id'];
      if (id is! int) {
        return HasilBaca.salah(
          'Baris ke-${i + 1} tabel $nama tidak punya id yang valid.',
        );
      }
      // Kolom di luar daftar wajib dibuang - tabel di DB tidak punya kolom
      // itu dan bikin insert gagal.
      bersih.add(row);
    }
    isi[nama] = bersih;
  }

  return HasilBaca.benar(IsiCadangan(isi));
}

/// Tulis isi cadangan jadi teks JSON rapi (indent 2) siap dibagi via share
/// sheet.
String tulisCadangan(
  Map<String, List<Map<String, Object?>>> tabel, {
  DateTime? waktu,
}) {
  final jam = (waktu ?? DateTime.now()).toIso8601String();
  return const JsonEncoder.withIndent('  ').convert({
    'format': formatCadangan,
    'versi_format': versiCadangan,
    'dibuat_pada': jam,
    'tabel': {
      for (final nama in tabelCadangan) nama: tabel[nama] ?? const [],
    },
  });
}

/// Nama file ekspor: `moneva-backup-YYYYMMDD-HHmm.json` (kartu task T20).
String namaBerkasCadangan([DateTime? waktu]) {
  final w = waktu ?? DateTime.now();
  String dua(int n) => n.toString().padLeft(2, '0');
  return 'moneva-backup-${w.year}${dua(w.month)}${dua(w.day)}-'
      '${dua(w.hour)}${dua(w.minute)}.json';
}

/// Jumlah baris per tabel - buat preview impor dan dialog mode Ganti.
Map<String, int> hitungTabel(IsiCadangan isi) => {
  for (final nama in tabelCadangan) nama: isi.jumlah(nama),
};
