# MONEVA - Design System Master

**MONEVA - Mobile Expense, Financial Analysis and AI Recommendation**

Dokumen desain tunggal buat project Proyek Akhir matkul Pemrograman Mobile (Flutter).
Sumber rujukan buat: wireframe, prompt Stitch, ekspor Figma (Ghazy), sampai coding.

| | |
|---|---|
| Versi | 1.0 |
| Terakhir ubah | 3 Oktober 2026 |
| Layar | 18 (L1-L18) |
| Tema | Teal (default), Navy, Soft Pink |
| Bahasa | Indonesia Santai (default), Indonesia Formal, English |
| Dokumen terkait | `Tahap1_Identifikasi_Masalah.docx`, `stitch-master-prompt.md`, `wireframe/*.png` |

**Cara pakai dokumen ini**
- Ghazy: baca bagian 3 (Token), 5 (Komponen), 6 (Layar). Jangan ubah value token tanpa kabar ke tim.
- Stitch / AI generator: kasih bagian 3 + 6, itu intinya.
- Coding Flutter: bagian 3 + 5 + 7, semua konstanta ambil dari sini.

---

## 1. Ringkasan Produk

### 1.1 Masalah
Mahasiswa sering kehabisan uang sebelum akhir bulan tanpa tahu habisnya ke mana. Catatan manual ribet, aplikasi yang ada cuma nampilin angka tanpa ngasih tau "kamu harus ngapain".

### 1.2 Solusi
MONEVA mencatat pengeluaran, lalu kasih dua hal yang jarang ada di app sejenis:
1. **Anggaran personal** - bukan persentase baku, tapi dihitung dari jawaban kuis onboarding (pemasukan, kos, makan, langganan, prioritas).
2. **Peringatan dini** - badge dan notif di 75% / 90% / 100% biar pengguna sadar sebelum kehabisan, bukan setelah.

### 1.3 Dua fitur AI (wajib transparan, ada halaman L17)
| Fitur | Teknik | Jalan di |
|---|---|---|
| Klasifikasi kategori otomatis dari teks deskripsi | TensorFlow Lite (9 kategori bawaan) | on-device |
| Profiling keuangan (tentukan sensitivitas alert + nada rekomendasi) | K-Means dari jawaban kuis | on-device |

Aturan khusus: **kategori custom user dicek dulu pakai kata kunci, baru fallback ke TFLite.**

### 1.4 Suasana visual
Bersih, muda, ruang kosong banyak, angka besar gampang kebaca, ga norak. Bukan app bank, bukan app investasi. Ini app yang dibuka 3x sehari.

### 1.5 Suara teks (tone)
Santai, teman sebaya, singkat, angka duluan. Boleh pakai "kamu/lu" sesuai pilihan bahasa.
- Boleh: "Makanan udah 92% nih, sisa Rp 36.000"
- Jangan: "Kami mohon maaf, terjadi kelebihan kuota anggaran pada kategori..."
- Jangan (contoh kalimat yang dilarang): klaim umum kayak "pengelolaan keuangan di era sekarang penting" tanpa data

---

## 2. Arsitektur & Alur

### 2.1 Alur onboarding (sekali jalan)
```
Splash (L1)
  → Login / Registrasi (L2)
  → Pilih Status: Mahasiswa / Umum (L3)
  → Kuis 12 pertanyaan, 1 layar 1 pertanyaan (L4, template x12)
  → Pilih Tema Warna (L5)
  → Pilih Bahasa (L6)
  → Hasil Rencana Keuangan (L7)
  → Beranda (L8)
```
Syarat: L4 wajib 12 jawaban tersimpan (kecuali yang conditional), baru L7 muncul.
Lanjutan dari L7 selalu ke L8. Onboarding ga diulang kecuali user pilih "Ulangi Kuis" di L13.

### 2.2 Navigasi utama (bottom nav 4 tab)
```
[ Beranda L8 ]  [ Riwayat L10 ]  [ Anggaran L12 ]  [ Profil L13 ]
```
Halaman stack (tanpa bottom nav): L9, L11, L14, L15, L16, L17, L18.

### 2.3 Peta layar & jalur masuk
| ID | Layar | Masuk dari | Keluar ke |
|---|---|---|---|
| L1 | Splash | launch | L2 / L8 (kalau sesi ada) |
| L2 | Login / Registrasi | L1 | L3 |
| L3 | Pilih Status | L2 | L4 |
| L4 | Kuis (template) | L3, L13 (ulang) | L4 berikutnya → L5 |
| L5 | Pilih Tema | L4 | L6 |
| L6 | Pilih Bahasa | L5 | L7 |
| L7 | Hasil Rencana Keuangan | L6, L13 | L8 |
| L8 | Beranda | overal | L9 (FAB), L10, L15 (lonceng), L16 (kartu hutang), L12 (strip alert) |
| L9 | Tambah Transaksi | FAB L8, edit dari L11 | L8 / L10 |
| L10 | Riwayat | nav | L11 |
| L11 | Detail / Edit / Hapus | L10, L9 | L10 |
| L12 | Anggaran | nav, strip alert L8 | L12 (ubah batas) |
| L13 | Profil | nav | L5, L6, L14, L17, L18, L4 (ulang), logout ke L2 |
| L14 | Kelola Dompet | L13, dropdown dompet L9 | L13 |
| L15 | Daftar Peringatan | lonceng L8 | L12 / L16 |
| L16 | Hutang Piutang | kartu hutang L8, L15 | L8 |
| L17 | Cara Kerja AI | L13 | L13 |
| L18 | Kelola Kategori | L13 | L13 |

### 2.4 Aturan navigasi balik
- Tombol X di L9 = buang perubahan, balik ke layar asal.
- Tombol back di L4 = mundur 1 pertanyaan, jawaban sebelumnya tetap tersimpan.
- Back dari L7 = balik ke L6 (bisa ganti bahasa).
- Semua halaman stack wajib punya affordance back (← kiri atau geser dari tepi).

---

## 3. Design Tokens

### 3.1 Tiga tema warna (user pilih di L5)

| Token | Teal (default) | Navy | Soft Pink |
|---|---|---|---|
| `primary` | `#0F766E` | `#1E3A5F` | `#BE185D` |
| `primary-light` | `#14B8A6` | `#3B82F6` | `#F472B6` |
| `primary-container` | `#F0FDFA` | `#EFF6FF` | `#FDF2F8` |
| `on-primary` | `#FFFFFF` | `#FFFFFF` | `#FFFFFF` |

Ganti `primary` + turunannya doang. Semua token lain ikut tema, kecuali 3.2 dan 3.3.

### 3.2 Neutral (fixed, semua tema)

