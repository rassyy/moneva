# MONEVA - PRD Tahap 3 (Implementasi MVP Flutter)

Status: aktif. Dokumen ini acuan utama OpenCode/AGY sebelum mengerjakan task apa pun.
Dibaca sekali di awal sesi, lalu kerjakan SATU task card per sesi.

---

## 1. Ringkasan dan Luaran

Aplikasi manajemen keuangan mahasiswa berbasis Flutter dengan dua fitur AI on-device:
klasifikasi kategori transaksi otomatis (TFLite) dan profiling peringatan (K-Means).

Tahap 3 dinilai dari:

- Proyek Flutter jalan (bisa `flutter run` di HP/emulator)
- Navigasi antar 18 layar berfungsi
- Fungsi utama: CRUD transaksi, anggaran, kategori, dompet, hutang piutang
- Manajemen data: database lokal 9 tabel (sqflite)
- Validasi input di semua form
- Kode terpublikasi di repo ini dengan commit rutin

Semua data lokal di perangkat. Tanpa backend, tanpa REST API, tanpa Firebase.

## 2. Sumber Kebenaran (WAJIB BACA)

Urutan prioritas kalau ada perbedaan:

1. **DESIGN.md** (repo vault: `40-kuliah/matkul/Mobile-Programming-ProyekAkhir/DESIGN.md`) -
   warna, ukuran, komponen, spesifikasi 18 layar, state handling. **DESIGN.md menang.**
2. **Hasil Stitch** (MCP stitch, project `MONEVA Expense Tracker App`,
   ID `5887029057398715064`) - referensi visual/letak elemen. Kalau beda sama
   DESIGN.md, ikut DESIGN.md tapi wajib dilaporkan di komit (biar ditemukan
   sebelum telat).
3. **Dokumen Tahap 2** (`Tahap2_Perancangan_Sistem_dan_Antarmuka.docx`) - diagram alur,
   ERD, rancangan halaman.

### ID layar Stitch (untuk MCP)

| Kode | Nama layar | Screen ID |
|---|---|---|
| - | MONEVA Logo | a66514b3da804f6b8e0b8c56a70cd45e |
| L01 | Splash Screen | baf458f1aa94451895be792a38d7fa1f |
| L02 | Login / Registrasi | 32e2f386f89e43d9a82031188c5652d5 |
| L03 | Pilih Status | 2ee42b115b494dcd841a456ec54cb19d |
| L04 | Kuis Onboarding | db9de9081f77408a8206164e8fe1e5bc |
| L05 | Pilih Tema Warna | 6ccf1b9ba5ac4b3fb2faf66527005fdd |
| L06 | Pilih Bahasa | f8d6f2308b014a9797344371d86de605 |
| L07 | Hasil Rencana Keuangan | 9933c8c239e44eb2ba20061deeab7682 |
| L08 | Beranda | 66a929a4c9584938878882938591cf88 |
| L09 | Tambah Transaksi | 2665f36a13024b49a1e05d364c7fc217 |
| L10 | Riwayat Transaksi | 0300589d36184764bc7647a6d18b5843 |
| L11 | Detail / Edit Transaksi | 69a62e0a10794f91b4beb93889910df2 |
| L12 | Anggaran | 2843a010bcd643e99d8515be1554898d |
| L13 | Profil Pengguna | 7b183cc974fe4139a0f29031cdbb7e4e |
| L14 | Kelola Dompet | 192d26e149934730bc5beb2b2efd9739 |
| L15 | Daftar Peringatan | 385948923fb84c33a22cd38e024d2a92 |
| L16 | Hutang Piutang | abd7baae156b4376a17c755c2292faa3 |
| L17 | Cara Kerja AI | f0ba8c2457eb4f7aa02add39c0f4e047 |
| L18 | Kelola Kategori | d6e9fdc6a58b472fa58070d5dc593b03 |

Catatan: L17 = Cara Kerja AI, L18 = Kelola Kategori (jangan kebalik).

## 3. Stack dan Dependensi

- Flutter (Dart SDK ^3.12.2), target Android dulu (iOS/web menyusul)
- Dependensi sudah terisi di `pubspec.yaml` - jangan menambah/mengubah versi
  tanpa konfirmasi dulu. Alasan tiap paket:

