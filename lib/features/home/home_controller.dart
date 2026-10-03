import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import '../../core/state/page_state_controller.dart';

class HomeController extends PageStateController {
  final sapaan = 'Pagi'.obs;
  final tanggal = ''.obs;

  @override
  void onInit() {
    super.onInit();
    _siapkanWaktu();
  }

  Future<void> _siapkanWaktu() async {
    await initializeDateFormatting('id_ID');
    final now = DateTime.now();
    final jam = now.hour;
    sapaan.value = jam < 11
        ? 'Pagi'
        : jam < 15
            ? 'Siang'
            : jam < 18
                ? 'Sore'
                : 'Malam';
    tanggal.value = DateFormat('EEEE, d MMMM', 'id_ID').format(now);
  }
}
