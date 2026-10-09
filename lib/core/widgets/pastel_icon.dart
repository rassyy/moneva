import 'package:flutter/material.dart';

/// Ikon container pastel standar: 40x40, radius 12, background 15% opacity,
/// icon 20px warna penuh. Sesuai panduan DESIGN.md & MCP Stitch.
class PastelIcon extends StatelessWidget {
  const PastelIcon({
    super.key,
    required this.icon,
    this.color,
    this.size = 40.0,
    this.iconSize = 20.0,
    this.borderRadius = 12.0,
  });

  final IconData icon;
  final Color? color;
  final double size;
  final double iconSize;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final primaryColor = color ?? scheme.primary;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Icon(
        icon,
        size: iconSize,
        color: primaryColor,
      ),
    );
  }
}
