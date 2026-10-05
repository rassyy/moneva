# Teks L17 Cara Kerja AI (naskah final, jangan diubah)

Semua kalimat di bawah ini adalah naskah final. Masukkan ke L17 apa adanya,
jangan diubah lagi, angka di dalamnya sudah dikunci supaya tidak berubah.
Tidak ada emoji. Bahasa Indonesia, gaya mahasiswa, tanpa kalimat emm dash.

## Blok 1 - Kalimat pembuka

MONEVA menebak kategori transaksi dari tulisan yang kamu ketik.
Semua prosesnya jalan di HP kamu sendiri, tidak ada data yang dikirim ke mana pun.

## Blok 2 - Cara kerjanya, 3 langkah

1. Baca tulisanmu
   MONEVA memecah tulisan jadi kata-kata, lalu mencari kata yang pernah muncul
   di data contoh transaksi mahasiswa.

2. Tebak kategori
   Model machine learning membandingkan tulisanmu dengan 1.360 contoh transaksi
   yang sudah dilabeli ke 9 kategori, lalu memilih kategori yang paling cocok.

3. Minta bantuan kalau ragu
   Kalau keyakinan model di bawah 60 persen, MONEVA tidak asal menebak.
   Kategori dibiarkan kosong dan kamu tinggal memilih sendiri.

## Blok 3 - Kalau kamu buat kategori sendiri

Kategori buatanmu diperiksa lebih dulu, sebelum model.
Jadi kalau kamu mengetik "bayar Sj crea" dan kamu mendaftarkan kata "crea"
untuk kategori Jajan, kategori itu yang dipilih, bukan perkiraan model.

## Blok 4 - Angka resmi

- 9 kategori yang dikenali
- 1.360 contoh transaksi untuk melatih model
- 95,2 persen transaksi dikenali benar dari 42 transaksi yang tidak pernah
  dilihat model sebelumnya
- Batas keyakinan 60 persen

## Blok 5 - Fitur yang berjalan di HP

- Prediksi kategori: machine learning dari data contoh transaksi
- Pencatatan otomatis: begitu selesai mengetik, kategori muncul sendiri
- Pengingat anggaran: muncul saat pemakaian mendekati batas yang kamu tentukan
- Saran keuangan: nada sarannya menyesuaikan kebiasaan belanja kamu

## Blok 6 - Batas kejujuran

MONEVA tidak bisa membaca struk bank atau aplikasi dompet digital.
Catatan tetap kamu yang mengetik sendiri seperti biasa.

Kalau transaksi seperti milikmu tidak pernah muncul di data contoh,
keyakinannya bisa rendah. Itu bukan salah aplikasi, dan kamu tetap bisa
memilih kategori sendiri.

## Blok 7 - Privasi

Data keuanganmu disimpan di HP kamu sendiri.
MONEVA tidak punya server, tidak membuatkan akun untukmu, dan tidak mengirim
apa pun ke pihak lain.
Kalau aplikasinya diuninstall, datanya ikut hilang.

## Catatan internal (jangan tampilkan di layar)

Angka 95,2 persen berasal dari pengujian held out, yaitu 42 transaksi yang tidak
dipakai untuk melatih model. Angka test pada data yang sudah dipelajari tidak dipakai
karena hasilnya selalu tinggi dan tidak jujur.