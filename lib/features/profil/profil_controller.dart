import 'package:get/get.dart';

import '../../core/state/page_state_controller.dart';

class ProfilController extends PageStateController {
  final notifikasi = true.obs;

  @override
  Future<bool> ambilData() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return true;
  }
}
