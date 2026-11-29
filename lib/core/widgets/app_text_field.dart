import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    this.label,
    this.hint,
    this.controller,
    this.errorText,
    this.helperText,
    this.keyboardType,
    this.obscureText = false,
    this.onChanged,
    this.onSubmitted,
    this.suffix,
    this.prefix,
    this.maxLenght,
    this.enabled = true,
  });

  final String? label;
  final String? hint;
  final TextEditingController? controller;
  final String? errorText;
  final String? helperText;
  final TextInputType? keyboardType;
  final bool obscureText;
  final ValueChanged<String>? onChanged;

  /// Aksi Enter ditekan di field ini (mis. tambah kata kunci L18).
  final ValueChanged<String>? onSubmitted;

  final Widget? suffix;
  final Widget? prefix;
  final int? maxLenght;
  final bool enabled;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late final FocusNode _fokus = FocusNode()..addListener(() => setState(() {}));

  bool get _fokusAktif => _fokus.hasFocus;
  bool get _adaError => widget.errorText != null;

  @override
  void dispose() {
    _fokus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    Color garis = AppColors.border;
    double tebal = 1;
    if (_adaError) {
      garis = AppColors.danger;
      tebal = 2;
    } else if (_fokusAktif) {
      garis = scheme.primary;
      tebal = 2;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: textTheme.labelSmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
        ],
        AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: garis, width: tebal),
          ),
          child: Center(
            child: TextField(
              focusNode: _fokus,
              controller: widget.controller,
              keyboardType: widget.keyboardType,
              obscureText: widget.obscureText,
              enabled: widget.enabled,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              maxLength: widget.maxLenght,
              style: widget.enabled
                  ? textTheme.bodyMedium
                  : textTheme.bodyMedium?.copyWith(
                      color: AppColors.textDisabled,
                    ),
              textAlignVertical: TextAlignVertical.center,
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                counterText: '',
                hintText: widget.hint,
                prefixIcon: widget.prefix != null
                    ? Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: widget.prefix,
                      )
                    : null,
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 0,
                  minHeight: 0,
                ),
                suffixIcon: widget.suffix,
                suffixIconConstraints: const BoxConstraints(
                  minWidth: 0,
                  minHeight: 0,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 16,
          child: _adaError
              ? Text(
                  widget.errorText!,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    color: AppColors.danger,
                  ),
                )
              : widget.helperText != null
                  ? Text(
                      widget.helperText!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(fontSize: 12),
                    )
                  : null,
        ),
      ],
    );
  }
}