| Token | Hex | Pemakaian |
|---|---|---|
| `surface` | `#FFFFFF` | kartu, field, sheet |
| `background` | `#F8FAFC` | latar layar |
| `text-primary` | `#0F172A` | judul, angka |
| `text-secondary` | `#64748B` | label, subteks, caption |
| `text-disabled` | `#94A3B8` | teks tombol nonaktif |
| `border` | `#E2E8F0` | garis kartu, divider, field |
| `scrim` | `rgba(15,23,42,0.45)` | overlay dialog & sheet |

### 3.3 Status (fixed)

| Token | Hex | Pemakaian |
|---|---|---|
| `success` | `#22C55E` | transaksi masuk, tabungan tercapai, lunas |
| `warning` | `#F59E0B` | alert 75-90%, strip offline, jatuh tempo dekat |
| `danger` | `#EF4444` | alert >90%, hapus, lewat jatuh tempo |
| `info` | `#3B82F6` | badge belum dibaca, tips |

### 3.4 Warna kategori (FIXED, tidak ikut tema)
Kategori diapp harus warna yang sama di semua tema, biar grafik kebaca konsisten.

| Kategori | Hex | | Kategori | Hex |
|---|---|---|---|---|
| Makanan & Minuman | `#F59E0B` | | Kos & Tempat Tinggal | `#14B8A6` |
| Transportasi | `#3B82F6` | | Tagihan & Langganan | `#EF4444` |
| Hiburan | `#8B5CF6` | | Lainnya | `#6B7280` |
| Belanja Online | `#EC4899` | | Kesehatan | `#22C55E` |
| Kuliah | `#6366F1` | | | |

Catatan: warna kategori celah sama dengan token status (Makanan `#F59E0B` = warning, Kesehatan `#22C55E` = success). Ga masalah karena konteksnya beda (chip/donut vs strip alert), tapi **jangan taruh keduanya dalam satu list tanpa label teks**.

### 3.5 Tipografi
Font: **Plus Jakarta Sans**, fallback **Inter**, fallback sistem.

| Style | Size / Weight | Pemakaian |
|---|---|---|
| `display` | 28 / 700 | angka saldo, nominal besar di L9 |
| `title` | 20 / 700 | judul layar |
| `heading` | 16 / 600 | judul kartu |
| `body` | 14 / 400 | isi, daftar, jawaban kuis |
| `body-medium` | 14 / 600 | tombol, nilai penting |
| `caption` | 12 / 400 | subteks, keterangan |
| `overline` | 10 / 600, tracking +0.5 | label di atas field, grup list |
| `numeric-small` | 14 / 700 | nominal di daftar transaksi |

Line height: 1.2 untuk display/title, 1.4 untuk sisanya.

### 3.6 Spacing, radius, dimensi
- Grid: **4px**. Pakai nilai kelipatan: 4, 8, 12, 16, 20, 24, 32.
- Padding layar horizontal: **16px** (di semua lebar).
- Radius: kartu **16**, field & tombol **12**, sheet atas **24**, chip/pill **999**, gambar/ikon kecil **8**.
- Tinggi tombol utama **52**, tombol kecil **40**, field **56** (nominal besar **88**).
- Bottom nav tinggi **64** + safe area. FAB **56**, jarak 16 dari tepi kanan, 16 di atas bottom nav.
- Icon size: **24** (dalam list), **32** (di kartu), **16** (inline/trailing).
- Divider tebal 1, warna `border`.
- Elevation: kartu normal **0 (pakai border 1px `border`)**, sheet **8**, dialog **12**, FAB **4**. Ga ada bayangan tebal.

### 3.7 Ikon
Gaya **outline, stroke 2px, rata tengah**, radius sudut 8. Ukuran sesuai 3.6.
Sumber: pool 64 ikon (bagian 9). Tiap kategori punya ikon tetap, ga boleh beda antar layar.

---

## 4. Format Data

- Mata uang: **Rp tanpa desimal**. Panjang: `Rp 450.000`. Di daftar padat boleh tanpa `Rp` (`-25.000`) asal kolomnya jelas, tapi **detail selalu pakai `Rp`**.
- Angka besar (display): tanpa `Rp`, label "Rp" kecil di depan atau kata "Sisa saldo" di atas.
- Tanggal: `3 Okt 2025` (id) / `3 Oct 2025` (en). Jam: `14.30` (id) / `2:30 PM` (en).
- Keluar = warna `text-primary` (hitam) di daftar, **bukan merah**. Masuk = `success`.
  Merah dipakai khusus alert/lewat batas, biar maknanya tajam.
- Persen alert selalu bulatkan ke bawah (`92%` dari 92.4%).

---

## 5. Komponen

Semua komponen punya 4 varian state: **default, pressed, disabled, error (kalau relevan)**.

### 5.1 Tombol
| Varian | Style |
|---|---|
| Primary | isi `primary`, teks `on-primary`, tinggi 52, radius 12, body-medium |
| Secondary | isi `primary-container`, teks `primary`, ukuran sama |
| Outline | transparan, border 1 `border`, teks `text-primary` |
| Text | teks `primary`, tanpa latar, tinggi 40 |
| Danger | isi `danger`, teks putih |
| Disabled | isi `#E2E8F0`, teks `text-disabled` |

### 5.2 Field input
- Tinggi 56, radius 12, border 1 `border`, latar `surface`.
- Label di atas (overline, `text-secondary`), placeholder `text-disabled`.
- Focus: border 2 `primary`. Error: border 2 `danger` + teks `danger` 12px di bawah, jarak 4.
- Field nominal: prefix `Rp`, teks 24/700, keyboard angka.
- Semua field punya helper text opsional dan error text (ruangnya selalu dialokasikan, ga ngedorong layout).

### 5.3 Kartu
Putih, radius 16, border 1 `border`, padding 16, jarak antar kartu 12.
Subvarian: `card-tonal` isi `primary-container` tanpa border (dipakai di L7, L17).

### 5.4 Chip
Tinggi 28 (chip kecil 24), padding-x 12, radius 999, teks 12.
Varian: `chip-neutral` (isi `border`), `chip-selected` (isi `primary`, teks putih), `chip-category` (isi warna kategori 15%, teks warna kategori 100%, ikon 16 kiri), `chip-dismissible` (ada × kanan).

### 5.5 Baris transaksi (dipakai L8, L10, L11)
Tinggi 64. Kiri: ikon kategori 40x40 (radius 12, latar warna kategori 15%) + kolom (nama 14/600, subteks 12 `text-secondary` = kategori · jam).
Kanan: nominal 14/700 rata kanan, di bawahnya chip kecil opsional (mis. nama dompet).