| Paket | Untuk |
|---|---|
| get | state management + routing (materi modul 11) |
| sqflite | database 9 tabel |
| tflite_flutter | model klasifikasi transaksi |
| google_fonts | Plus Jakarta Sans |
| intl | format rupiah dan tanggal |
| flutter_local_notifications | notifikasi peringatan anggaran |
| connectivity_plus | strip offline |

- Model AI sudah di `assets/model/` (3 file). Jangan diubah/diregenerasi.
- Font Plus Jakarta Sans belum ada file lokalnya, pakai google_fonts dulu.

**Persetujuan penambahan dependensi (T20):** `share_plus` (export JSON ke
share sheet/Downloads) dan `file_picker` (pilih file JSON untuk import).
Disetujui tim AI + user 2026-10-03 karena fitur export/import nggak mungkin
jalan tanpa keduanya. Versi dependensi lain tetap. Sejak ini, tambahan
dependensi berikutnya harus lewat koordinasi yang sama.
Versi jalankan `flutter pub add share_plus file_picker` (biar pub yang
pilih versi compatible Flutter SDK 3.12.2), lalu commit pubspec.yaml +
pubspec.lock

## 4. Struktur Folder

```
lib/
├── main.dart                    # bootstrap: GetX, theme, DB init, splash
├── core/
│   ├── theme/                   # tema Teal/Navy/SoftPink + tokens
│   ├── widgets/                 # komponen bersama: kartu, chip, field, state views
│   └── utils/                   # formatter rupiah/tanggal, validasi
├── data/
│   ├── database/                # db helper + 9 DAO (satu file per tabel)
│   └── models/                  # data class per tabel
├── features/
│   ├── onboarding/              # L01-L07
│   ├── home/                    # L08
│   ├── transaksi/               # L09-L11
│   ├── anggaran/                # L12
│   ├── profil/                  # L13
│   ├── dompet/                  # L14
│   ├── peringatan/              # L15
│   ├── hutang/                  # L16
│   ├── ai_ui/                   # L17, L18
│   └── <fitur>/controllers/ views/   # pola GetX: pisah controller dan view
└── ai/                          # MILIK TIM RASYA - jangan diubah tanpa koordinasi
    ├── ai_service.dart          # fasade: kategorikan(), profilDariJawaban()
    ├── moneva_classifier.dart   # loader tokenizer + interpreter TFLite
    ├── keyword_rule.dart        # keyword kategori custom (word-boundary)
    └── kmeans_profiler.dart     # klaster alert (sensitivity + tone)
```

Aturan: file di `lib/ai/` hanya diubah oleh tim AI. UI cukup memanggil
`AiService.load()` lalu `kategorikan()` - detail model tidak perlu diketahui UI.

## 5. Skema Database (sqflite, nama kolom persis ERD)

```sql
CREATE TABLE t_user (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  email TEXT, nama TEXT, status TEXT,          -- 'mahasiswa' | 'umum'
  tema TEXT DEFAULT 'teal', bahasa TEXT DEFAULT 'id',
  izin_notifikasi INTEGER DEFAULT 1,
  dibuat_pada TEXT
);
CREATE TABLE t_jawaban_kuis (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER, kode_pertanyaan TEXT,       -- 'Q1'..'Q12'
  jawaban_nominal REAL, jawaban_pilihan TEXT,
  FOREIGN KEY (user_id) REFERENCES t_user(id)
);
CREATE TABLE t_profil_keuangan (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER, hasil_kmeans TEXT, skor_sensitivitas REAL,
  batas_aman_per_bulan REAL, target_nabung REAL,
  FOREIGN KEY (user_id) REFERENCES t_user(id)
);
CREATE TABLE t_kategori (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER,                             -- NULL = kategori bawaan
  nama TEXT, warna TEXT, icon_key TEXT,
  kata_kunci TEXT,                             -- dipisah koma, lowercase
  is_bawaan INTEGER DEFAULT 0, is_hidden INTEGER DEFAULT 0
);
CREATE TABLE t_transaksi (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER, kategori_id INTEGER, dompet_id INTEGER,
  jenis TEXT,                                  -- 'masuk' | 'keluar'
  nominal REAL, deskripsi TEXT, tanggal TEXT,
  sumber_prediksi TEXT,                        -- 'model' | 'keyword' | 'manual'
  confidence REAL,
  FOREIGN KEY (user_id) REFERENCES t_user(id)
);
CREATE TABLE t_dompet (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER, nama TEXT, saldo_awal REAL, is_default INTEGER DEFAULT 0
);
CREATE TABLE t_anggaran (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER, kategori_id INTEGER, periode TEXT,  -- 'YYYY-MM'
  batas_nominal REAL
);
CREATE TABLE t_hutang_piutang (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER, arah TEXT,                  -- 'hutang' | 'piutang'
  nama_pihak TEXT, nominal REAL, dibayar REAL DEFAULT 0,
  tanggal_jatuh_tempo TEXT, status TEXT DEFAULT 'berjalan'
);
CREATE TABLE t_peringatan (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER, anggaran_id INTEGER, kategori_id INTEGER,
  level TEXT,                                  -- 'waspada' | 'bahaya' | 'lewat'
  persen_pemakaian REAL, sudah_dibaca INTEGER DEFAULT 0,
  dibuat_pada TEXT
);
```

