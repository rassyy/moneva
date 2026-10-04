// T08 - donut 9 kategori (DESIGN 5.8): diameter 64, ring 12, potongan warna
// kategori FIXED dari t_kategori.warna, sisanya `border`. Legend di bawah
// ring (3 baris) - ruang kartu ga cukup buat legend sejajar.

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'ringkas_bulan.dart';

class DonutKategori extends StatelessWidget {
  const DonutKategori({
    super.key,
    required this.bagian,
    required this.dasar,
    required this.persenSisa,
  });

  static const double diameter = 64;
  static const double tebal = 12;

  /// Semua kategori (9 bawaan), nilai > 0 yang jadi potongan.
  final List<BagianKategori> bagian;

  /// Penyebut lingkaran penuh (lihat RingkasBulan.dasarDonut).
  final double dasar;

  /// Angka tengah: persen sisa.
  final double persenSisa;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return SizedBox(
      width: diameter,
      height: diameter,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size.square(diameter),
            painter: _DonutPainter(bagian: bagian, dasar: dasar),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${persenSisa.round()}%',
                style: teks.bodyMedium?.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'sisa',
                style: teks.bodySmall?.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({required this.bagian, required this.dasar});

  final List<BagianKategori> bagian;
  final double dasar;

  @override
  void paint(Canvas canvas, Size size) {
    const tinggi = DonutKategori.tebal;
    final r = (size.shortestSide - tinggi) / 2;
    if (r <= 0) return;

    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: r,
    );
    final garis = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = tinggi
      ..strokeCap = StrokeCap.butt;

    // Latar ring: `border` (bagian yang sisa).
    garis.color = AppColors.border;
    canvas.drawArc(rect, -1.5707963267948966, 6.283185307179586, false, garis);

    if (dasar <= 0) return;
    const penuh = 6.283185307179586;
    var sudut = -1.5707963267948966;
    var sisaSapuan = penuh;
    for (final b in bagian) {
      if (b.nilai <= 0) continue;
      // Pengeluaran boleh lebih besar dari pemasukan - ring tetap 1 penuh.
      final sapuan = (b.nilai / dasar * penuh).clamp(0.0, sisaSapuan);
      if (sapuan <= 0) break;
      garis.color = b.warna;
      canvas.drawArc(rect, sudut, sapuan, false, garis);
      sudut += sapuan;
      sisaSapuan -= sapuan;
      if (sisaSapuan <= 0) break;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.dasar != dasar || old.bagian != bagian;
}
