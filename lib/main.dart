import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/bindings/app_binding.dart';
import 'core/routes/app_pages.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/theme_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  AppBinding().dependencies();
  runApp(const MonevaApp());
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
        initialRoute: AppRoutes.shell,
        getPages: appPages,
        initialBinding: AppBinding(),
        defaultTransition: Transition.rightToLeft,
        transitionDuration: const Duration(milliseconds: 250),
      );
    });
  }
}
