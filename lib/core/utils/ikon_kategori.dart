import 'package:flutter/material.dart';

/// Ikon per kategori bawaan - pool DESIGN.md bagian 9 (piring-garpu, mobil,
/// film, tas, buku, rumah, tag, pil, titik-tiga) dipetakan ke Material Icons
/// sampai aset pool 64 ikon masuk.
IconData ikonDariKey(String key) => switch (key) {
  'piring-garpu' => Icons.restaurant_outlined,
  'mobil' => Icons.directions_car_outlined,
  'film' => Icons.movie_outlined,
  'tas' => Icons.shopping_bag_outlined,
  'buku' => Icons.menu_book_outlined,
  'rumah' => Icons.home_outlined,
  'tag' => Icons.sell_outlined,
  'pil' => Icons.medication_outlined,
  'titik-tiga' => Icons.more_horiz,
  'motor' => Icons.motorcycle_outlined,
  'bus' => Icons.directions_bus_outlined,
  'kereta' => Icons.train_outlined,
  'pesawat' => Icons.flight_outlined,
  'wifi' => Icons.wifi_outlined,
  'listrik' => Icons.bolt_outlined,
  'air' => Icons.water_drop_outlined,
  'pulsa' => Icons.phone_android_outlined,
  'laptop' => Icons.laptop_mac_outlined,
  'kopi' => Icons.coffee_outlined,
  _ => Icons.category_outlined,
};
