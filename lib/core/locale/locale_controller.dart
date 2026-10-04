import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

/// Bahasa tampilan (DESIGN.md 8.1): id-santai (default), id-formal, en.
/// Disimpan di t_user.bahasa; kode 'id' (default skema) = id-santai.
/// Kamus masih minimal (label nav + tombol utama) - key lain menyusul.
class LocaleController extends GetxController {
  final bahasa = 'id-santai'.obs;

  /// (kode, nama tampil, contoh) - urutan sama dengan kartu di L06.
  static const daftar = <(String, String, String)>[
    ('id-formal', 'Indonesia Formal', 'Sisa anggaran Anda Rp 50.000'),
    ('id-santai', 'Indonesia Santai', 'Sisa duitmu tinggal 50rb nih'),
    ('en', 'English', 'You have Rp 50,000 left'),
  ];

  static const _kamus = <String, Map<String, String>>{
    'id-santai': {
      'nav_home': 'Beranda',
      'nav_riwayat': 'Riwayat',
      'nav_anggaran': 'Anggaran',
      'nav_profil': 'Profil',
      'next': 'Lanjut',
      'save': 'Simpan',
      'cancel': 'Batal',
      'retry': 'Coba lagi',
      'skip': 'Lewati (opsional)',
      'start': 'Mulai Catat',
      'offline': 'Lagi offline, data nyusul.',
    },
    'id-formal': {
      'nav_home': 'Beranda',
      'nav_riwayat': 'Riwayat',
      'nav_anggaran': 'Anggaran',
      'nav_profil': 'Profil',
      'next': 'Lanjut',
      'save': 'Simpan',
      'cancel': 'Batal',
      'retry': 'Coba lagi',
      'skip': 'Lewati (opsional)',
      'start': 'Mulai Catat',
      'offline': 'Sedang luring, data akan disinkronkan.',
    },
    'en': {
      'nav_home': 'Home',
      'nav_riwayat': 'History',
      'nav_anggaran': 'Budget',
      'nav_profil': 'Profile',
      'next': 'Next',
      'save': 'Save',
      'cancel': 'Cancel',
      'retry': 'Try again',
      'skip': 'Skip (optional)',
      'start': 'Start Tracking',
      'offline': "You're offline, data will sync later.",
    },
  };

  static const kodeBawaan = 'id-santai';

  /// 'id' hasil skema DB dianggap id-santai.
  static String normalisasi(String? kode) {
    if (kode == null || kode.isEmpty || kode == 'id') return kodeBawaan;
    return _kamus.containsKey(kode) ? kode : kodeBawaan;
  }

  String tr(String key) {
    final nilai = _kamus[bahasa.value]?[key];
    if (nilai != null) return nilai;
    debugPrint('Locale: key "$key" belum ada di "${bahasa.value}" - fallback');
    return _kamus[kodeBawaan]?[key] ?? key;
  }

  void pilih(String kode) {
    if (_kamus.containsKey(kode)) bahasa.value = kode;
  }

  void terapkan(String? kode) => bahasa.value = normalisasi(kode);

  /// Nama pendek buat baris Profil ('Santai' / 'Formal' / 'English').
  String namaSingkat() => switch (bahasa.value) {
    'id-formal' => 'Formal',
    'en' => 'English',
    _ => 'Santai',
  };
}
