import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    this.lebar = double.infinity,
    this.tinggi = 16,
    this.radius = 8,
  });

  final double lebar;
  final double tinggi;
  final double radius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = _ctrl.value;
        final posisi = t.clamp(0.0, 1.0);
        return Container(
          width: widget.lebar,
          height: widget.tinggi,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(-1 + posisi * 2, 0),
              end: Alignment(posisi * 2, 0),
              colors: const [
                AppColors.border,
                Color(0xFFF1F5F9),
                AppColors.border,
              ],
            ),
          ),
        );
      },
    );
  }
}

class SkeletonRow extends StatelessWidget {
  const SkeletonRow({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: Row(
        children: [
          const SkeletonBox(lebar: 40, tinggi: 40, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                SkeletonBox(lebar: 140, tinggi: 14, radius: 4),
                SizedBox(height: 6),
                SkeletonBox(lebar: 90, tinggi: 12, radius: 4),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const SkeletonBox(lebar: 64, tinggi: 14, radius: 4),
        ],
      ),
    );
  }
}

class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.jumlah = 5});

  final int jumlah;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < jumlah; i++) ...[
          const SkeletonRow(),
          if (i < jumlah - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class SkeletonKartu extends StatelessWidget {
  const SkeletonKartu({super.key, this.tinggi = 96});

  final double tinggi;

  @override
  Widget build(BuildContext context) {
    return SkeletonBox(lebar: double.infinity, tinggi: tinggi, radius: 16);
  }
}