### 5.6 Progress bar kategori (L12, L7)
Tinggi 8, radius 4, latar `border`.
Isi: hijau <75%, `warning` 75-89%, `danger` >=90%.
Angka persen 12/700 rata kanan di atas baris, teks "Rp 300.000 / Rp 450.000" 12 `text-secondary`.
Kalau lewat 100%: bar penuh, tambah label `danger` "Melebihi Rp 12.000".

### 5.7 Bar chart (L8 top-3 kategori)
Tinggi 10, radius 5, latar `border`.
Isi **warna kategori**, lebar = nilai / nilai TERBESAR (bukan 100%).
Urut dari terbesar. Label nama kiri, persen kanan (12/700 untuk terbesar, 12 biasa sisanya).

### 5.8 Donut (L8)
Diameter 64, tebal ring 12, tengah kosong isi angka display kecil (`68%` 16/700 + `sisa` 10 `text-secondary`).
Potongan warna kategori, sisanya `border`.
Legend di **bawah** ring, baris 16px: titik warna 8 + nama + persen. Ga boleh sejajar samping (ruang ga cukup).

### 5.9 Bottom nav
4 item sama rata, ikon 24 + label 10. Aktif: ikon terisi + teks `primary`. Nonaktif: outline + `text-secondary`.
Indikator aktif: ikon berubah (filled), bukan titik tambahan.

### 5.10 Strip alert (L8)
Tinggi 48, radius 12, padding-x 16.
Level 75-89%: latar `warning` 15%, ikon `!` `warning`, teks `text-primary`.
Level >=90%: latar `danger` 15%, border 1 `danger`.
Isi: pesan 14/600 + tombol Text "Lihat" `primary` di kanan.
Strip selalu muncul paling banyak **1** (kategori paling mendesak).

### 5.11 Badge lonceng
Ikon lonceng 24 di header. Badge bulat `danger`, diameter 16, angka 10/700 putih. Muncul kalau ada peringatan belum dibaca.

### 5.12 Sheet (bottom sheet)
Radius atas 24, handle 36x4 `border`, padding 16 + safe area, scrim 3.2.
Dipakai: form tambah dompet (L14), form tambah hutang (L16), picker kategori (L9), picker warna/bahasa opsional.
Punya judul 16/600 + tombol tutup X 24.

### 5.13 Dialog
Lebar max 320, radius 16, padding 24. Judul 16/600, isi 14 `text-secondary`, tombol horizontal (Batal text, aksi utama primary/danger).

### 5.14 Skeleton
Warna `border`, animasi shimmer 1.2s. Bentuk mengikuti layout aslinya (kartu 88 tinggi, baris 64). Dipakai saat load data lokal pertama kali.

### 5.15 Toast / snackbar
Di atas bottom nav, radius 12, latar `text-primary`, teks putih 14, durasi 2.5s, ada aksi undo untuk hapus (L11, L14).

---

## 6. Spesifikasi 18 Layar

Ketentuan umum semua layar:
- Latar `background`, padding horizontal 16, konten mulai di bawah status bar.
- Judul layar 20/700 rata kiri (kalau ada top bar).
- Layar utama (L8, L10, L12, L13) punya bottom nav, konten punya padding bawah 80.
- Layar stack punya affordance back.
- Semua layar wajib punya 4 state: **loading (skeleton), kosong (ilustrasi + tombol aksi), error (pesan + "Coba lagi"), offline (strip di bawah header)**.

---

### L1 - Splash
Latar `primary` penuh. Logo MONEVA putih di tengah, tagline "Catat. Analisis. Saran." 14 `on-primary` 70% di bawah logo. Jarak 16.
Tanpa elemen lain, tanpa tombol. Durasi 1.5s → L2 (atau L8 kalau sesi aktif).

### L2 - Login / Registrasi
- Logo + "Masuk ke MONEVA" (20/700).
- Primary penuh: "Lanjutkan dengan Google", ikon G 20 di kiri.
- Divider: garis - "atau" - garis, teks 12 `text-secondary`.
- Field Email (keyboard email), Field Kata Sandi (suffix eye toggle).
- Primary: "Masuk".
- Teks tengah 12: "Belum punya akun? Daftar" (bagian "Daftar" `primary`).
- **State error**: border merah di kedua field + "Email atau sandi salah" `danger` 12 di bawah field sandi.
- **State loading**: tombol jadi spinner, field disabled.

### L3 - Pilih Status
- Judul: "Kamu sekarang?" 20/700. Sub: "Buat nentuin pertanyaan yang kamu isi" 14 `text-secondary`.
- 2 kartu vertikal tinggi 160, jarak 12:
  - **Saya Mahasiswa** - ikon toga 32 - "Kos, kampus, uang saku" 12.
  - **Saya Umum** - ikon briefcase 32 - "Gaji, kebutuhan rumah" 12.
- Terpilih: border 2 `primary`, latar `primary-container`, ikon `primary`.
- Primary "Lanjut" menempel bawah (disabled kalau belum pilih).
- **Konsekuensi pilihan** (dipakai L4 dan L7): Umum ganti teks Q3 jadi "Tempat tinggal per bulan", Q4 jadi "Transportasi kerja per minggu", Q12 ganti opsi "Bayar cicilan" jadi "Bayar cicilan SPP/UKT".

### L4 - Kuis Onboarding (template, ulang 13x)

Deviasi 2026-10-17 (T23, disetujui user): tambah Q0 "Nama kamu siapa?" (tipe teks, wajib, tanpa Lewati, urutan pertama). Jawaban Q0 disimpan di kolom `jawaban_pilihan` `t_jawaban_kuis` (tanpa migrasi skema) dan menulis `t_user.nama` supaya sapaan L08 + profil L13 pakai nama asli. Default sapaan fallback diganti "Pengguna" (sebelumnya "Rasya", hardcoded). Nominal diformat titik ribuan LIVE saat ketik (sebelumnya cuma saat blur), mengikuti pola L09. Nominal card dan kartu opsi dibuat fleksibel (tanpa tinggi fixed 88/48) demi responsif di medium phone.
Struktur:
1. Top bar: ← (kiri) + judul tengah "Kuis Keuangan".
2. Progress: bar 8 tinggi `primary` (nomor/13) + label "3 dari 13" 12 `text-secondary` kanan bawah (konstan 13, soal conditional bikin jumlah tampil variatif).
3. Pertanyaan 20/700, max 3 baris.
4. Helper 14 `text-secondary` 1 baris (opsional).
5. Area jawaban.
6. Primary "Lanjut" menempel bawah. Disabled kalau wajib belum diisi. Link "Lewati (opsional)" 12 `text-secondary` di bawah, cuma buat Q5/Q12 (Q0 tak bisa dilewati).

