import 'package:flutter/material.dart';

/// L01 Splash - latar primary penuh, logo MONEVA putih, tagline,
/// progres tipis selama 1,5 detik sebelum pindah layar (task T03).
class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: warna.primary,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/logo_moneva_putih.png',
              width: 132,
              height: 132,
            ),
            const SizedBox(height: 16),
            Text(
              'Catat. Analisis. Saran.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: warna.onPrimary.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 32),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 1500),
              curve: Curves.easeInOut,
              builder: (_, nilai, _) => SizedBox(
                width: 160,
                child: LinearProgressIndicator(
                  value: nilai,
                  minHeight: 4,
                  color: warna.onPrimary,
                  backgroundColor: warna.onPrimary.withValues(alpha: 0.25),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
