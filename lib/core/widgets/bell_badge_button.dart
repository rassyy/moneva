import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../state/badge_bell_controller.dart';
import '../theme/app_colors.dart';

/// Badge lonceng (DESIGN.md 5.11): ikon lonceng 24 di header, badge bulat
/// `danger` diameter 16 dengan angka 10/700 putih. Badge cuma muncul kalau
/// ada peringatan belum dibaca.
///
/// Dipakai header L08 (Beranda, T08) dan L13 (Profil, T12). Jumlahnya dibaca
/// dari [BadgeBellController] - satu sumber, jadi L08 dan L13 selalu sama.
class BellBadgeButton extends StatelessWidget {
  const BellBadgeButton({super.key, required this.onTap, this.tooltip});

  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<BadgeBellController>();

    return Obx(() {
      final jumlah = controller.jumlahBelumDibaca.value;

      return Stack(
        clipBehavior: Clip.none,
        children: [
          IconButton(
            onPressed: onTap,
            icon: const Icon(Icons.notifications_outlined, size: 24),
            tooltip: tooltip ?? 'Peringatan',
            padding: EdgeInsets.zero,
          ),
          if (jumlah > 0)
            Positioned(
              right: 4,
              top: 4,
              child: Container(
                key: const Key('badge-lonceng'),
                width: 16,
                height: 16,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.danger,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  jumlah > 99 ? '99' : '$jumlah',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                ),
              ),
            ),
        ],
      );
    });
  }
}
