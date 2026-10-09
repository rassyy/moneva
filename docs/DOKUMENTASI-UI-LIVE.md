# Dokumentasi Audit UI Live MONEVA (L01 - L18)

> **Tujuan Dokumen:**
> Dokumen ini memuat perbandingan visual komprehensif antara **Tampilan Live Aplikasi Terkini** (hasil render aplikasi/emulator) dengan **Rancangan Mockup Purwarupa (Stitch / DESIGN.md)** untuk seluruh 18 layar (L01 sd L18).
> Dokumen ini disusun sebagai basis acuan bagi agent pemeriksa untuk mengkritisi, mengevaluasi kesenjangan visual (*design gaps*), dan menyusun instruksi detail perbaikan **UI Polish Tahap 2**.

---

## Ringkasan Token & Sumber Kebenaran
- **Design System Master:** `DESIGN.md` (bagian 3: Token, 5: Komponen, 6: Spesifikasi Layar).
- **Purwarupa Referensi:** Folder `purwarupa/` (`L01.png` sd `L18.png`).
- **Tangkapan Layar Live:** Folder `tangkapan-layar-live/` (`L01-splash.png`, `L08-beranda.png`, dst).
- **Aturan UI Polish:**
  1. Dilarang merubah logika bisnis, database contracts, controller, atau alur navigasi.
  2. Dilarang menggunakan emoji/emoticon (wajib Material Icons & pastel containers).
  3. UI wajib terasa lega, modern, bernuansa pastel, berlapisan (*layered*), dan memiliki *ambient shadows* halus.

---

## Temuan Global (Berlaku untuk Semua Layar)

Status audit: **LIVE sesuai mockup Stitch sekitar 50-60%**. Struktur layar, urutan konten, fitur, dan navigasi sudah benar. Seluruh **eksekusi visual** masih meleset: datar, rapat, tanpa kedalaman.

Bukti dari kode (commit `17d5198`):
- `grep -rn "BoxShadow" lib/` menghasilkan **1 baris saja** (`tambah_transaksi_view.dart:330`). Artinya hampir semua layar tidak punya shadow sama sekali.
- `lib/core/widgets/app_card.dart`: radius 16, border 1 `#E2E8F0`, **tidak ada `BoxShadow`**. Widget ini dipakai hampir semua kartu, jadi efeknya merata ke seluruh aplikasi.
- Gutter kiri-kanan seragam 16px (`EdgeInsets.fromLTRB(16, 16, 16, 0)` di `home_view.dart:50`). Mockup Stitch memakai 16-21px dan lebih lega di area header.
- Jarak antar kartu LIVE terukur 13px, mockup memberi jeda 24-38px antar blok besar.
- Badge status masih teks polos abu-abu, belum berbentuk pill berwarna.
- Baris menu tidak punya chevron, jadi tidak terasa bisa ditap.

**Checklist perbaikan global (kerjakan sekali, berlaku semua layar):**

- [ ] File target: `lib/core/widgets/app_card.dart`
- [ ] Tambahkan ambient shadow pada `BoxDecoration`: `BoxShadow(color: const Color(0x14000000), blurRadius: 16, offset: const Offset(0, 4), spreadRadius: 0)`. Warna dan blur ini titik awal, **wajib disamakan dengan nilai persis dari layar MCP Stitch** (caranya: klik kartu di Stitch, baca nilai Effects/Shadow).
- [ ] Pertahankan radius 16 dan border 1 `AppColors.border`.
- [ ] File target: `lib/features/home/home_view.dart:50` dan seluruh `EdgeInsets` horizontal 16 di tiap view.
- [ ] Ubah gutter horizontal dari 16 menjadi **20** (atau nilai persis yang terbaca di MCP Stitch). Bila ingin satu sumber, buat konstanta `AppDimens.gutter` lalu pakai di semua view.
- [ ] Ubah jarak antar blok besar dari 12 menjadi **24**, sementara jarak antar baris dalam satu blok tetap 8-12.
- [ ] File target: `lib/core/widgets/main_bottom_nav.dart:40`
- [ ] Tambahkan shadow ke atas: `BoxShadow(color: const Color(0x0A000000), blurRadius: 12, offset: const Offset(0, -2))` agar bottom nav terpisah dari konten.
- [ ] File target: `lib/core/theme/app_colors.dart` (atau token baru di file yang sama)
- [ ] Tambahkan konstanta token shadow `ambientSm`, `ambientMd`, `navShadow` sesuai nilai MCP Stitch, supaya warna shadow tidak berubah-ubah antar layar.
- [ ] Standar badge status pill: tinggi 24, padding-x 10, radius 999, teks 12/600, latar warna token dengan opacity 15%, teks warna token penuh. Ganti semua teks status polos (`Aktif`, `Mahasiswa`, `Warning`, dan lainnya).
- [ ] Standar ikon container pastel: ukuran 40x40, radius 12, latar warna kategori 15%, ikon 20 `Icons.*`. Wajib untuk semua baris berikon. Dilarang emoji.
- [ ] Standar hierarki nominal: angka utama 28/700 (token `angka`), nominal sekunder 16/600. Saat ini nominal kartu saldo terukur sekitar 22px, terlalu kecil dibanding mockup.
- [ ] Standar divider: inset kiri 56 (mulai setelah ikon), tebal 1, warna `border`. Bukan full-bleed.
- [ ] Semua daftar baris yang menavigasi wajib punya chevron `Icons.chevron_right` ukuran 20 warna `text-secondary` di ujung kanan.
- [ ] Verifikasi: `flutter analyze` 0 issue, `flutter test` 420 hijau, golden test di-refresh hanya jika perubahan visual memang diharapkan.
- [ ] Verifikasi visual: capture ulang layar yang disentuh, bandingkan lagi dengan `purwarupa/`.

---

## Daftar Evaluasi Layar (L01 - L18)

### L01 - Splash Screen

| Tampilan Live Terkini | Mockup Purwarupa (Stitch / DESIGN.md) |
| :---: | :---: |
| ![[tangkapan-layar-live/L01-splash.png]] | ![[purwarupa/L01.png]] |

