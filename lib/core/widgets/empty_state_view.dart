import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_button.dart';

class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.pesan,
    this.sub,
    this.icon = Icons.inbox_outlined,
    this.warnaIkon,
    this.aksiLabel,
    this.onAksi,
    this.aksiVariant = AppButtonVariant.secondary,
    this.aksiLabel2,
    this.onAksi2,
  });

  final String pesan;
  final String? sub;
  final IconData icon;
  final Color? warnaIkon;
  final String? aksiLabel;
  final VoidCallback? onAksi;
  final AppButtonVariant aksiVariant;
  final String? aksiLabel2;
  final VoidCallback? onAksi2;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 64,
              color: warnaIkon ?? AppColors.textSecondary,
            ),
            const SizedBox(height: 16),
            Text(
              pesan,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium,
            ),
            if (sub != null) ...[
              const SizedBox(height: 4),
              Text(
                sub!,
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(fontSize: 12),
              ),
            ],
            if (aksiLabel != null && onAksi != null) ...[
              const SizedBox(height: 20),
              AppButton(
                label: aksiLabel!,
                onPressed: onAksi,
                variant: aksiVariant,
                expand: false,
              ),
              if (aksiLabel2 != null && onAksi2 != null) ...[
                const SizedBox(height: 8),
                AppButton(
                  label: aksiLabel2!,
                  onPressed: onAksi2,
                  variant: AppButtonVariant.secondary,
                  expand: false,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
