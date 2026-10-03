import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class MonevaBottomNav extends StatelessWidget {
  const MonevaBottomNav({super.key, required this.index, required this.onPilih});

  final int index;
  final ValueChanged<int> onPilih;

  static const _label = ['Beranda', 'Riwayat', 'Anggaran', 'Profil'];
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
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SizedBox(
        height: 64,
        child: Row(
          children: [
            for (var i = 0; i < _label.length; i++)
              Expanded(
                child: InkWell(
                  onTap: () => onPilih(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        i == index ? _ikonAktif[i] : _ikon[i],
                        size: 24,
                        color:
                            i == index ? scheme.primary : AppColors.textSecondary,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _label[i],
                        style: textTheme.labelSmall?.copyWith(
                          fontSize: 10,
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
      ),
    );
  }
}
