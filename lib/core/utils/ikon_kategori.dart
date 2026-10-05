import 'package:flutter/material.dart';

/// Ikon per kategori bawaan - pool DESIGN.md bagian 9 (piring-garpu, mobil,
/// film, tas, buku, rumah, tag, pil, titik-tiga) dipetakan ke Material Icons
/// sampai aset pool 64 ikon masuk.
///
/// [ikonDariKey] juga dipakai baris kategori custom di L18 - semua 64 kunci
/// pool ada di sini, bukan cuma 9 bawaan.
IconData ikonDariKey(String key) => switch (key) {
  // Grid 1 (22) - DESIGN.md bagian 9.
  'piring-garpu' => Icons.restaurant_outlined,
  'mobil' => Icons.directions_car_outlined,
  'film' => Icons.movie_outlined,
  'tas' => Icons.shopping_bag_outlined,
  'buku' => Icons.menu_book_outlined,
  'rumah' => Icons.home_outlined,
  'tag' => Icons.sell_outlined,
  'titik-tiga' => Icons.more_horiz,
  'pil' => Icons.medication_outlined,
  'kopi' => Icons.coffee_outlined,
  'teh' => Icons.local_cafe_outlined,
  'gorengan' => Icons.lunch_dining_outlined,
  'buah' => Icons.apple_outlined,
  'roti' => Icons.bakery_dining_outlined,
  'kue' => Icons.cake_outlined,
  'mie' => Icons.ramen_dining_outlined,
  'susu' => Icons.local_drink_outlined,
  'motor' => Icons.motorcycle_outlined,
  'bensin' => Icons.local_gas_station_outlined,
  'bus' => Icons.directions_bus_outlined,
  'kereta' => Icons.train_outlined,
  'pesawat' => Icons.flight_outlined,
  // Grid 2 (22).
  'taksi' => Icons.local_taxi_outlined,
  'baju' => Icons.checkroom_outlined,
  'sepatu' => Icons.ice_skating_outlined,
  'hp' => Icons.smartphone_outlined,
  'laptop' => Icons.laptop_mac_outlined,
  'kosmetik' => Icons.face_retouching_natural_outlined,
  'hadiah' => Icons.card_giftcard_outlined,
  'game' => Icons.sports_esports_outlined,
  'musik' => Icons.headphones_outlined,
  'konser' => Icons.mic_external_on_outlined,
  'baca' => Icons.auto_stories_outlined,
  'olahraga' => Icons.sports_basketball_outlined,
  'bioskop' => Icons.theaters_outlined,
  'pensil' => Icons.edit_outlined,
  'printer' => Icons.print_outlined,
  'tas-sekolah' => Icons.backpack_outlined,
  'loker' => Icons.lock_outline,
  'sertifikat' => Icons.workspace_premium_outlined,
  'lampu' => Icons.lightbulb_outline,
  'pulsa' => Icons.phone_android_outlined,
  'listrik' => Icons.bolt_outlined,
  'air' => Icons.water_drop_outlined,
  // Grid 3 (20).
  'wifi' => Icons.wifi_outlined,
  'asuransi' => Icons.shield_outlined,
  'cicilan' => Icons.request_quote_outlined,
  'uang-tunai' => Icons.payments_outlined,
  'bank' => Icons.account_balance_outlined,
  'e-wallet' => Icons.wallet_outlined,
  'koin' => Icons.monetization_on_outlined,
  'brankas' => Icons.savings_outlined,
  'kartu' => Icons.credit_card_outlined,
  'hati' => Icons.favorite_border,
  'terima-kasih' => Icons.volunteer_activism_outlined,
  'sedih' => Icons.sentiment_dissatisfied_outlined,
  'target' => Icons.track_changes_outlined,
  'peringatan' => Icons.warning_amber_outlined,
  'kalender' => Icons.calendar_month_outlined,
  'orang' => Icons.person_outline,
  'keluarga' => Icons.groups_outlined,
  'hewan' => Icons.pets_outlined,
  'pohon' => Icons.park_outlined,
  'apotek' => Icons.vaccines_outlined,
  _ => Icons.category_outlined,
};

/// 9 ikon yang dipakai kategori bawaan (label analisis model). DESIGN.md
/// bagian 9: ikon ini tidak boleh dipakai ulang untuk kategori custom.
const List<String> ikonBawaan = [
  'piring-garpu',
  'mobil',
  'film',
  'tas',
  'buku',
  'rumah',
  'tag',
  'pil',
  'titik-tiga',
];

/// Pool ikon L18, urutan DESIGN.md bagian 9 (3 contact sheet 22+22+20).
/// Ikon bawaan ikut ada supaya daftar always 64 dan urutannyamatches DESIGN.
const List<String> poolIkon = [
  // Grid 1 (22)
  'piring-garpu', 'mobil', 'film', 'tas', 'buku', 'rumah', 'tag', 'titik-tiga',
  'pil', 'kopi', 'teh', 'gorengan', 'buah', 'roti', 'kue', 'mie', 'susu',
  'motor', 'bensin', 'bus', 'kereta', 'pesawat',
  // Grid 2 (22)
  'taksi', 'baju', 'sepatu', 'hp', 'laptop', 'kosmetik', 'hadiah', 'game',
  'musik', 'konser', 'baca', 'olahraga', 'bioskop', 'pensil', 'printer',
  'tas-sekolah', 'loker', 'sertifikat', 'lampu', 'pulsa', 'listrik', 'air',
  // Grid 3 (20)
  'wifi', 'asuransi', 'cicilan', 'uang-tunai', 'bank', 'e-wallet', 'koin',
  'brankas', 'kartu', 'hati', 'terima-kasih', 'sedih', 'target', 'peringatan',
  'kalender', 'orang', 'keluarga', 'hewan', 'pohon', 'apotek',
];

/// Pool ikon yang boleh dipakai kategori custom = 64 - 9 ikon bawaan
/// (DESIGN.md bagian 9: ikon bawaan tidak boleh dipakai ulang).
final List<String> poolIkonCustom = List<String>.unmodifiable(
  poolIkon.where((k) => !ikonBawaan.contains(k)),
);

/// Warna HEX pilihan buat kategori custom. 9 warna kategori bawaan
/// (DESIGN.md 3.4) dipakai ulang karena paletnya sudah FIXED dan jelas
/// terbaca di donut/bar chart.
const List<String> poolWarna = [
  '#F59E0B',
  '#3B82F6',
  '#8B5CF6',
  '#EC4899',
  '#6366F1',
  '#14B8A6',
  '#EF4444',
  '#6B7280',
  '#22C55E',
  '#0EA5E9',
  '#D946EF',
  '#F97316',
];