9 kategori bawaan di-seed sekali saat pertama buka DB (warna hex lihat DESIGN.md 3.4).

## 6. State Management dan Pola Layar

- GetX: `Get.put()` controller per fitur, `Obx()` untuk bagian reaktif.
- **Empat state wajib di setiap layar** (DESIGN.md ketentuan umum):
  - loading: skeleton (bukan spinner melompong)
  - kosong: ilustrasi + tombol aksi
  - error: pesan + tombol "Coba lagi"
  - offline: strip di bawah header (dari connectivity_plus)
- Prioritas render: error > offline > loading.
- Simpan preferensi (tema, bahasa) di t_user - jangan pakai shared_preferences
  supaya satu sumber.

## 7. Design Tokens Ringkas

Detail lengkap di DESIGN.md bagian 3. Yang sering dipakai:

- Tema: `primary` Teal `#0F766E` (default) / Navy `#1E3A5F` / Soft Pink `#BE185D`
- Neutral: surface `#FFFFFF`, background `#F8FAFC`, text `#0F172A` /
  `#64748B`, border `#E2E8F0`
- Status: success `#22C55E`, warning `#F59E0B`, danger `#EF4444`, info `#3B82F6`
- Warna 9 kategori **FIXED**, tidak ikut tema
- Tipografi: Plus Jakarta Sans - display 28/700, title 20/700, heading 16/600,
  body 14/400, caption 12/400
- Grid 4px; radius kartu 16, tombol 12, chip 999, sheet 24; bottom nav 64 (4 tab: Beranda/Riwayat/Anggaran/Profil); FAB 56
- Elevation: kartu 0 (pakai border 1px), sheet 8, dialog 12, FAB 4

## 8. Kontrak AI (dipakai UI tanpa tahu isi model)

```dart
final ai = await AiService.load();          // sekali, mis. di app bootstrap
final hasil = ai.kategorikan(deskripsi, customKeywordMap);
// hasil.sumber: 'keyword' | 'model' | 'manual'
// hasil.kategoriLabel / hasil.kategoriId / hasil.confidence
if (!hasil.otomatis) { /* buka pemilih kategori manual */ }

final profil = ai.profilDariJawaban([/* 10 nilai kuis */]);
// profil.sensitivity: 0.65-0.85 (ambang strip peringatan)
// profil.tone: 'santai' | 'menengah' | 'waspada' | 'ketat' (nada tips)
```

Aturan:

- Urutan keputusan kategori: keyword custom -> TFLite (confidence >= 0.60) -> manual.
- Simpan `sumber_prediksi` + `confidence` di t_transaksi tiap simpan.
- Label klaster **tidak pernah** ditampilkan (L17 menjelaskan cara kerja, bukan label).
- Notifikasi: 75% (atau sensitivity) = strip kuning + badge, 90% = bahaya,
  >100% = dialog satu kali per kategori per bulan.

## 9. Template Task Card dan Daftar Task

### Format task card (1 sesi OpenCode = 1 kartu)

```
TASK: Txx - <nama>
LAYAR: <kode + screen ID Stitch>
BACA DULU: PRD.ini (bagian terkait) + DESIGN.md bagian 6 <kode layar>
LAKUKAN: <langkah konkret>
SELESAI KALAU: flutter analyze 0 error | 4 state ada | navigasi back jalan
               | screenshot layar | commit "feat(Txx): ..."
```