**Spesifikasi Desain:**
Latar `primary` penuh, logo MONEVA putih di tengah, tagline 'Catat. Analisis. Saran.' 14 on-primary 70%. Durasi 1.5 detik.

**Catatan Evaluasi Awal:**
- Logo, tagline, dan warna background primary sudah tampil. Cek proporsi ukuran logo dan spacing tagline.

**Instruksi Perbaikan Agent (Silakan isi arahan di bawah):**
- [ ] *(Menunggu arahan spesifik agent pemeriksa)*

---

### L02 - Login / Registrasi Lokal

| Tampilan Live Terkini | Mockup Purwarupa (Stitch / DESIGN.md) |
| :---: | :---: |
| ![[tangkapan-layar-live/L02-login.png]] | ![[purwarupa/L02.png]] |

**Spesifikasi Desain:**
Logo + 'Masuk ke MONEVA' 20/700, tombol Google, divider 'atau', field email & kata sandi dengan toggle visibility, tombol Masuk, link daftar & masuk sebagai tamu.

**Catatan Evaluasi Awal:**
- Form login dan aksi tamu berfungsi. Perlu dievaluasi: styling textfield (border radius, padding dalam), kontras tombol Google, dan hierarki visual tombol utama vs sekunder.

**Instruksi Perbaikan Agent (Silakan isi arahan di bawah):**
- [ ] *(Menunggu arahan spesifik agent pemeriksa)*

---

### L03 - Pilih Status (Mahasiswa / Umum)

| Tampilan Live Terkini | Mockup Purwarupa (Stitch / DESIGN.md) |
| :---: | :---: |
| ![[tangkapan-layar-live/L03-pilih-status.png]] | ![[purwarupa/L03.png]] |

**Spesifikasi Desain:**
Judul 'Kamu sekarang?', 2 kartu vertikal (Mahasiswa & Umum) tinggi 160, border primary dan warna container saat terpilih, tombol 'Lanjut' menempel di bawah.

**Catatan Evaluasi Awal:**
- Seleksi radio-card berjalan. Perlu dicek: ketinggian kartu, styling ilustrasi/ikon status, dan elevasi saat kartu aktif.

**Instruksi Perbaikan Agent (Silakan isi arahan di bawah):**
- [ ] *(Menunggu arahan spesifik agent pemeriksa)*

---

### L04 - Kuis Onboarding Keuangan (12 Soal)

| Tampilan Live Terkini | Mockup Purwarupa (Stitch / DESIGN.md) |
| :---: | :---: |
| ![[tangkapan-layar-live/L04-kuis.png]] | ![[purwarupa/L04.png]] |

**Spesifikasi Desain:**
Top bar dengan back arrow, progress bar 8px + label 'x dari 12', pertanyaan 20/700, helper text, area pilihan kartu jawaban bersusun vertikal.

**Catatan Evaluasi Awal:**
- Template 12 soal interaktif. Perlu dicek: kerapatan opsi jawaban, styling kartu jawaban terpilih vs tidak terpilih, padding progress indicator.

**Instruksi Perbaikan Agent (Silakan isi arahan di bawah):**
- [ ] *(Menunggu arahan spesifik agent pemeriksa)*

---

### L05 - Pilih Tema Warna

| Tampilan Live Terkini | Mockup Purwarupa (Stitch / DESIGN.md) |
| :---: | :---: |
| ![[tangkapan-layar-live/L05-tema-warna.png]] | ![[purwarupa/L05.png]] |

**Spesifikasi Desain:**
Judul 'Pilih tampilan favoritmu', 3 kartu preview (Teal, Navy, Soft Pink) tinggi 132 dengan mini-mock saldo, badge centang pada tema aktif, tombol Lanjut.

**Catatan Evaluasi Awal:**
- Palet tema dinamis GetX berfungsi seketika. Perlu dievaluasi: proporsi mini-mock kartu di dalam preview card, ketebalan border aktif, dan layout tombol Lanjut.

**Instruksi Perbaikan Agent (Silakan isi arahan di bawah):**
- [ ] *(Menunggu arahan spesifik agent pemeriksa)*

---

### L06 - Pilih Bahasa Tampilan

| Tampilan Live Terkini | Mockup Purwarupa (Stitch / DESIGN.md) |
| :---: | :---: |
| ![[tangkapan-layar-live/L06-bahasa-tampilan.png]] | ![[purwarupa/L06.png]] |

**Spesifikasi Desain:**
3 kartu opsi bahasa (Indonesia Formal, Indonesia Santai, English) tinggi 76 dengan nama bahasa + contoh teks, radio/centang aktif.

**Catatan Evaluasi Awal:**
- Perlu dicek: spacing vertikal antar kartu opsi, tipografi subteks contoh kalimat, dan radius sudut container.

**Instruksi Perbaikan Agent (Silakan isi arahan di bawah):**
- [ ] *(Menunggu arahan spesifik agent pemeriksa)*

---

### L07 - Hasil Rencana Keuangan

| Tampilan Live Terkini | Mockup Purwarupa (Stitch / DESIGN.md) |
| :---: | :---: |
| ![[tangkapan-layar-live/L07-hasil-rencana.png]] | ![[purwarupa/L07.png]] |

**Spesifikasi Desain:**
Overline RENCANA KEUANGAN KAMU, card-tonal ringkasan 3 baris (Pemasukan, Pengeluaran tetap, Sisa dialokasikan), kartu alokasi kategori, tombol Masuk ke Beranda.

**Catatan Evaluasi Awal:**
- Perlu dicek: layout hierarki kartu ringkasan vs kartu alokasi detail, visual divider, serta styling tombol CTA bawah.

**Instruksi Perbaikan Agent (Silakan isi arahan di bawah):**
- [ ] *(Menunggu arahan spesifik agent pemeriksa)*

---

### L08 - Beranda (Dashboard Utama)