Tiga tipe jawaban (satu layar cuma pakai SATU tipe):

| Tipe | Bentuk | Dipakai di |
|---|---|---|
| A. Nominal | field 88, prefix Rp, angka 34/700, keyboard angka | Q1, Q3, Q4, Q6, Q7, Q9, Q11 |
| B. Pilihan ganda | 3-4 kartu tinggi 48, radio 18 di kiri, teks 14. Terpilih: border 2 `primary` + radio terisi `primary` | Q2, Q8, Q10, Q12 |
| C. Multi-select | chip wrap, `chip-selected` untuk yang aktif, opsi "Ga ada" melepas semua pilihan lain | Q5 |

Isi 12 pertanyaan:

| # | Pertanyaan | Tipe | Opsi / catatan |
|---|---|---|---|
| Q1 | Pemasukan bulanan kamu berapa? | A | nominal, wajib |
| Q2 | Udah include biaya kos/tempat tinggal belum? | B | "Udah, gua yang bayar" / "Belum, dibayarin orang tua" / "Ga ngekos" |
| Q3 | Biaya tempat tinggal per bulan berapa? | A | muncul hanya kalau Q2 ≠ Ga ngekos |
| Q4 | Transportasi per minggu habis berapa? | A | helper: "Boleh perkiraan aja, nanti bisa diubah." |
| Q5 | Ada langganan rutin? | C | Streaming / Paket data atau WiFi / Cloud storage / Cicilan HP atau laptop / Lainnya / Ga ada |
| Q6 | Total langganan per bulan berapa? | A | muncul hanya kalau Q5 ≠ Ga ada |
| Q7 | Makan sehari habis berapa? | A | wajib |
| Q8 | Sering belanja online ga? | B | Jarang (kurang dari 2x sebulan) / Kadang (1-2x seminggu) / Sering (hampir tiap hari) |
| Q9 | Rata-rata sekali belanja online habis berapa? | A | muncul hanya kalau Q8 ≠ Jarang |
| Q10 | Prioritas keuangan kamu? | B | Nabung dulu / Kebutuhan dulu / Ga terlalu mikir nabung |
| Q11 | Target nabung per bulan berapa? | A | boleh 0 |
| Q12 | Ada rencana pengeluaran besar? | B | Beli laptop atau HP / Bayar cicilan / Liburan / Ga ada / Lainnya |

Validasi: nominal > 0 (kecuali Q11 boleh 0). Nominal diketik bebas, diformat otomatis pakai titik ribuan saat blur.
Geser ke kiri/tombol Lanjut maju. Jawaban tersimpan lokal tiap kali pindah.

### L5 - Pilih Tema Warna
- Judul "Pilih tampilan favoritmu" 20/700.
- 3 kartu preview lebar penuh, tinggi 132: mock mini (kartu saldo kecil + tombol + donut) memakai palet tema masing-masing, nama tema 16/600 di bawah.
- Terpilih: border 2 `primary-light` + centang 20 di pojok kanan atas.
- Primary "Lanjut".
- Default terpilih: Teal.

### L6 - Pilih Bahasa
- Judul "Bahasa tampilan" 20/700.
- 3 kartu, tinggi 76. Tiap kartu: nama bahasa 16/600 + contoh 12 `text-secondary`:
  - **Indonesia Formal** - "Sisa anggaran Anda Rp 50.000"
  - **Indonesia Santai** - "Sisa duitmu tinggal 50rb nih"
  - **English** - "You have Rp 50,000 left"
- Terpilih: border 2 `primary` + centang.
- Catatan 12 `text-secondary` di bawah: "Bisa diganti kapan aja di Profil."
- Primary "Lanjut".

### L7 - Hasil Rencana Keuangan
1. Overline "RENCANA KEUANGAN KAMU" + judul "Ini perkiraanmu bulan ini" 20/700.
2. `card-tonal` ringkasan, 3 baris (label 12 kiri, nilai 16/700 kanan):
   - Pemasukan - Rp 1.500.000
   - Pengeluaran tetap - Rp 780.000
   - **Sisa dialokasikan - Rp 720.000** (nilai 20/700, di atas garis)
3. Chip `chip-category` netral: "Profil: Seimbang". 12: label profil cuma buat di app, bukan buat pengguna hafal.
4. Panel peringatan (hanya kalau kebiasaan ga muat): latar `warning` 15%, radius 12, ikon 24, judul "Kebiasaan kamu ga muat sama budget" 14/600, isi 12.
   Contoh: "Pola makan kamu Rp 25.000/hari, padahal budget sisa cuma Rp 15.000/hari."
5. Judul "Alokasi per kategori" 16/600 + daftar 9 baris:
   ikon 24 (latar warna kategori 15%) · nama 14/600 · kanan 2 baris: "Rp 450.000 / bulan" 14/700 + "maks Rp 15.000/hari" 12 `text-secondary`.
6. Dua pilihan di area bawah (T24, 2026-10-17, disetujui user):
   - Primary "Pakai rekomendasi anggaran" → pasang saran alokasi kuis untuk periode bulan berjalan (`lib/data/rencana_anggaran.dart` `pasangRencana`), snackbar sukses/laporan 0 baris, lalu → L8. Kalau 0 baris (kuis ulang + baris lama sudah ada) user diarahkan ke L12.
   - Secondary "Atur sendiri nanti" → langsung L8 tanpa memasang apa pun.

Kategori yang tampil: semua kecuali "Lainnya" (dapat 0 alokasi default, muncul di L12 saja).

### L8 - Beranda
Urutan ke atas ke bawah:
1. **Header** (tinggi 72, `surface`): "Pagi, Rasya" 17/700 + "Jumat, 3 Oktober" 12 `text-secondary`. Kanan: ikon lonceng 24 + badge (5.11).
   Sapaan: pagi <11, siang 11-15, sore 15-18, malam >18.
2. **Strip offline** (24, latar `warning` 20%, teks 12 center): "Lagi offline, data nyusul." Hanya kalau offline.
3. **Kartu saldo** (tinggi 96, `card-tonal` radius 16):
   label "Sisa saldo" 12 `text-secondary` · angka 28/700 (`1.020.000`) · "dari Rp 1.500.000" 12 `text-secondary`.
   Kanan bawah: chip "Profil: Seimbang" 12 `surface`.
4. **Strip alert** (5.10). Teks: "{kategori} udah {persen}% nih, sisa {nilai}". Tombol "Lihat" → L12.
5. **Widget "Paling banyak menghabiskan"** (kartu, tinggi 116):
   judul 16/600 + 3 bar (5.7). Bar terbesar diberi label persen 12/700.