### Daftar task (urut pengerjaan)

| ID | Task | Catatan |
|---|---|---|
| T01 | App shell: routing GetX, tema 3 pilihan, bottom nav, komponen dasar core/widgets | fondasi, kerjakan pertama |
| T02 | Database: helper + 9 DAO + seed 9 kategori bawaan + unit test insert/query | fondasi |
| T03 | L01 Splash + L02 Login/Registrasi (lokal, hash password + tombol guest) | onboarding |
| T04 | L03 Pilih Status | |
| T05 | L04 Kuis 12 soal (template, progres, simpan bertahap) | conditional: Q3 (Q2 bukan "Ga ngekos"), Q6 (Q5 bukan "Ga ada"), Q9 (Q8 bukan "Jarang") per DESIGN.md bagian 6 L04; Q4 & Q12 selalu tampil (nilai 0 kalau tak dijawab) |
| T06 | L05 Pilih Tema + L06 Pilih Bahasa | |
| T07 | L07 Hasil Rencana Keuangan (kalkulasi alokasi 6 bulan) | |
| T08 | L08 Beranda (kartu sisa + donut + top3 kategori + strip alert + FAB) | |
| T09 | L09 Tambah Transaksi + sambung AiService | 1 sesi mungkin perlu 2 kartu |
| T10 | L10 Riwayat (filter tanggal/kategori) + L11 Detail/Edit/Hapus | |
| T11 | L12 Anggaran (progress per kategori, ambang dari profil sensitivity) | |
| T12 | L13 Profil + logout/ulang kuis | |
| T13 | L14 Kelola Dompet | |
| T14 | L15 Daftar Peringatan + badge lonceng | |
| T15 | L16 Hutang Piutang | |
| T16 | L18 Kelola Kategori (CRUD custom, ikon, kata kunci, batas 20) | |
| T17 | L17 Cara Kerja AI (teks hasil, lihat bagian 8) | |
| T18 | Notifikasi lokal + flush peringatan (75/90/100%) + K-Means di alur kuis | |
| T19 | Validasi input semua form + error state | |
| T20 | Export/import data JSON + mode offline strip | |
| T21 | Pola: onboarding guard, deep link back, uji alur penuh + bugfix | penutup |
| T22 | Rekomendasi anggaran dari hasil kuis (seed L12 + pill saran di sheet) | hibrida: dua aksi di state kosong, user tetap bisa manual |

Catatan L07: alokasi anggaran dihitung dari jawaban kuis (rumus sederhana:
total pengeluaran terprediksi dibagi proporsional ke 9 kategori, target nabung
dipotong duluan). Bukan hasil K-Means.

Catatan konflik (T22): PRD T07 dulu menulis "alokasi 6 bulan", DESIGN L07/L12
memakai bulanan dan `t_anggaran` juga per-baris per-bulan. Keputusan: tampil
bulanan (DESIGN.md > PRD saat konflik); rekomendasi dihitung ulang dari
`t_jawaban_kuis` tiap dibutuhkan, tanpa tabel baru.

## 10. Git Workflow dan Definition of Done

- `main` selalu bisa jalan. Kerja di branch `feat/Txx-nama`, merge sendiri
  setelah lolos cek, atau buka PR minta review.
- Pesan commit: `feat(T08): beranda ringkas bulan ini`, `fix(T09): validasi nominal kosong`.
- Definition of Done per task card (wajib semua):
  1. `flutter analyze` tanpa error
  2. Empat state (loading/kosong/error/offline) ada
  3. Spesifikasi layar cocok DESIGN.md bagian 6
  4. Navigasi masuk + back jalan
  5. Screenshot hasil di HP/emulator
  6. Commit masuk `main`

## 11. Di Luar Scope Tahap 3

- Sinkronisasi cloud / Firebase Auth / REST API (struktur user_id sudah siap,
  jadi gampang nambah nanti)
- Backend homeserver
- Ganti versi dependensi tanpa koordinasi
- Merapikan/rebuild aset model AI (tokenizernya sudah final)
- Uji ke pengguna (Tahap 4), APK rilis (Tahap 4/5)
