import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

enum PageStatus { loading, kosong, siap, error }

class PageStateController extends GetxController {
  final status = PageStatus.loading.obs;

  @override
  void onInit() {
    super.onInit();
    muat();
  }

  @protected
  Future<bool> ambilData() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return false;
  }

  Future<void> muat() async {
    status.value = PageStatus.loading;
    try {
      final ada = await ambilData();
      status.value = ada ? PageStatus.siap : PageStatus.kosong;
    } catch (_) {
      status.value = PageStatus.error;
    }
  }
}
