import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_shadows.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.tonal = false,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius,
    this.gradient,
    this.boxShadow,
  });

  final Widget child;
  final bool tonal;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final BorderRadius? borderRadius;
  final Gradient? gradient;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = borderRadius ?? BorderRadius.circular(16);

    final dekorasi = BoxDecoration(
      color: gradient != null
          ? null
          : (tonal ? scheme.primaryContainer : AppColors.surface),
      gradient: gradient,
      borderRadius: radius,
      border: tonal
          ? Border.all(color: scheme.primary.withValues(alpha: 0.14))
          : Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      boxShadow: boxShadow ??
          (tonal
              ? AppShadows.tonal(scheme.primary)
              : AppShadows.ambientMd),
    );

    Widget isi = Padding(padding: padding, child: child);

    if (onTap != null) {
      isi = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: isi,
        ),
      );
    }

    return Container(decoration: dekorasi, child: isi);
  }
}