| Tampilan Live Terkini | Mockup Purwarupa (Stitch / DESIGN.md) |
| :---: | :---: |
| ![[tangkapan-layar-live/L08-beranda.png]] | ![[purwarupa/L08.png]] |

**Spesifikasi Desain:**
Header sapaan dinamis waktu + bell badge, kartu saldo tonal (nominal besar, chip status profil), kartu pengeluaran terbesar, kartu hutang/piutang ringkas, kartu donut chart sisa anggaran + transaksi terakhir, FAB tambah, Bottom Nav 4 tab.

**Kesenjangan Visual (LIVE vs Stitch):**
- Kartu terasa datar dan padat: `AppCard` tanpa shadow, jarak antar kartu terukur 13px, mockup memberi jeda 24-38px antar blok.
- Gutter 16px, mockup lebih lega (16-21px) terutama di bawah header sapaan.
- Nominal kartu saldo terlalu kecil (sekitar 22px), mockup menampilkan angka besar 28/700 yang langsung jadi fokus mata.
- Chip status profil masih teks polos, mockup pakai pill berwarna.
- Donut chart dan kartu transaksi terakhir terasa menyatu dengan kartu lain karena tidak ada pemisah hierarki (section header) dan tidak ada elevasi.
- Kartu pengeluaran terbesar serta kartu hutang ringkas tidak punya bobot visual berbeda, semua terbaca sama.

**Instruksi Perbaikan Detail (Checklist untuk Developer):**
- [ ] File target: `lib/features/home/home_view.dart`
- [ ] Ubah `EdgeInsets.fromLTRB(16, 16, 16, 0)` (baris 50) menjadi gutter 20 di kiri-kanan.
- [ ] Ubah jarak antar blok besar dari 12/13 menjadi 24. Jarak antar baris dalam satu blok tetap 8-12.
- [ ] Tambahkan section header kecil (overline 12/600 `text-secondary`, huruf besar) di atas blok "Transaksi Terakhir" dan "Ringkasan Anggaran" agar ada jeda hierarki.
- [ ] Naikkan fontSize nominal kartu saldo dari sekitar 22 menjadi 28 dengan `fontWeight: FontWeight.w700`.
- [ ] File target: `lib/core/widgets/app_card.dart`
- [ ] Terapkan ambient shadow global (lihat bagian Temuan Global) supaya semua kartu beranda punya kedalaman.
- [ ] File target: `lib/features/home/home_view.dart` (bagian donut chart)
- [ ] Samakan gaya donut dengan mockup: ketebalan ring, warna track `border`, warna isi token, dan label persis di tengah. Baca nilai persis di layar MCP Stitch L08.
- [ ] File target: `lib/features/home/home_view.dart` (kartu saldo)
- [ ] Ubah chip status profil menjadi pill: tinggi 24, padding-x 10, radius 999, latar warna tema 15%, teks 12/600 warna tema penuh.
- [ ] File target: `lib/features/shell/shell_view.dart` atau `lib/features/home/home_view.dart` (area FAB)
- [ ] Samakan posisi dan gaya FAB dengan mockup (shadow elevasi, jarak dari bottom nav).
- [ ] Verifikasi: `flutter analyze` 0 issue, `flutter test` 420 hijau, capture ulang L08 lalu bandingkan dengan `purwarupa/L08.png`.

---

### L09 - Tambah Transaksi (Modal)

| Tampilan Live Terkini | Mockup Purwarupa (Stitch / DESIGN.md) |
| :---: | :---: |
| ![[tangkapan-layar-live/L09-tambah-transaksi.png]] | ![[purwarupa/L09.png]] |

**Spesifikasi Desain:**
Halaman modal dari FAB: segmented control Keluar/Masuk, input nominal besar format live Rupiah, field deskripsi + prediksi kategori AI real-time, wrap chip kategori, picker dompet & tanggal.

**Kesenjangan Visual (LIVE vs Stitch):**
- Segmented control Keluar/Masuk belum punya track dan sliding pill. Di mockup ada latar `border` radius 12 tinggi 44 dengan pill putih ber-`elevasi` yang bergeser; di LIVE terasa dua label datar.
- Input nominal besar tidak cukup menonjol sebagai elemen utama layar.
- Field dan chip terasa kaku: radius dan padding dalam belum sesuai mockup, wrap chip kategori terlalu rapat jadi pilihan susah ditap.
- Tidak ada pemisah antar kelompok field, sehingga seluruh form terbaca sebagai satu blok padat.

**Instruksi Perbaikan Detail (Checklist untuk Developer):**
- [ ] File target: `lib/features/transaksi/tambah_transaksi_view.dart`
- [ ] Bangun segmented control sesuai spesifikasi: tinggi 44, latar `border`, radius 12; segmen aktif memakai latar `surface`, teks `primary`, dan shadow elevasi ringan; geser dengan animasi `AnimatedContainer` atau `Stack` (perubahan tampilan saja, alur state tidak diubah).
- [ ] Naikkan fontSize input nominal menjadi skala display (28-32/700) dan beri `letterSpacing` tipis, samakan posisi label "Pengeluaran/Pemasukan" dengan mockup.
- [ ] Samakan radius field dan tombol ke 12, padding dalam field 16 horizontal, tinggi field 56 sesuai DESIGN.md bagian 3.6.
- [ ] Beri jarak 24 antar kelompok field (nominal, deskripsi, kategori, dompet/tanggal) dan sisipkan label kelompok bila mockup menampilkannya.
- [ ] Samakan tinggi chip kategori ke 28 (chip kecil 24), padding-x 12, radius 999, teks 12; pastikan area tap chip minimal 44 tinggi lewat `InkWell` padding.
- [ ] File target: `lib/core/widgets/app_text_field.dart`
- [ ] Terapkan border radius 12, border 1 `border`, dan shadow halus saat field difokuskan sesuai nilai MCP Stitch L09.
- [ ] File target: `lib/core/widgets/app_card.dart`
- [ ] Pastikan kartu container form memakai ambient shadow global.
- [ ] Verifikasi: `flutter analyze` 0 issue, `flutter test` 420 hijau, capture ulang L09 lalu bandingkan dengan `purwarupa/L09.png`.

