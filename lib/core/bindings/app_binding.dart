import 'package:get/get.dart';

import '../connectivity/connectivity_controller.dart';
import '../locale/locale_controller.dart';
import '../state/badge_bell_controller.dart';
import '../theme/theme_controller.dart';

class AppBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<ThemeController>()) {
      Get.put(ThemeController(), permanent: true);
    }
    if (!Get.isRegistered<LocaleController>()) {
      Get.put(LocaleController(), permanent: true);
    }
    if (!Get.isRegistered<ConnectivityController>()) {
      Get.put(ConnectivityController(), permanent: true);
    }
    // Badge lonceng (DESIGN 5.11): satu sumber untuk header L08 + L13, ditulis
    // HomeController (T08) dan PeringatanController (L15, T14).
    if (!Get.isRegistered<BadgeBellController>()) {
      Get.put(BadgeBellController(), permanent: true);
    }
  }
}
