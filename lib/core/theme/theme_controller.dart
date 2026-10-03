import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'app_theme.dart';
import 'tema_palet.dart';

class ThemeController extends GetxController {
  final tema = TemaPalet.teal.key.obs;

  TemaPalet get palet => TemaPalet.of(tema.value);

  ThemeData get themeData => AppTheme.build(tema.value);

  void pilih(String key) {
    if (TemaPalet.daftar.any((t) => t.key == key)) {
      tema.value = key;
    }
  }
}