---

### L10 - Riwayat Transaksi

| Tampilan Live Terkini | Mockup Purwarupa (Stitch / DESIGN.md) |
| :---: | :---: |
| ![[tangkapan-layar-live/L10-riwayat.png]] | ![[purwarupa/L10.png]] |

**Spesifikasi Desain:**
Search bar kapsul 48px, filter chip (Semua/Masuk/Keluar/Kategori), daftar dikelompokkan sticky header tanggal ('Hari Ini', 'Kemarin', 'Tanggal'), baris transaksi dengan box ikon pastel, nama, subteks, nominal, badge dompet.

**Kesenjangan Visual (LIVE vs Stitch):**
- Search bar belum terasa kapsul: tidak ada elevasi, tinggi dan radius baca kurang dari mockup (48px, radius 12 menurut spesifikasi).
- Filter chip belum punya state aktif yang jelas, sehingga filter tidak terasa interaktif.
- Group header tanggal kurang menonjol dan tidak terasa sticky, padahal itu pembeda utama mockup.
- Baris transaksi terlalu rapat dan dipisah divider hairline full-bleed, bukan whitespace + inset divider. Akibatnya daftar terasa padat dan kaku.
- Ikon kategori belum konsisten memakai container pastel 40x40 radius 12, jadi baris terasa datar.
- Nominal dan subteks nyaris setara bobotnya, hierarki baca lemah.

**Instruksi Perbaikan Detail (Checklist untuk Developer):**
- [ ] File target: `lib/features/riwayat/riwayat_view.dart`
- [ ] Search bar: tinggi 48, radius 12, latar `surface`, border 1 `border`, shadow `0 2 6 8%`; padding-x 16; ikon pencarian 20 `text-secondary`.
- [ ] Filter chip: tinggi 28 (area tap 44), radius 999, padding-x 12, teks 12/500. Chip aktif memakai latar tema 15% + teks warna tema penuh; non-aktif latar `border` 50% + teks `text-secondary`.
- [ ] Group header tanggal: teks 12/700 uppercase `text-secondary`, beri `Container` dengan latar `background` bila mockup memakai sticky, padding-y 8, jarak 24 ke blok berikutnya.
- [ ] Baris transaksi: tinggi 64, hapus divider full-bleed, ganti dengan jarak antar baris 8 dan inset divider kiri 56 warna `border`.
- [ ] Ikon kategori: container 40x40 radius 12, latar warna kategori 15%, ikon 20 warna kategori penuh.
- [ ] Hierarki baris: nama 14/600 `text-primary`, subteks 12 `text-secondary`, nominal 16/700 (hijau untuk masuk, `danger` untuk keluar), badge dompet memakai pill kecil radius 999 teks 11.
- [ ] Gutter horizontal 16 menjadi 20, jarak antar blok 24.
- [ ] File target: `lib/core/widgets/app_card.dart`
- [ ] Pastikan kartu daftar memakai ambient shadow global.
- [ ] Verifikasi: `flutter analyze` 0 issue, `flutter test` 420 hijau, capture ulang L10 lalu bandingkan dengan `purwarupa/L10.png`.

---

### L11 - Detail & Edit Transaksi

| Tampilan Live Terkini | Mockup Purwarupa (Stitch / DESIGN.md) |
| :---: | :---: |
| ![[tangkapan-layar-live/L11-detail-transaksi.png]] | ![[purwarupa/L11.png]] |

**Spesifikasi Desain:**
Top bar back + ikon hapus sampah, hero card nominal besar (jenis pengeluaran + nominal), properti transaksi (kategori, deskripsi, tanggal, dompet) dengan tap-to-edit, tombol Simpan / Hapus.

**Kesenjangan Visual (LIVE vs Stitch):**
- **Capture tidak valid.** `tangkapan-layar-live/L11-detail-transaksi.png` berukuran 500x900, bukan 720x1280 seperti screenshot perangkat lain. Isinya render golden test, bukan layar asli. Audit visual L11 belum bisa disimpulkan.
- Spesifikasi dari mockup yang perlu dicek ulang setelah capture benar: hero card nominal besar, properti transaksi dengan tap-to-edit, tombol Simpan/Hapus.

**Instruksi Perbaikan Detail (Checklist untuk Developer):**
- [ ] **Tahap 0, wajib:** capture ulang layar L11 dari perangkat/emulator dengan ukuran 720x1280, ganti `tangkapan-layar-live/L11-detail-transaksi.png`. Tanpa ini perbandingan L11 tidak punya dasar.
- [ ] File target: `lib/features/transaksi/detail_transaksi_view.dart`
- [ ] Setelah capture benar, bandingkan hero card: nominal 28/700, latar `card-tonal`, radius 16, padding 16, ambient shadow global.
- [ ] Baris properti: tinggi 48-56, ikon container pastel 40x40 radius 12, label 14/600, nilai 14 `text-secondary`, chevron `Icons.chevron_right` 20 warna `text-secondary` untuk menandai tap-to-edit.
- [ ] Divider inset kiri 56, tebal 1, warna `border`. Bukan full-bleed.
- [ ] Tombol Simpan: tinggi 52, radius 12, latar `primary`, teks `on-primary` 14/600. Tombol Hapus: teks `danger`, latar transparan, ikon `Icons.delete_outline`.
- [ ] Alignment ikon sampah di top bar: 44x44 area tap, warna `danger`, jarak kanan 16.
- [ ] Verifikasi: `flutter analyze` 0 issue, `flutter test` 420 hijau, capture ulang L11 lalu bandingkan dengan `purwarupa/L11.png`.

---

### L12 - Anggaran & Evaluasi Budget

| Tampilan Live Terkini | Mockup Purwarupa (Stitch / DESIGN.md) |
| :---: | :---: |
| ![[tangkapan-layar-live/L12-anggaran.png]] | ![[purwarupa/L12.png]] |

