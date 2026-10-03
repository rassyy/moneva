import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

class ConnectivityController extends GetxController {
  final offline = false.obs;

  StreamSubscription<List<ConnectivityResult>>? _sub;

  @override
  void onInit() {
    super.onInit();
    _cek();
    _sub = Connectivity().onConnectivityChanged.listen(
      _terapkan,
      onError: (Object _) {},
    );
  }

  Future<void> _cek() async {
    try {
      _terapkan(await Connectivity().checkConnectivity());
    } catch (_) {
      offline.value = false;
    }
  }

  void _terapkan(List<ConnectivityResult> hasil) {
    offline.value = hasil.isEmpty ||
        hasil.every((r) => r == ConnectivityResult.none);
  }

  Future<void> muatUlang() => _cek();

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }
}
