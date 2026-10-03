import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum AppButtonVariant { primary, secondary, outline, text, danger }

class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.loading = false,
    this.expand = true,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool loading;
  final bool expand;
  final IconData? icon;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _tekan = false;

  bool get _aktif => widget.onPressed != null && !widget.loading;

  double get _tinggi =>
      widget.variant == AppButtonVariant.text ? 40 : 52;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    Color latar;
    Color tulis;
    BoxBorder? garis;

    switch (widget.variant) {
      case AppButtonVariant.primary:
        latar = scheme.primary;
        tulis = scheme.onPrimary;
        garis = null;
      case AppButtonVariant.secondary:
        latar = scheme.primaryContainer;
        tulis = scheme.primary;
        garis = null;
      case AppButtonVariant.outline:
        latar = Colors.transparent;
        tulis = AppColors.textPrimary;
        garis = const Border.fromBorderSide(
          BorderSide(color: AppColors.border),
        );
      case AppButtonVariant.text:
        latar = Colors.transparent;
        tulis = scheme.primary;
        garis = null;
      case AppButtonVariant.danger:
        latar = AppColors.danger;
        tulis = Colors.white;
        garis = null;
    }

    if (!_aktif) {
      latar = AppColors.border;
      tulis = AppColors.textDisabled;
      garis = null;
    }

    final isi = widget.loading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: tulis,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: 20, color: tulis),
                const SizedBox(width: 8),
              ],
              Text(widget.label, style: textTheme.labelLarge?.copyWith(color: tulis)),
            ],
          );

    final tombol = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: _aktif ? (_) => setState(() => _tekan = true) : null,
      onTapUp: _aktif
          ? (_) {
              setState(() => _tekan = false);
              widget.onPressed?.call();
            }
          : null,
      onTapCancel: _tekan ? () => setState(() => _tekan = false) : null,
      child: AnimatedScale(
        scale: _tekan ? 0.98 : 1,
        duration: const Duration(milliseconds: 100),
        child: AnimatedOpacity(
          opacity: _tekan ? 0.8 : 1,
          duration: const Duration(milliseconds: 100),
          child: Container(
            height: _tinggi,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: latar,
              border: garis,
              borderRadius: BorderRadius.circular(12),
            ),
            child: isi,
          ),
        ),
      ),
    );

    if (!widget.expand) return tombol;
    return SizedBox(width: double.infinity, child: tombol);
  }
}
