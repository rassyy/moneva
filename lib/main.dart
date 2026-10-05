import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/bindings/app_binding.dart';
import 'core/locale/locale_controller.dart';
import 'core/notifikasi/notifikasi_service.dart';
import 'core/routes/app_pages.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/theme_controller.dart';
import 'data/database/db_helper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppBinding().dependencies();
  await _bukaDatabase();
  await _siapkanNotifikasi();
  runApp(const MonevaApp());
}

/// Bootstrap DB (PRD bagian 4: main.dart = DB init + splash).
/// Kalau gagal buka, app tetap jalan - L02 nampilin error inline.
Future<void> _bukaDatabase() async {
  try {
    Get.put<DbHelper>(await DbHelper.open(), permanent: true);
    await _terapkanPreferensi();
  } catch (e) {
    debugPrint('DB gagal dibuka: $e');
  }
}

/// Preferensi t_user (tema + bahasa) di-apply saat app start (T06).
Future<void> _terapkanPreferensi() async {
  try {
    final user = await Get.find<DbHelper>().userDao.sesiAktif();
    if (user == null) return;
    final tema = user['tema'] as String?;
    if (tema != null && tema.isNotEmpty) {
      Get.find<ThemeController>().pilih(tema);
    }
    Get.find<LocaleController>().terapkan(user['bahasa'] as String?);
  } catch (e) {
    debugPrint('Preferensi gagal dibaca: $e');
  }
}

/// Notifikasi anggaran (T18): init plugin + channel, lalu minta izin
/// Android 13+ HANYA kalau t_user.izin_notifikasi != 0 (default 1). User yang
/// matikan switch di L13 tidak pernah melihat dialog sistem.
Future<void> _siapkanNotifikasi() async {
  if (!Get.isRegistered<NotifikasiService>()) return;
  try {
    final user = Get.isRegistered<DbHelper>()
        ? await Get.find<DbHelper>().userDao.sesiAktif()
        : null;
    // Tidak ada user (fresh install) = default 1, sesuai kolom t_user.
    final diizinkan = (user?['izin_notifikasi'] as num?) != 0;
    await Get.find<NotifikasiService>().init(bolehMintaIzin: diizinkan);
  } catch (e) {
    debugPrint('Notifikasi gagal disiapkan: $e');
  }
}

class MonevaApp extends StatelessWidget {
  const MonevaApp({super.key, this.pakaiGoogleFonts = true});

  final bool pakaiGoogleFonts;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final tema = Get.find<ThemeController>().themeData;

      return GetMaterialApp(
        title: 'MONEVA',
        debugShowCheckedModeBanner: false,
        theme: pakaiGoogleFonts
            ? tema.copyWith(
                textTheme: GoogleFonts.plusJakartaSansTextTheme(
                  tema.textTheme,
                ),
              )
            : tema,
        initialRoute: AppRoutes.splash,
        getPages: appPages,
        initialBinding: AppBinding(),
        defaultTransition: Transition.rightToLeft,
        transitionDuration: const Duration(milliseconds: 250),
      );
    });
  }
}