**Spesifikasi Desain:**
Top bar judul + selector periode bulan, hero summary 3 kolom / tonal card (Total, Terpakai, Sisa Saldo hijau), strip ambang batas, daftar kategori anggaran per baris (ikon pastel, nama, nominal terpakai/batas, pill persen, progress bar, aksi Ubah batas).

**Kesenjangan Visual (LIVE vs Stitch):**
- Hero summary 3 metrik kurang punya bobot: angka terlalu kecil dan tidak ada pemisah kolom, jadi tiga nilai terbaca seperti satu baris teks.
- Strip ambang batas tidak menonjol, padahal di mockup ini elemen peringatan yang harus terlihat seketika.
- Progress bar kurang terasa: track tipis, radius kecil, persentase tidak dibedakan dengan pill berwarna.
- Baris kategori anggaran rapat, ikon belum memakai container pastel 40x40, teks "Ubah batas" kurang punya affordance sebagai aksi.
- Spasi antar blok masih 13px, mockup memberi 24-38px. Inilah penyebab utama layar terasa penuh.

**Instruksi Perbaikan Detail (Checklist untuk Developer):**
- [ ] File target: `lib/features/anggaran/anggaran_view.dart`
- [ ] Hero summary: 3 kolom dengan `Expanded` + `Column`, angka 20/700 (kolom "Sisa Saldo" memakai warna hijau token), label 11 `text-secondary`, pemisah vertikal 1 warna `border` tinggi 32.
- [ ] Naikkan padding hero card ke 16 dan beri ambient shadow global.
- [ ] Strip ambang batas: radius 12, padding 12, latar warna `warning` 15%, ikon `Icons.warning_amber_rounded` 20, judul 14/600, isi 12. Samakan persis dengan spesifikasi DESIGN.md bagian L08 poin 4 dan mockup MCP L12.
- [ ] Progress bar: tinggi 8, radius 4, latar `border`; isi memakai warna kategori; pill persen tinggi 24 radius 999 padding-x 10 teks 12/700 latar warna kategori 15% teks warna kategori penuh.
- [ ] Baris kategori: tinggi 64-72, ikon container 40x40 radius 12 latar warna kategori 15%, nama 14/600, nominal 12 `text-secondary`, aksi "Ubah batas" sebagai teks `primary` 12/600 dengan area tap 44.
- [ ] Jarak antar blok 24, gutter 20, jarak antar baris kategori 12.
- [ ] File target: `lib/core/widgets/app_card.dart`
- [ ] Pastikan kartu summary dan kartu per baris memakai ambient shadow global.
- [ ] Verifikasi: `flutter analyze` 0 issue, `flutter test` 420 hijau, capture ulang L12 lalu bandingkan dengan `purwarupa/L12.png`.

---

### L13 - Profil Pengguna

| Tampilan Live Terkini | Mockup Purwarupa (Stitch / DESIGN.md) |
| :---: | :---: |
| ![[tangkapan-layar-live/L13-profil.png]] | ![[purwarupa/L13.png]] |

**Spesifikasi Desain:**
Card avatar bulat + inisial nama, kartu status pengguna + aksi Ganti status, ringkasan saldo awal dompet, grup menu pengaturan (Tema, Bahasa, Notifikasi switch), grup menu lanjutan (Dompet, Kategori, AI, Cadangan, Kuis, Keluar).

**Kesenjangan Visual (LIVE vs Stitch):**
- Tidak ada section header kelompok pengaturan. Mockup mengelompokkan baris ke dalam `TAMPILAN`, `KEUANGAN`, `AKUN`; LIVE menampilkan semua baris sebagai satu daftar rata tanpa struktur. Ini membuat layar terasa padat dan sulit dipindai.
- Divider full-bleed, mockup memakai divider inset yang dimulai setelah ikon sehingga lebih halus.
- Baris pengaturan hanya menampilkan nilai kanan (`Soft Pink`, `Santai`) tanpa baris deskripsi kedua, hierarki informasi kurang.
- Kartu profil dan kartu status terpisah dengan jarak terlalu besar, sementara di mockup menyatu dalam satu kartu.
- Toggle notifikasi berukuran lebih besar dari chevron baris lain sehingga tidak sejajar.
- Tombol Keluar pada LIVE tidak tampil merah dengan konteks konfirmasi seperti mockup.
- Ikon container pastel berbeda ukuran antar baris.

**Instruksi Perbaikan Detail (Checklist untuk Developer):**
- [ ] File target: `lib/features/profil/profil_view.dart`
- [ ] Tambahkan section header per kelompok: teks 11/700 uppercase, huruf lebar (`letterSpacing: 0.8`), warna `text-secondary`, margin-top 24, margin-bottom 8. Kelompok sesuai mockup: `TAMPILAN`, `KEUANGAN`, `AKUN`, `LAINNYA`.
- [ ] Gabungkan kartu profil dan kartu status ke dalam satu `Container` radius 16, padding 16, ambient shadow global, pisahkan dengan divider inset.
- [ ] Setiap baris pengaturan: tinggi 56, ikon container 36x36 radius 12 latar pastel, judul 14/600, deskripsi kedua 12 `text-secondary` di bawah judul, nilai kanan 13 `text-secondary`, chevron `Icons.chevron_right` 20.
- [ ] Divider inset kiri 56 (setelah ikon), tebal 1, warna `border`. Hapus divider full-bleed.
- [ ] Samakan ukuran toggle ke 40x24 dengan thumb 20, sejajar dengan kolom chevron baris lain.
- [ ] Tombol Keluar: baris tersendiri dengan ikon `Icons.logout` berwarna `danger` dalam container `danger` 15%, teks `danger` 14/600, subteks 11 `text-secondary` "Memerlukan konfirmasi", radius 12, latar `danger` 6%.
- [ ] Jaga agar penambahan section header tidak mengubah urutan aksi navigasi (tetap mengarah ke L14, L18, L17, L13b, ulang kuis, keluar). Perubahan murni visual.
- [ ] Verifikasi: `flutter analyze` 0 issue, `flutter test` 420 hijau, capture ulang L13 lalu bandingkan dengan `purwarupa/L13.png`.

