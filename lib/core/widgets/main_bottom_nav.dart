import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../locale/locale_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_shadows.dart';

class MonevaBottomNav extends StatelessWidget {
  const MonevaBottomNav({super.key, required this.index, required this.onPilih});

  final int index;
  final ValueChanged<int> onPilih;

  static const _kunci = [
    'nav_home',
    'nav_riwayat',
    'nav_anggaran',
    'nav_profil',
  ];
  static const _ikon = [
    Icons.home_outlined,
    Icons.receipt_long_outlined,
    Icons.account_balance_wallet_outlined,
    Icons.person_outline,
  ];
  static const _ikonAktif = [
    Icons.home,
    Icons.receipt_long,
    Icons.account_balance_wallet,
    Icons.person,
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final paddingBawah = MediaQuery.paddingOf(context).bottom;

    return Container(
      padding: EdgeInsets.only(bottom: paddingBawah),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border.withValues(alpha: 0.6))),
        boxShadow: AppShadows.navShadow,
      ),
      child: Obx(() {
        final locale = Get.find<LocaleController>();
        final label = [for (final k in _kunci) locale.tr(k)];

        return SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < label.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onPilih(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: i == index
                                ? scheme.primary.withValues(alpha: 0.1)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Icon(
                            i == index ? _ikonAktif[i] : _ikon[i],
                            size: 22,
                            color: i == index
                                ? scheme.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          label[i],
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 11,
                            fontWeight: i == index
                                ? FontWeight.w700
                                : FontWeight.w500,
                            letterSpacing: 0,
                            color: i == index
                                ? scheme.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}
