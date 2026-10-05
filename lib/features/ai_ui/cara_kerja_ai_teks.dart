// Naskah L17 Cara Kerja AI - teks final, JANGAN diubah.
//
// Sumber: docs/content/l17_teks_ai.md (naskah final, angka dikunci).
// Blok "Catatan internal" di file itu sengaja tidak ada di sini: catatan itu
// buat maintener, bukan buat layar.
//
// Bahasa Tampilan: heading tiap blok lewat LocaleController.tr (kamus minimal),
// isi blok tetap Indonesia apa adanya karena naskah finalnya begitu.

/// Judul layar + link bawah (DESIGN L17 butir 1 dan 6).
const String blokPembuka = 'MONEVA menebak kategori transaksi dari tulisan yang '
    'kamu ketik.\nSemua prosesnya jalan di HP kamu sendiri, tidak ada data '
    'yang dikirim ke mana pun.';

/// Blok 2 - 3 langkah. [judul] = baris 1, [isi] = kalimat lanjutannya.
const List<(String judul, String isi)> blokLangkah = [
  (
    'Baca tulisanmu',
    'MONEVA memecah tulisan jadi kata-kata, lalu mencari kata yang pernah '
        'muncul di data contoh transaksi mahasiswa.',
  ),
  (
    'Tebak kategori',
    'Model machine learning membandingkan tulisanmu dengan 1.360 contoh '
        'transaksi yang sudah dilabeli ke 9 kategori, lalu memilih kategori '
        'yang paling cocok.',
  ),
  (
    'Minta bantuan kalau ragu',
    'Kalau keyakinan model di bawah 60 persen, MONEVA tidak asal menebak. '
        'Kategori dibiarkan kosong dan kamu tinggal memilih sendiri.',
  ),
];

/// Blok 3 - kategori custom dicek sebelum model.
const String blokKategoriCustom =
    'Kategori buatanmu diperiksa lebih dulu, sebelum model.\n'
    'Jadi kalau kamu mengetik "bayar Sj crea" dan kamu mendaftarkan kata '
    '"crea" untuk kategori Jajan, kategori itu yang dipilih, bukan perkiraan '
    'model.';

/// Blok 4 - angka resmi (daftar bullet, persis naskah).
const List<String> blokAngkaResmi = [
  '9 kategori yang dikenali',
  '1.360 contoh transaksi untuk melatih model',
  '95,2 persen transaksi dikenali benar dari 42 transaksi yang tidak pernah '
      'dilihat model sebelumnya',
  'Batas keyakinan 60 persen',
];

/// Blok 5 - fitur yang jalan di HP.
const List<String> blokFiturOnDevice = [
  'Prediksi kategori: machine learning dari data contoh transaksi',
  'Pencatatan otomatis: begitu selesai mengetik, kategori muncul sendiri',
  'Pengingat anggaran: muncul saat pemakaian mendekati batas yang kamu '
      'tentukan',
  'Saran keuangan: nada sarannya menyesuaikan kebiasaan belanja kamu',
];

/// Blok 6 - batas kejujuran (dua paragraf, dipisah baris kosong).
const List<String> blokBatasKejujuran = [
  'MONEVA tidak bisa membaca struk bank atau aplikasi dompet digital.\n'
      'Catatan tetap kamu yang mengetik sendiri seperti biasa.',
  'Kalau transaksi seperti milikmu tidak pernah muncul di data contoh, '
      'keyakinannya bisa rendah. Itu bukan salah aplikasi, dan kamu tetap '
      'bisa memilih kategori sendiri.',
];

/// Blok 7 - privasi (DESIGN L17 butir 4: panel `card-tonal`, ikon perisai).
const String blokPrivasi =
    'Data keuanganmu disimpan di HP kamu sendiri.\n'
    'MONEVA tidak punya server, tidak membuatkan akun untukmu, dan tidak '
    'mengirim apa pun ke pihak lain.\n'
    'Kalau aplikasinya diuninstall, datanya ikut hilang.';