---

### L14 - Kelola Dompet

| Tampilan Live Terkini | Mockup Purwarupa (Stitch / DESIGN.md) |
| :---: | :---: |
| ![[tangkapan-layar-live/L14-kelola-dompet.png]] | ![[purwarupa/L14.png]] |

**Spesifikasi Desain:**
Top bar back + tombol tambah, kartu ringkasan total saldo semua dompet, daftar dompet aktif & non-aktif dengan saldo masing-masing, modal bottom sheet tambah/edit dompet.

**Kesenjangan Visual (LIVE vs Stitch):**
- **Capture file ketukar.** `tangkapan-layar-live/L14-kelola-dompet.png` isinya layar **Profil** (bagian menu Lainnya), bukan layar Dompet. Pasangan audit yang benar: isi `L18-kelola-kategori.png` (layar Dompet) dibandingkan dengan `purwarupa/L14.png`.
- Kartu ringkasan total: nominal terlalu kecil (sekitar 22px vs mockup 28px), tidak ada badge jumlah dompet di pojok, tidak ada baris meta hijau.
- Tile dompet satu baris tanpa chevron, tanpa baris meta kedua, tanpa shadow. Baris tidak terasa bisa ditap.
- Badge `Aktif` berupa teks abu-abu polos, mockup memakai pill hijau. Label `Sumber dana utama` oranye belum ada.
- Tidak ada header seksi `Daftar Dompet & Rekening` maupun counter `n dari m dompet`.
- Tidak ada tombol tambah berbentuk dashed full-width di dalam daftar (mockup punya `Tambah Sumber Dana Baru`), tombol `+` hanya di top bar sehingga kurang ketemu.
- Ikon dompet memakai glyph yang sama untuk semua baris, mockup membedakan per jenis sumber dana.

**Instruksi Perbaikan Detail (Checklist untuk Developer):**
- [ ] **Tahap 0, wajib:** rename/pindahkan capture agar benar. `L14-kelola-dompet.png` saat ini = layar Profil, `L18-kelola-kategori.png` = layar Dompet, `L17-cara-kerja-ai.png` = layar Kategori. Capture ulang L14, L17, L18 masing-masing dari layarnya (720x1280) sebelum verifikasi akhir.
- [ ] File target: `lib/features/dompet/dompet_view.dart`
- [ ] Kartu ringkasan: padding 16, radius 16, ambient shadow global; label 12 `text-secondary`, nominal 28/700, badge jumlah dompet pill radius 999 tinggi 20 padding-x 8 teks 11 di pojok kanan atas, baris meta 11/500 hijau (`n sumber dana aktif`).
- [ ] Header seksi: teks 11/700 uppercase `text-secondary`, margin-top 24, margin-bottom 8; counter kanan `n dari m dompet` 11 `text-secondary`.
- [ ] Tile dompet: tinggi 72, radius 16, border 1 `border`, ambient shadow global, padding 16; baris 1 = nama 14/600 + saldo kanan 14/700; baris 2 = meta 12 `text-secondary`; chevron `Icons.chevron_right` 20 `text-secondary` paling kanan.
- [ ] Badge status pill: `Aktif` latar `success` 15% teks `success` 11/700 radius 999 tinggi 20; `Sumber dana utama` latar `warning` 15% teks `warning` 11/700.
- [ ] Tombol tambah dalam daftar: tinggi 48, radius 12, border 1 dashed `border`, latar transparan, ikon `Icons.add` 20 + teks 14/600 `primary` "Tambah Sumber Dana Baru".
- [ ] Ikon dompet: container 40x40 radius 12, latar pastel per jenis (bank `#3B82F6`, e-wallet `#8B5CF6`, tunai `#F59E0B` 15%), glyph dibedakan `Icons.account_balance`, `Icons.account_balance_wallet`, `Icons.payments`.
- [ ] Jarak antar tile 12, gutter 20, jarak kartu ke daftar 24.
- [ ] Verifikasi: `flutter analyze` 0 issue, `flutter test` 420 hijau, capture ulang L14 lalu bandingkan dengan `purwarupa/L14.png`.

---

### L15 - Daftar Peringatan & Notifikasi

| Tampilan Live Terkini | Mockup Purwarupa (Stitch / DESIGN.md) |
| :---: | :---: |
| ![[tangkapan-layar-live/L15-peringatan.png]] | ![[purwarupa/L15.png]] |

**Spesifikasi Desain:**
Top bar back + 'Tandai semua dibaca', daftar peringatan berurutan waktu (level warning kuning 75%, level danger merah >=90%), indikator titik unread, empty state bila belum ada peringatan.

**Catatan Evaluasi Awal:**
- Perlu dicek: tampilan empty state centang hijau vs list tile peringatan berulang, badge level warna, dan padding list.

**Instruksi Perbaikan Agent (Silakan isi arahan di bawah):**
- [ ] *(Menunggu arahan spesifik agent pemeriksa)*

---

### L16 - Hutang & Piutang

| Tampilan Live Terkini | Mockup Purwarupa (Stitch / DESIGN.md) |
| :---: | :---: |
| ![[tangkapan-layar-live/L16-hutang-harus-terima.png]] | ![[purwarupa/L16.png]] |

**Spesifikasi Desain:**
Top bar back + tombol tambah, segmented control (Harus Terima | Harus Bayar), kartu ringkasan total nominal & jumlah belum lunas, list pihak terkait dengan tanggal jatuh tempo & chip status.

**Kesenjangan Visual (LIVE vs Stitch):**
- **Capture tidak valid.** `L16-hutang.png` terbukti duplikat piksel persis dari `L08-beranda.png` (statistik ukuran, jumlah warna, dan warna dominan identik: 720x1280, 2331 warna unik, 48% dominan). `L16-hutang-harus-bayar.png` dan `L16-hutang-harus-terima.png` berukuran 500x1100, render golden test dengan teks tertutup blok warna, bukan screenshot perangkat. Audit visual L16 belum punya dasar.
- Dari sisi mockup, elemen yang wajib dibandingkan setelah capture benar: segmented control `Harus Terima` vs `Harus Bayar` dengan track, kartu ringkasan total + jumlah belum lunas, list pihak dengan chip jatuh tempo dan chip status.

