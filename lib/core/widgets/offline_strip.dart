import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class OfflineStrip extends StatelessWidget {
  const OfflineStrip({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 24,
      color: AppColors.warning.withValues(alpha: 0.2),
      alignment: Alignment.center,
      child: Text(
        'Lagi offline, data nyusul.',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 12,
              color: AppColors.textPrimary,
            ),
      ),
    );
  }
}
