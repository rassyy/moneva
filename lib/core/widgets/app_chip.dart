import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum AppChipVariant { neutral, selected, category }

class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.variant = AppChipVariant.neutral,
    this.warna,
    this.icon,
    this.kecil = false,
    this.onTap,
    this.onDismiss,
  });

  final String label;
  final AppChipVariant variant;
  final Color? warna;
  final IconData? icon;
  final bool kecil;
  final VoidCallback? onTap;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final tinggi = kecil ? 24.0 : 28.0;

    Color latar;
    Color tulis;
    switch (variant) {
      case AppChipVariant.neutral:
        latar = AppColors.surface;
        tulis = AppColors.textPrimary;
      case AppChipVariant.selected:
        latar = scheme.primary;
        tulis = Colors.white;
      case AppChipVariant.category:
        latar = (warna ?? scheme.primary).withValues(alpha: 0.15);
        tulis = warna ?? scheme.primary;
    }

    final isi = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: tulis),
          const SizedBox(width: 5),
        ],
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(
            fontSize: 12,
            color: tulis,
            fontWeight: variant == AppChipVariant.neutral
                ? FontWeight.w500
                : FontWeight.w600,
          ),
        ),
        if (onDismiss != null) ...[
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onDismiss,
            child: Icon(Icons.close, size: 16, color: tulis),
          ),
        ],
      ],
    );

    final chip = Container(
      height: tinggi,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(999),
        border: variant == AppChipVariant.neutral
            ? Border.all(color: AppColors.border.withValues(alpha: 0.8))
            : null,
      ),
      // Tanpa Center/alignment: Container jadi selebar isi (Row min).
      // Center bikin chip melebar sampai batas constraints - salah di Wrap.
      child: isi,
    );

    if (onTap == null) return chip;
    return GestureDetector(onTap: onTap, child: chip);
  }
}