**Instruksi Perbaikan Detail (Checklist untuk Developer):**
- [ ] **Tahap 0, wajib:** capture ulang L16 (kedua tab) dari perangkat dengan ukuran 720x1280, ganti tiga file `L16-*.png` yang rusak. Tanpa ini perbandingan L16 tidak punya dasar.
- [ ] File target: `lib/features/hutang/hutang_view.dart`
- [ ] Segmented control: tinggi 44, latar `border`, radius 12, segmen aktif latar `surface` + teks `primary` + shadow elevasi ringan, segmen non-aktif teks `text-secondary`; animasi pergeseran pill. Wajib terlihat jelas sebagai kontrol, bukan dua label datar.
- [ ] Kartu ringkasan: padding 16, radius 16, ambient shadow global; nominal total 28/700, label 12 `text-secondary`, pill `n orang belum` radius 999 tinggi 24 latar `warning` 15% teks `warning` 11/700.
- [ ] List tile pihak: tinggi 96, radius 16, border 1 `border`, ambient shadow global; avatar/ikon container 40x40 radius 12, nama 14/600, subteks tanggal 12 `text-secondary`, nominal 14/700, chip jatuh tempo radius 999 tinggi 24 latar `danger` 15% teks `danger` 11/700 (merah bila lewat) atau `warning` 15% bila mendekati, chip status `Lunas` memakai `success`.
- [ ] Jarak antar tile 12, gutter 20, jarak antar blok 24.
- [ ] Pastikan penambahan elemen visual tidak mengubah query/DAO total dan tidak mengubah urutan navigasi. Perubahan murni tampilan.
- [ ] Verifikasi: `flutter analyze` 0 issue, `flutter test` 420 hijau, capture ulang L16 lalu bandingkan dengan `purwarupa/L16.png`.

---

### L17 - Transparansi & Cara Kerja AI

| Tampilan Live Terkini | Mockup Purwarupa (Stitch / DESIGN.md) |
| :---: | :---: |
| ![[tangkapan-layar-live/L17-cara-kerja-ai.png]] | ![[purwarupa/L17.png]] |

**Spesifikasi Desain:**
Top bar back, intro 'Tiga hal ini jalan di HP kamu, bukan di server kami', 3 kartu tonal (Klasifikasi kategori TFLite, Profiling keuangan K-Means, Privasi data 100% on-device).

**Kesenjangan Visual (LIVE vs Stitch):**
- **Capture ketukar.** `tangkapan-layar-live/L17-cara-kerja-ai.png` isinya layar **Kelola Kategori**, bukan layar Cara Kerja AI. Layar L17 di aplikasi belum punya capture valid, jadi kesenjangan visualnya belum bisa disimpulkan dari gambar.
- Spesifikasi mockup yang wajib dipenuhi setelah capture benar: top bar back, intro "Tiga hal ini jalan di HP kamu, bukan di server kami", tiga kartu tonal (klasifikasi TFLite, profiling K-Means, privasi on-device), panel keterangan privasi.
- Yang sudah pasti dari kode: `lib/features/ai_ui/cara_kerja_ai_view.dart` harus memakai kartu tonal dengan ambient shadow, bukan kartu datar tanpa elevasi.

**Instruksi Perbaikan Detail (Checklist untuk Developer):**
- [ ] **Tahap 0, wajib:** capture ulang L17 dari perangkat 720x1280, ganti `tangkapan-layar-live/L17-cara-kerja-ai.png` yang saat ini berisi layar Kategori.
- [ ] File target: `lib/features/ai_ui/cara_kerja_ai_view.dart`
- [ ] Kartu penjelasan: latar `card-tonal`, radius 16, padding 16, ambient shadow global, jarak antar kartu 16.
- [ ] Icon badge: container 40x40 radius 12, latar pastel (klasifikasi `#3B82F6` 15%, profiling `#8B5CF6` 15%, privasi `#14B8A6` 15%), ikon `Icons.*` 20 warna penuh.
- [ ] Judul kartu 16/600 `text-primary`, isi 14/400 `text-secondary` spasi baris 1.4.
- [ ] Panel privasi: radius 12, padding 12, latar `success` 15%, ikon `Icons.shield_outlined` 20, teks 12 `text-secondary`.
- [ ] Intro 14/500 `text-primary` dengan margin-bottom 24, gutter 20.
- [ ] Pastikan teks tetap memakai sumber `cara_kerja_ai_teks.dart` dan tidak diubah isinya. Perubahan hanya styling.
- [ ] Verifikasi: `flutter analyze` 0 issue, `flutter test` 420 hijau, capture ulang L17 lalu bandingkan dengan `purwarupa/L17.png`.

---

### L18 - Kelola Kategori Transaksi

| Tampilan Live Terkini | Mockup Purwarupa (Stitch / DESIGN.md) |
| :---: | :---: |
| ![[tangkapan-layar-live/L18-kelola-kategori.png]] | ![[purwarupa/L18.png]] |

**Spesifikasi Desain:**
Top bar back + tombol tambah kategori kustom, overline 'Kategori bawaan' (9 kategori default dengan ikon, nama, pensil rename, dan toggle visibilitas), daftar kategori kustom pengguna (bisa diedit/dihapus), catatan keterangan privasi.