6. **Kartu hutang** (tinggi 48): ikon 24 · kiri "Harus terima" 12 + "Rp 130.000" 14/700 · kanan "Harus bayar" 12 + "Rp 50.000" 14/700 · chevron.
   Nilai yang 0 tetap tampil (biar user sadar fitur ada). Tap → L16.
7. **Dua kartu sejajar** (tinggi 116, lebar masing-masing sisa/2 - 6):
   - Kiri: donut (5.8) + legend 3 baris.
   - Kanan: "Terakhir" 12/700 `text-secondary` + 3 baris transaksi ringkas (ikon 18 + nama 9 + "Hari ini" 7 | nominal 9/700 kanan, tanpa Rp). Scroll buat lihat 5.
8. **FAB** (56) di celah kartu dan bottom nav, kanan 16.
9. **Bottom nav**, tab Beranda aktif.

State:
- Loading: skeleton untuk semua blok di atas.
- Kosong (belum ada transaksi): kartu saldo tetap (sisa = pemasukan), widget diganti kartu kosong "Belum ada transaksi. Mulai catat yang pertama." + tombol Secondary "Tambah" → L9.
- Error: blok data diganti kartu error + "Coba lagi". Header dan bottom nav tetap ada.

### L9 - Tambah Transaksi
Halaman modal, tanpa bottom nav.

State (deviasi disetujui 2026-10-11): empty state "kategori & dompet belum ada" pada pemilih di L9 berasal dari implementasi, bukan desain. Dengan "Dompet Utama" kini di-seed otomatis di ProfilController.ambilData (fix B1), state itu tidak tercapai pada alur normal; dibiarkan sebagai pengaman saat DB benar-benar kosong. Tidak ada perubahan UI.
1. Top bar: judul tengah "Tambah Transaksi" + X kanan 24.
2. Segmented control (tinggi 44, latar `border`, radius 12): **Keluar** (aktif: `surface`, teks `primary`, elevasi ringan) | Masuk. Default Keluar.
3. Field nominal (88): prefix Rp, angka 34/700, keyboard angka. Diformat titik ribuan live.
4. Field deskripsi (56): placeholder "Misal: grabfood nasi padang".
5. **Chip prediksi kategori** - muncul setelah ≥2 karakter, delay 300ms:
   `chip-category` warna kategori + teks kategori 14/600 + subteks "dianalisis otomatis · ketuk buat ganti" 12 `text-secondary` + chevron.
   Tap → sheet picker kategori (9 bawaan + custom, grup "Kategori kamu" di bawah).
   Saat loading: chip skeleton (kotak 240x40 shimmer) + "Menganalisis..." 12.
   Urutan pencocokan: **kata kunci custom → TFLite → Lainnya**.
6. Dua field sejajar: Tanggal (default hari ini, date picker) · Dompet (default dompet aktif, tap → sheet pilihan dompet).
7. Space untuk error (5.2).
8. Primary penuh "Simpan" → simpan, balik ke layar asal, tampil toast "Tersimpan".

Validasi: nominal > 0 → "Nominal harus lebih dari 0". Deskripsi wajib → "Deskripsi wajib diisi".
Setelah simpan, chip prediksi ikut tersimpan sebagai kategori transaksi, plus flag `auto_categorized=true` (biar di L11 bisa ditulis "dianalisis otomatis").

### L10 - Riwayat
1. Top bar: "Riwayat" 20/700 + ikon filter 24 kanan.
2. Search bar (48, radius 12, latar `surface`, ikon kiri): "Cari transaksi..." (cari di nama/kategori).
3. Chip filter wrap horizontal: "Semua kategori" / "Hari ini" / "Semua dompet". Aktif = `chip-selected`.
4. Daftar dikelompokkan per tanggal: label grup 12/700 `text-secondary` ("Hari Ini", "Kemarin", "12 Oktober 2025"), lalu baris transaksi (5.5).
   Group header lengket (sticky) saat scroll.
5. Bottom nav, tab Riwayat aktif.
6. Jumlah total per grup ditulis di sebelah kanan label grup.

State: loading skeleton 6 baris · kosong (belum ada transaksi / filter ga cocok) · error.

### L11 - Detail / Edit / Hapus Transaksi
1. Top bar: ← + "Detail Transaksi" + ikon sampah 24 kanan.
2. Kartu nominal besar: "Keluar" 12 `text-secondary` · "Rp 25.000" 28/700.
3. Daftar properti (label kiri 14 `text-secondary`, nilai kanan 14/600):
   Kategori (`chip-category` + teks kecil "dianalisis otomatis") · Deskripsi · Tanggal · Dompet.
   Baris Kategori dan Dompet bisa ditukar (tap → sheet picker).
4. Primary penuh "Simpan Perubahan" + Text "Batalkan" di bawah.
5. Dialog hapus (5.13): "Hapus transaksi ini?" / "Tindakan tidak bisa dibatalkan." / Batal · Hapus (`danger`).
   Setelah hapus: balik ke L10 + toast "Transaksi dihapus" + aksi Undo 5 detik.

### L12 - Anggaran

Deviasi 2026-10-17 (T24, disetujui user): state kosong TIDAK mengunci user di kuis.
- Varian belum kuis: dua aksi — "Tambah Batas" (primary, buka sheet manual) + "Ikuti kuis" (secondary, L04). Sebelumnya cuma "Ikuti kuis", user marah karena terpaksa kuis dulu.
- Varian sudah kuis: "Pakai rencana kuis" (primary) + "Tambah Batas" (secondary) + pratinjau daftar saran alokasi (nama kategori + nominal, maks tinggi 180) di atas tombol.

1. Top bar: "Anggaran" 20/700 + chip periode "Oktober 2025" (tap → bulan sebelumnya/berikutnya).
2. Kartu ringkasan 3 kolom: Total · Terpakai · Sisa. Kolom "Sisa" pakai `display` kecil 20/700.
   Kalau sisa minus: nilai `danger` + teks "lewat".
3. Daftar per kategori, tiap baris (tinggi 76):
   ikon 24 kiri · nama 14/600 + "Rp 300.000 / Rp 450.000" 12 `text-secondary` · persen 12/700 kanan atas · progress bar (5.6) · link "Ubah batas" 12 `primary` kanan bawah.
   Baris yang lewat 90% dapat strip `danger` 12 "Melebihi Rp 12.000".
4. Urut: kategori lewat batas dulu, lalu persen tertinggi.
5. Bottom nav, tab Anggaran aktif.
6. "Ubah batas" → sheet: nominal + stepper cepat (+10.000/-10.000) + "Simpan".

State: loading skeleton per baris · kosong (kuis belum jalan → tombol "Ikuti kuis" → L4) · error.

