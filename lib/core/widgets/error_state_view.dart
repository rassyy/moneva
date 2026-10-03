import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_button.dart';

class ErrorStateView extends StatelessWidget {
  const ErrorStateView({
    super.key,
    this.judul = 'Data belum bisa dimuat',
    this.isi = 'Coba lagi sebentar lagi, datanya aman di HP kamu.',
    this.onRetry,
  });

  final String judul;
  final String isi;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 32,
              color: AppColors.danger,
            ),
            const SizedBox(height: 12),
            Text(
              judul,
              textAlign: TextAlign.center,
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              isi,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(fontSize: 12),
            ),
            const SizedBox(height: 16),
            AppButton(
              label: 'Coba lagi',
              onPressed: onRetry,
              variant: AppButtonVariant.secondary,
              expand: false,
            ),
          ],
        ),
      ),
    );
  }
}