**Kesenjangan Visual (LIVE vs Stitch):**
- **Capture ketukar.** `tangkapan-layar-live/L18-kelola-kategori.png` isinya layar **Kelola Dompet**. Pasangan audit yang benar: isi `L17-cara-kerja-ai.png` (layar Kategori) dibandingkan dengan `purwarupa/L18.png`.
- Baris kategori tanpa container pastel: hanya titik warna 8px dan glyph 24px tanpa wadah, sehingga daftar terasa datar dan seragam.
- Tidak ada baris meta kedua (jumlah transaksi, terakhir dipakai). Mockup menampilkannya 11px abu-abu di bawah nama.
- Trailing baris hanya toggle mata. Mockup punya pensil edit dan tempat hapus sebelum toggle, jadi kategori terasa bisa dikelola penuh.
- Header atas kurang kaya: mockup memuat chip status (`PRIORITAS DETEKSI CERDAS`, `LOCAL ML`, `PRIVACY`), banner privasi, dan counter `KATEGORI KAMU n/20` dengan tombol `Tambah Baru`.
- Jarak baris 10px vs mockup 14px, tanpa shadow, tanpa label seksi yang memisahkan bawaan dan kustom.

**Instruksi Perbaikan Detail (Checklist untuk Developer):**
- [ ] **Tahap 0, wajib:** rename/pindahkan capture agar benar, lalu capture ulang L18 dari layar yang benar (720x1280).
- [ ] File target: `lib/features/kategori/kategori_view.dart`
- [ ] Baris kategori: tinggi 64, radius 16, border 1 `border`, latar `surface`, ambient shadow global, padding 12.
- [ ] Ikon kategori: container 40x40 radius 12, latar warna kategori 15%, glyph 20 warna kategori penuh. Ganti titik 8px.
- [ ] Nama 14/600 `text-primary`, baris meta 11 `text-secondary` "n transaksi · terakhir dipakai 2 hari lalu" (format tanggal memakai formatter yang sudah ada, tanpa mengubah logika).
- [ ] Trailing: ikon `Icons.edit_outlined` 18 dan `Icons.delete_outline` 18 (warna `danger`) sebelum toggle mata, masing-masing dalam area tap 36x36 radius 8. Hanya tampil untuk kategori kustom bila mockup membatasi demikian.
- [ ] Label seksi `Kategori bawaan` dan `Kategori kamu` : teks 11/700 uppercase `text-secondary`, margin-top 24, margin-bottom 8.
- [ ] Header: tambahkan counter pill `n/20` radius 999 tinggi 24 latar tema 15% teks tema 11/700, dan tombol `Tambah Baru` radius 999 tinggi 28 latar tema teks putih 12/600. Chip status dan banner privasi opsional bila mockup menampilkannya, kerjakan setelah inti selesai.
- [ ] Jarak antar baris 14, gutter 20.
- [ ] Pastikan toggle visibilitas tetap memanggil handler yang sama (perubahan tampilan saja).
- [ ] Verifikasi: `flutter analyze` 0 issue, `flutter test` 420 hijau, capture ulang L18 lalu bandingkan dengan `purwarupa/L18.png`.

---

### Layar Tambahan: L13b - Cadangan & Pemulihan Data

| Tampilan Live Terkini |
| :---: |
| ![[tangkapan-layar-live/L13b-cadangan-data.png]] |

**Spesifikasi Desain:**
Layar export/import JSON lengkap dengan warning box risiko keamanan kata sandi, tombol Simpan ke Downloads, dan file picker JSON untuk pemulihan (Ganti atau Gabung).

**Instruksi Perbaikan Agent:**
- [ ] *(Menunggu arahan spesifik agent pemeriksa)*

---

### Layar Tambahan: L16 (Tab 2) - Hutang Piutang (Harus Bayar)

| Tampilan Live Terkini |
| :---: |
| ![[tangkapan-layar-live/L16-hutang-harus-bayar.png]] |

**Spesifikasi Desain:**
Tab kedua L16 yang menampilkan daftar tanggungan pembayaran dan riwayat transaksi yang telah lunas.

**Instruksi Perbaikan Agent:**
- [ ] *(Menunggu arahan spesifik agent pemeriksa)*

---

## Catatan Alur Sesi Selanjutnya

**Prioritas 1, perbaiki dulu data capture (tanpa ini verifikasi akhir tidak mungkin):**

| Masalah | File | Isi sebenarnya / ukuran salah |
| --- | --- | --- |
| Ketukar | `L14-kelola-dompet.png` | berisi layar Profil |
| Ketukar | `L17-cara-kerja-ai.png` | berisi layar Kelola Kategori |
| Ketukar | `L18-kelola-kategori.png` | berisi layar Kelola Dompet |
| Bukan screenshot | `L11-detail-transaksi.png` | 500x900, render golden test |
| Duplikat | `L16-hutang.png` | piksel identik dengan `L08-beranda.png` |
| Bukan screenshot | `L16-hutang-harus-bayar.png` | 500x1100, render golden test |
| Bukan screenshot | `L16-hutang-harus-terima.png` | 500x1100, render golden test |

Capture valid dan sudah diaudit: L08, L09, L10, L12, L13, L14 (dari isi `L18-*.png`), L18 (dari isi `L17-*.png`), L15 (empty state, tidak termasuk fokus).

**Prioritas 2, eksekusi polish:**
Kerjakan bagian Temuan Global lebih dulu karena satu perubahan di `app_card.dart` dan standar shadow/gutter/pill langsung mengubah semua layar. Setelah itu per layar mengikuti checklist masing-masing, urutan: L08, L10, L12, L13, L14, L18, L09, L16, L17, L11.

**Prioritas 3, verifikasi:**
Nilai yang ditandai `MCP Stitch` wajib dibaca dari layar Stitch (klik elemen, baca Effects/Shadow/dimensi), bukan ditebak. Capture ulang setiap layar yang disentuh, bandingkan lagi dengan `purwarupa/`, lalu jalankan `flutter analyze` dan `flutter test`.

**Batasan yang tidak boleh dilanggar:** tidak mengubah logika bisnis, DAO/schema SQLite, controller GetX, binding, routing, model data, dan alur state. Tidak mengubah `lib/ai/`, `assets/model/`, atau versi dependensi. Tidak memakai emoji, wajib `Icons.*` dalam container pastel ber-radius. Perubahan hanya pada `Container`, `BoxDecoration`, `Padding`, `Margin`, `TextStyle`, `BorderRadius`, `BoxShadow`, `Color`, dan layout widget.
