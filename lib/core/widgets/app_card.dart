import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.tonal = false,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final bool tonal;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final dekorasi = BoxDecoration(
      color: tonal ? scheme.primaryContainer : AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: tonal ? null : Border.all(color: AppColors.border),
    );

    Widget isi = Padding(padding: padding, child: child);

    if (onTap != null) {
      isi = InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: isi,
      );
    }

    return Container(decoration: dekorasi, child: isi);
  }
}
