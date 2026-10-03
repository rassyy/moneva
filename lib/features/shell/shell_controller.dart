import 'package:get/get.dart';

class ShellController extends GetxController {
  final tab = 0.obs;

  void pindah(int i) {
    tab.value = i;
  }
}
