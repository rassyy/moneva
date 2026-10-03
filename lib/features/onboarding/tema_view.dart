import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/tema_palet.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/widgets/app_button.dart';

class TemaView extends GetView<ThemeController> {
  const TemaView({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilih Tema Warna'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Pilih tampilan favoritmu', style: textTheme.titleLarge),
          const SizedBox(height: 16),
          for (final palet in TemaPalet.daftar) ...[
            Obx(
              () => _KartuTema(
                palet: palet,
                terpilih: controller.tema.value == palet.key,
                onTap: () => controller.pilih(palet.key),
              ),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 12),
          AppButton(
            label: 'Lanjut',
            onPressed: () => Get.back(),
          ),
        ],
      ),
    );
  }
}

class _KartuTema extends StatelessWidget {
  const _KartuTema({
    required this.palet,
    required this.terpilih,
    required this.onTap,
  });

  final TemaPalet palet;
  final bool terpilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        height: 132,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: terpilih ? palet.primaryLight : AppColors.border,
            width: terpilih ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: palet.primaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SALDO KECIL',
                            style: textTheme.labelSmall?.copyWith(
                              fontSize: 8,
                              color: palet.primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Rp 500.000',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall?.copyWith(
                              fontSize: 13,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    height: 24,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: palet.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '+ Catatan',
                      style: textTheme.labelSmall?.copyWith(
                        fontSize: 9,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: CircularProgressIndicator(
                      value: 0.66,
                      strokeWidth: 6,
                      backgroundColor: AppColors.border,
                      valueColor: AlwaysStoppedAnimation(palet.primary),
                    ),
                  ),
                  if (terpilih) ...[
                    const SizedBox(width: 8),
                    Icon(
                      Icons.check_circle,
                      size: 20,
                      color: palet.primaryLight,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(palet.nama, style: textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}