### L13 - Profil
1. Header profil (kartu, tinggi 96): avatar bulat 56 (inisial, latar `primary-container`, teks `primary`) + nama 16/600 + email 12 `text-secondary`.
2. Kartu status: chip "Mahasiswa"/"Umum" + Text "Ganti status" `primary` kanan.
   Ganti status → dialog konfirmasi → kuis ulang dari Q1.
3. Grup "Pengaturan" (list 56 per baris, ikon 24 + label 14 + nilai/trailing):
   - Tema Warna → L5 (nilai: Teal)
   - Bahasa Tampilan → L6 (nilai: Santai)
   - Notifikasi → toggle (default on)
4. Grup "Lainnya":
   - Kelola Dompet → L14
   - Kelola Kategori → L18
   - Cara Kerja AI → L17
   - Ulangi Kuis → dialog konfirmasi → L4
   - Keluar (`danger`) → dialog konfirmasi → L2
5. Bottom nav, tab Profil aktif.
6. Footer 12 `text-secondary` center: "MONEVA v1.0 · Dibuat pakai Flutter".

### L14 - Kelola Dompet
1. Top bar: ← + "Kelola Dompet" + ikon + kanan.
2. Kartu ringkasan: "Total semua dompet" 12 + angka 20/700.
3. Daftar dompet (tinggi 68): ikon dompet 24 + nama 14/600 + saldo 14/700 kanan.
   Domino pertama default "Dompet Utama", badge `chip-neutral` "Aktif".
   Tap → sheet edit (ganti nama, saldo awal, jadikan aktif, Hapus `danger`).
4. Sheet tambah dompet: field "Nama dompet" (placeholder "Misal: BCA", maks 20 karakter, bebas) · field "Saldo awal" (opsional) · Primary "Tambah Dompet".
5. Hapus dompet berisi transaksi → dialog: "Dompet ini punya {n} transaksi. Transaksinya dipindah ke Dompet Utama sebelum dihapus?" / Batal · Hapus.

State: kosong ga mungkin (selalu ada Dompet Utama) - kalau cuma 1, tombol hapus di Dompet Utama nonaktif + teks "Dompet utama tidak bisa dihapus".

### L15 - Daftar Peringatan
1. Top bar: ← + "Peringatan" + Text "Tandai semua dibaca" `primary` 12 kanan.
2. Daftar item (tinggi 76), urut terbaru:
   ikon level 32 (latar `warning` 15% untuk 75-89%, `danger` 15% untuk >=90%) · judul "{Kategori} {persen}% terpakai" 14/600 · subteks "sisa Rp 36.000" 12 `text-secondary` · waktu "2 jam lalu" 12 · titik `info` 8 kalau belum dibaca.
   Tap item → L12 (map ke kategori itu).
3. Tanpa bottom nav.
4. Tombol per item opsional: "Abaikan" `text` 12.

State: kosong → ikon centang 64 `success` + "Belum ada peringatan. Kerja bagus!" 14 + subteks 12.

### L16 - Hutang Piutang
1. Top bar: ← + "Hutang Piutang" + ikon + kanan.
2. Segmented control 2: **Harus Terima** | Harus Bayar (default Harus Terima).
3. Kartu ringkasan: "Total Rp 130.000" (angka 20/700) + "{n} belum lunas" 12.
4. Daftar (tinggi 76): nama 14/600 · catatan 12 `text-secondary` · nominal 14/700 kanan atas · chip jatuh tempo kanan bawah:
   - normal: netral, cuma tanggal "3 Okt 2025" 12
   - <=3 hari: `warning` 15% "Jatuh tempo 3 hari lagi"
   - lewat: `danger` 15% "Terlambat 2 hari" → tulis "Terlambat 2 hari"
   Aksi baris: Text "Tandai lunas" 12 `success` kanan bawah → dialog konfirmasi → item hilang dari daftar + toast + chip muncul di kartu riwayat.
5. Sheet tambah: segmen Jenis (Piutang/Hutang) · Nama orang · Nominal · Tanggal · **Tanggal jatuh tempo (opsional, helper "Kosongkan kalau ga ada batas")** · Catatan (opsional) · Primary "Simpan".

State: kosong → ilustrasi + "Belum ada hutang piutang" + "Catat biar ga lupa" + tombol "Tambah".

### L17 - Cara Kerja AI
1. Top bar: ← + "Cara kerja MONEVA".
2. Intro 14 `text-secondary`: "Tiga hal ini jalan di HP kamu, bukan di server kami."
3. 3 kartu `card-tonal` (radius 16, padding 16), masing-masing ikon 32 + judul 16/600 + isi 14:
   - **Klasifikasi kategori** - "Ketik 'grabfood nasi padang', MONEVA nebak kategorinya Makanan & Minuman. Kamu tetap boleh ubah."
   - **Profiling keuangan** - "Jawaban kuis kamu dikelompokin ke profil, terus dipakai buat ngitung alokasi anggaran dan sensitivitas peringatan."
   - **Aturan kamu sendiri** - "Bikin kategori kustom plus kata kunci. MONEVA patuhi aturan kamu dulu sebelum nebak sendiri."
4. Panel privasi (`card-tonal`, ikon perisai 24): "Model jalan di HP kamu. Deskripsi transaksi ga dikirim ke server buat dianalisis." 14.
5. Keterangan teknis 12 `text-secondary`:
   "Model klasifikasi dilatih dari 1.101 contoh transaksi mahasiswa (akurasi {x}%)." - **angka akurasi diisi setelah training beneran, jangan dikarang.**
6. Text "Lihat kelola kategori" `primary` → L18.

### L18 - Kelola Kategori
1. Top bar: ← + "Kelola Kategori" + ikon + kanan.
2. Grup "Kategori bawaan" (overline):
   9 baris: chip warna + ikon 24 + nama 14/600 + trailing ikon pensil (rename) dan toggle mata (sembunyikan).
   **Tidak ada tombol hapus.** Keterangan 12 `text-secondary` di bawah grup: "Kategori bawaan tidak bisa dihapus karena dipakai label analisis otomatis."
   Toggle mata hanya menyembunyikan dari picker, bukan dari data lama (transaksi lama tetap pakai kategori itu).
3. Grup "Kategori kamu": baris + chip kata kunci kecil (maks 3 tampil, sisanya "+2") + hapus `danger`.
4. Sheet tambah kategori:
   - Field "Nama kategori" (placeholder "Misal: Kopi", maks 20)
   - "Pilih ikon" - grid 8 kolom, 64 ikon, item 36, terpilih: latar `primary-container` + border 2 `primary`
   - "Kata kunci" - input + Enter/tambah, chip `chip-dismissible`, maks 20 total kata kunci, tiap kata maks 20 karakter, case-insensitive, dibuang spasi
   - Helper 12: "MONEVA cek kata kunci ini dulu sebelum nebak sendiri."
   - Primary "Simpan Kategori" (disabled selama nama kosong atau 0 kata kunci)
