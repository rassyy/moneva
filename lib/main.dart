import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/bindings/app_binding.dart';
import 'core/routes/app_pages.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/theme_controller.dart';
import 'data/database/db_helper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppBinding().dependencies();
  await _bukaDatabase();
  runApp(const MonevaApp());
}

/// Bootstrap DB (PRD bagian 4: main.dart = DB init + splash).
/// Kalau gagal buka, app tetap jalan - L02 nampilin error inline.
Future<void> _bukaDatabase() async {
  try {
    Get.put<DbHelper>(await DbHelper.open(), permanent: true);
  } catch (e) {
    debugPrint('DB gagal dibuka: $e');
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
