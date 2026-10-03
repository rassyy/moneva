import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../state/page_state_controller.dart';

class PageStateView extends StatelessWidget {
  const PageStateView({
    super.key,
    required this.controller,
    required this.loading,
    required this.kosong,
    required this.error,
    this.siap,
  });

  final PageStateController controller;
  final WidgetBuilder loading;
  final WidgetBuilder kosong;
  final WidgetBuilder error;
  final WidgetBuilder? siap;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      switch (controller.status.value) {
        case PageStatus.loading:
          return loading(context);
        case PageStatus.kosong:
          return kosong(context);
        case PageStatus.siap:
          return (siap ?? kosong)(context);
        case PageStatus.error:
          return error(context);
      }
    });
  }
}