5. Counter 12 `text-secondary` di bawah judul grup: "{n} dari 20 kategori kustom".
   Sampai batas: tombol + nonaktif + teks "Batas 20 kategori kustom tercapai".

---

## 7. State Lintas Layar

| State | Bentuk | Aturan |
|---|---|---|
| Loading | skeleton shimmer (5.14) | tampil per blok, bukan layar penuh; header & nav tetap terlihat |
| Offline | strip `warning` 20% di bawah header | tampil di L8/L10/L12/L13; data lokal tetap bisa dibaca/tulis |
| Error | kartu error: ikon 32 + judul + isi 12 + tombol Secondary "Coba lagi" | retry 1x per tap; jangan tampilkan stack trace |
| Kosong | ilustrasi/ikon 64 + kalimat 14 + subteks 12 + tombol aksi | selalu ada satu aksi utama yang jelas |
| Simpan sukses | toast (5.15) | 2.5 detik, undo untuk hapus |
| Konfirmasi destruktif | dialog (5.13) | hapus transaksi/dompet, ganti status, keluar |

Prioritas tampil: error > offline > loading. Ga boleh dua state aktif barengan di blok yang sama.

---

## 8. Konten & Bahasa

### 8.1 Tiga bahasa
| Kode | Nama | Tone |
|---|---|---|
| `id-santai` | Indonesia Santai | default. pakai "kamu" saja (tanpa "lu") biar aman di konteks kelas |
| `id-formal` | Indonesia Formal | "Anda", kalimat lengkap, tanpa singkatan |
| `en` | English | you/your, rupiah tetap `Rp` |

### 8.2 Key yang wajib ada (mulai dari sini, total ±120 key)
| Key | Santai | Formal | English |
|---|---|---|---|
| `app_name` | MONEVA | MONEVA | MONEVA |
| `greet_morning` | Pagi, {name} | Selamat pagi, {name} | Good morning, {name} |
| `balance_label` | Sisa saldo | Sisa saldo | Remaining |
| `add_transaction` | Tambah Transaksi | Tambah Transaksi | Add Transaction |
| `home_empty` | Belum ada transaksi. Mulai catat yang pertama. | Belum ada transaksi. Mulai catat transaksi pertama. | No transactions yet. Record your first one. |
| `alert_75` | {cat} udah {pct}% nih, sisa {amt} | {cat} telah terpakai {pct}%, tersisa {amt} | {cat} is {pct}% used, {amt} left |
| `alert_90` | {cat} mau habis, sisa {amt} | {cat} hampir habis, tersisa {amt} | {cat} almost used up, {amt} left |
| `alert_100` | {cat} udah lewat budget! | {cat} telah melewati anggaran! | {cat} is over budget! |
| `offline` | Lagi offline, data nyusul. | Sedang luring, data akan disinkronkan. | You're offline, data will sync later. |
| `delete_confirm` | Hapus transaksi ini? Tindakan tidak bisa dibatalkan. | Hapus transaksi ini? Tindakan tidak dapat dibatalkan. | Delete this transaction? This can't be undone. |
| `auto_category` | dianalisis otomatis | dianalisis otomatis | analyzed automatically |
| `save` | Simpan | Simpan | Save |
| `cancel` | Batal | Batal | Cancel |
| `retry` | Coba lagi | Coba lagi | Try again |

Aturan:
- Semua placeholder pakai `{nama}` biar bisa diformat.
- Angka selalu diformat per lokalah sebelum masuk string.
- Tiap key wajib ada di 3 bahasa; kalau belum, fallback ke `id-santai` dan log warning.

### 8.3 Nomor layar / gambar
Caption gambar di laporan pakai format: "Gambar N. Nama Layar" - italic, center, 12pt.

---

## 9. Icon Pool 64

Gaya: outline stroke 2, radius 8, satu warna.
Dibagi 3 contact sheet (22 + 22 + 20) biar resolusi tajam, lalu dipotong jadi file terpisah. Sheet dipakai juga buat grid picker di L18.

**Grid 1 (22):** piring-garpu, mobil, film, tas belanja, buku, rumah, tag, titik-tiga, pil, kopi, teh, gorengan, buah, roti, kue, mie, susu, motor, bensin, bus, kereta, pesawat

**Grid 2 (22):** taksi, baju, sepatu, HP, laptop, kosmetik, hadiah, game, musik, konser, baca, olahraga, bioskop, pensil, printer, tas sekolah, loker, sertifikat, lampu, pulsa, listrik, air

**Grid 3 (20):** WiFi, asuransi, cicilan, uang tunai, bank, e-wallet, koin, brankas, kartu, hati, terima kasih, sedih, target, peringatan, kalender, orang, keluarga, hewan, pohon, apotek

Ikon 9 kategori bawaan wajib ada di pool (piring-garpu, mobil, film, tas, buku, rumah, tag, pil, titik-tiga) dan **ga boleh dipakai ulang untuk kategori custom**.
Custom kategori baru bebas pilih dari 64 (termasuk yang dipakai kategori bawaan? **tidak** - kecuali mengganti ikon kategori bawaan lewat rename).

---

## 10. Aturan Chart & Visualisasi

| Chart | Layar | Aturan |
|---|---|---|
| Bar horizontal top-3 | L8 | skala vs nilai terbesar, warna kategori, urut menurun |
| Donut sisa | L8 | maks 4 segmen + segmen "Lainnya", sisanya `border`, legend di bawah |
| Progress per kategori | L12 | skala absolut 0-100%, warna status sesuai 5.6 |
| Baris ringkas transaksi | L8 | tanpa chart, teks aja |

Semua chart wajib punya alternatif teks (aksesibilitas): angka nominal + persen selalu tertulis, bukan cuma warna/panjang bar.

---

## 11. Aksesibilitas & Dimensi

- Kontras teks body minimal 4.5:1, teks besar 3:1. (Token `text-secondary` `#64748B` di `surface` = 4.76:1, aman.)
- Target sentuh minimal 44x44. Baris list tinggi 64, ikon header 24 tapi hit area 48.
- Jangan bedakan status cuma dengan warna - selalu ada teks atau ikon.
- Ukuran teks bisa di-scale sampai 130% tanpa elemen terpotong (pakai layout fleksibel, jangan tinggi tetap untuk kartu berisi teks).
- Arah RTL: belum didukung, cukup LTR.

---

## 12. Motion

| Kejadian | Durasi | Easing | Bentuk |
|---|---|---|---|
| Pindah halaman | 250ms | ease-out | slide dari kanan (stack), fade (tab) |
| Bottom sheet masuk | 300ms | spring | slide up + scrim fade |
| Chip prediksi muncul | 200ms | ease-out | fade + slide 8px dari atas |
| Progress bar berubah | 400ms | ease-in-out | width animasi |
| Alert strip muncul | 300ms | spring | slide down + badge lonceng pop 1.0→1.1→1.0 |
| Tombol tekan | 100ms | linear | scale 0.98 + opacity 0.8 |
| Skeleton shimmer | 1200ms | linear | loop |

Aturan: animasi maksimal 300ms untuk transisi, jangan ada animasi yang menahan input user.
Penghemat data / reduce motion: matikan shimmer dan spring, pakai fade 150ms.

---

## 13. Pembagian Kerja & Deliverable Tahap 2

| Item | Penanggung jawab | Status |
|---|---|---|
| Dokumen desain (ini) | Rasya + Hermes | v1.0 selesai |
| Wireframe lo-fi (PNG, frame + anotasi) | Hermes | **FINAL 3 layar: L4, L8, L9.** 15 sisanya dibatalkan, laporan pakai placeholder desain hi-fi |
| Master prompt / input Stitch | Hermes | dari dokumen ini, sudah dijalankan ke Stitch |
| Contact sheet 64 ikon (3 grid, prompt Flow) | Hermes | `icon-sheets.md` selesai |
| Model klasifikasi TFLite | Hermes | **selesai** - `model/` (lihat 15.1) |
| Purwarupa hi-fi | Ghazy (Stitch → Figma) | menunggu |
| Diagram alur + use case | menyusul | - |
| Struktur data / ERD | menyusul | - |

Ketentuan Figma (Ghazy):
- Satu file, nama frame `L01_Splash` ... `L18_KelolaKategori`.
- 3 variant khusus buat L8, L12, L13 (Teal / Navy / Soft Pink).
- Komponen dipisah: Button, Chip, Card, Input, BottomNav, AlertStrip, TransactionRow, CategoryIcon, ListItem, Sheet.
- Warna pakai color style, teks pakai text style - jangan hardcode di layer.
- Grid 8pt, auto-layout di semua list dan kartu.
- Ekspor PNG @2x buat lampiran laporan.

---

## 14. Keputusan Desain yang Sudah Dikunci

Catatan biar ga dibuka lagi tanpa alasan kuat:

1. **Label cluster K-Means tidak ditampilkan ke pengguna.** Fungsi cluster cuma: atur sensitivitas alert + nada rekomendasi. Yang pengguna lihat cuma alokasi anggaran.
2. **Custom kategori pakai keyword rule di atas TFLite** (Opsi 2), bukan melatih ulang model.
3. **Kategori bawaan: rename boleh, hapus tidak.** Sembunyi-sembunyi hanya dari picker.
4. **Batas 20 kategori custom.**
5. **Hutang piutang Level 2**: masuk analisis ringkas di L8/L16, bukan dihitung sebagai pengeluaran di grafik.
6. **Dompet**: default 1 "Dompet Utama", user boleh nambah sendiri (BCA, GoPay, dst), nama bebas.
7. **Alert**: notif (kalau diizinkan) + badge merah + strip di dashboard. Pop-up hanya saat >100%, sekali per kategori per bulan.
8. **Alur onboarding** urutannya tetap: status → kuis → tema → bahasa → hasil.
9. **Kuis 1 pertanyaan per layar** (bukan satu layar semua).
10. **Kategori warna fixed antar tema.**
11. **3 tema** Teal / Navy / Soft Pink.
12. **Output paper/jurnal dibatalkan.** Keluaran proyek: aplikasi + dokumen per tahap.

---

## 15. Status & Rencana Berikutnya

### 15.1 Model klasifikasi (SELESAI)

Artefak di folder `model/`:

| File | Isi |
|---|---|
| `moneva_classifier.tflite` | 5.256 byte. Input float32 (1,414), output (1,9) softmax |
| `moneva_tokenizer.json` | 414 token + idf + urutan label (11.960 byte) |
| `moneva_classifier.dart` | tokenizer + vectorize + inferensi, siap copas |
| `model_meta.json` | angka metrik buat laporan |

Pipeline: TF-IDF unigram (414 fitur, sublinear tf, normalisasi L2) + Logistic Regression lbfgs, 9 kelas,
1.360 baris data, split seed 7.

**Angka buat laporan (pakai ini, bukan test split):**

| Metrik | Nilai | Keterangan |
|---|---|---|
| Akurasi test split 20% | 100% | 272 baris. **Jangan dipakai** sebagai klaim utama, data dari template |
| **Akurasi held-out manual** | **95,2%** (40/42) | 42 kalimat buatan manusia, tidak ada di dataset. **Ini angka utama L17** |
| Paritas TFLite vs sklearn | 306/306 | Inferensi di model TFLite identik dengan latih di Python |

2 kesalahan held-out (wajar, dicatat apa adanya):
- `ngopi dulu sama temen sekelas` prediksi Hiburan, seharusnya Makanan & Minuman.
- `kado ulang tahun dari tokopedia` prediksi Lainnya, seharusnya Belanja Online.

Catatan penting buat pembelaan di depan dosen:
- Akurasi 100% di test split itu **bukan angka yang dipakai**. Data dibuat dari template,
  jadi pola antar baris kemiripannya tinggi. Yang dipertanggungjawabkan adalah held-out 95,2%.
- Preprocessing teks (lowercase, regex `\b\w\w+\b`, `1 + ln(count)`, idf, L2) dilakukan di Dart,
  karena graph TFLite cuma berisi lapisan linear. Persamaan di 406/414 token deterministik.
- Dataset dan model bisa dilatih ulang kalau ada waktu. Data real transaksi pengguna
  akan masuk lewat fitur tracking, dan model tidak dilatih ulang di perangkat (opsi 2: keyword rule).

### 15.2 Checklist

- [x] Wireframe 3 layar inti (L4, L8, L9) - final, 15 sisanya dibatalkan, laporan pakai placeholder
- [x] Contact sheet 64 ikon, 3 grid, prompt Flow siap di `icon-sheets.md`
- [x] Master prompt Stitch, sudah dijalankan
- [x] Dataset + Kesehatan, 1.360 baris 9 kategori
- [x] Training + ekspor TFLite + angka akurasi buat L17
- [ ] Diagram alur + use case + ERD
- [ ] Purwarupa hi-fi dari Ghazy (Stitch → Figma), nanti disisipkan ke DOCX
- [ ] DOCX Tahap 2 (7 luaran jadi 1 file)
