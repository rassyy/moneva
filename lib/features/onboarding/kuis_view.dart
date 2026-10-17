import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_chip.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/skeleton.dart';
import 'kuis_controller.dart';
import 'kuis_pertanyaan.dart';

/// L04 Kuis Onboarding (DESIGN.md bagian 6 L4):
/// top bar ← + judul tengah, bar progres 8px nomor/13, satu soal per layar,
/// tipe A nominal / B pilihan / C multi-select / T teks (Q0 nama), Lanjut
/// menempel bawah.
class KuisView extends GetView<KuisController> {
  const KuisView({super.key});

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final offline = Get.find<ConnectivityController>().offline;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Kuis Keuangan', style: teks.titleLarge),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: controller.mundur,
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Obx(
              () => offline.value
                  ? const OfflineStrip()
                  : const SizedBox.shrink(),
            ),
            Expanded(
              child: PageStateView(
                controller: controller,
                loading: (_) => const _SkeletonKuis(),
                kosong: (_) => EmptyStateView(
                  icon: Icons.quiz_outlined,
                  pesan: 'Belum ada sesi pengguna',
                  sub: 'Masuk atau lanjut sebagai tamu dulu.',
                  aksiLabel: 'Ke Login',
                  onAksi: () => Get.offAllNamed(AppRoutes.login),
                ),
                error: (_) => ErrorStateView(onRetry: controller.muat),
                siap: (_) => const _IsiKuis(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonKuis extends StatelessWidget {
  const _SkeletonKuis();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(tinggi: 8, radius: 4),
          SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: SkeletonBox(tinggi: 12, lebar: 64, radius: 4),
          ),
          SizedBox(height: 24),
          SkeletonBox(tinggi: 24, lebar: 260, radius: 4),
          SizedBox(height: 12),
          SkeletonBox(tinggi: 14, lebar: 200, radius: 4),
          SizedBox(height: 24),
          SkeletonKartu(tinggi: 88),
          SizedBox(height: 12),
          SkeletonKartu(tinggi: 48),
          SizedBox(height: 12),
          SkeletonKartu(tinggi: 48),
        ],
      ),
    );
  }
}

class _IsiKuis extends GetView<KuisController> {
  const _IsiKuis();

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    // Obx luar: teks soal, helper, dan area jawaban ikut kode aktif.
    return Obx(() {
      final p = controller.aktif;

      if (p == null) {
        return EmptyStateView(
          icon: Icons.quiz_outlined,
          pesan: 'Soal belum termuat',
          aksiLabel: 'Muat ulang',
          onAksi: controller.muat,
        );
      }

      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragEnd: (details) {
          final v = details.primaryVelocity ?? 0;
          if (v > 400) {
            controller.mundur();
          } else if (v < -400 && controller.bisaLanjut) {
            controller.lanjut();
          }
        },
        // Ketuk di luar field nominal = blur -> format titik ribuan.
        child: Listener(
          onPointerDown: (_) {
            if (controller.fokusNominal.hasFocus) {
              controller.fokusNominal.unfocus();
            }
          },
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  children: [
                    _Progres(controller: controller),
                    const SizedBox(height: 24),
                    Text(
                      p.teksUntuk(controller.statusUser),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: teks.titleLarge,
                    ),
                    if (p.helper != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        p.helper!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: teks.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    _Jawaban(controller: controller, pertanyaan: p),
                  ],
                ),
              ),
              _Bawah(controller: controller),
            ],
          ),
        ),
      );
    });
  }
}

class _Progres extends StatelessWidget {
  const _Progres({required this.controller});

  final KuisController controller;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final warna = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          width: double.infinity,
          height: 8,
          decoration: BoxDecoration(
            color: AppColors.border,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Obx(
            () => AnimatedFractionallySizedBox(
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeInOut,
              alignment: Alignment.centerLeft,
              widthFactor: controller.progres,
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: warna.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Obx(
          () => Text(
            '${controller.nomor} dari ${kuisSemua.length}',
            style: teks.bodySmall?.copyWith(fontSize: 12),
          ),
        ),
      ],
    );
  }
}

class _Jawaban extends StatelessWidget {
  const _Jawaban({required this.controller, required this.pertanyaan});

  final KuisController controller;
  final KuisPertanyaan pertanyaan;

  @override
  Widget build(BuildContext context) {
    switch (pertanyaan.tipe) {
      case KuisTipe.nominal:
        return _Nominal(controller: controller, pertanyaan: pertanyaan);
      case KuisTipe.pilihan:
        return _Pilihan(controller: controller, pertanyaan: pertanyaan);
      case KuisTipe.multi:
        return _Multi(controller: controller, pertanyaan: pertanyaan);
      case KuisTipe.teks:
        return _Teks(controller: controller, pertanyaan: pertanyaan);
    }
  }
}

class _Nominal extends StatelessWidget {
  const _Nominal({required this.controller, required this.pertanyaan});

  final KuisController controller;
  final KuisPertanyaan pertanyaan;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return Obx(() {
      final error = controller.errorNominal;
      final garis = error != null ? AppColors.danger : AppColors.border;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () =>
                FocusScope.of(context).requestFocus(controller.fokusNominal),
            child: Container(
              // Tinggi 88 jadi batas bawah - teks besar tetap lega (T23).
              constraints: const BoxConstraints(minHeight: 88),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: garis, width: error != null ? 2 : 1),
              ),
              child: Row(
                children: [
                  Text(
                    'Rp',
                    style: teks.titleMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    // Font nominal mengecil sendiri kalau layar/teks kecil.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: IntrinsicWidth(
                        child: TextField(
                          controller: controller.nominalCtrl,
                          focusNode: controller.fokusNominal,
                          onChanged: controller.ubahNominal,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => controller.fokusNominal.unfocus(),
                          style: teks.displaySmall?.copyWith(
                            fontSize: 34,
                            fontWeight: FontWeight.w700,
                          ),
                          decoration: const InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                            focusedErrorBorder: InputBorder.none,
                            hintText: '0',
                            hintStyle: TextStyle(color: AppColors.textDisabled),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            // Ruang pesan error nominal; kosong = jaga jarak 16px.
            height: error == null ? 16 : null,
            child: error == null
                ? null
                : Text(
                    error,
                    style: teks.bodySmall?.copyWith(
                      fontSize: 12,
                      color: AppColors.danger,
                    ),
                  ),
          ),
        ],
      );
    });
  }
}

/// Field nama (Q0): kartu TextField seperti field nominal, pesan error
/// panjang karakter muncul di bawahnya (wajib isi = tombol Lanjut mati).
class _Teks extends StatelessWidget {
  const _Teks({required this.controller, required this.pertanyaan});

  final KuisController controller;
  final KuisPertanyaan pertanyaan;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return Obx(() {
      final error = controller.errorTeks;
      final garis = error != null ? AppColors.danger : AppColors.border;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: garis,
                width: error != null ? 2 : 1,
              ),
            ),
            child: TextField(
              controller: controller.teksCtrl,
              onChanged: controller.ubahTeks,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.done,
              style: teks.bodyLarge,
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                hintText: 'Tulis namamu',
                hintStyle: TextStyle(color: AppColors.textDisabled),
              ),
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 4),
            Text(
              error,
              style: teks.bodySmall?.copyWith(
                fontSize: 12,
                color: AppColors.danger,
              ),
            ),
          ],
        ],
      );
    });
  }
}

class _Pilihan extends StatelessWidget {
  const _Pilihan({required this.controller, required this.pertanyaan});

  final KuisController controller;
  final KuisPertanyaan pertanyaan;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final warna = Theme.of(context).colorScheme;
    final ops = pertanyaan.opsiUntuk(controller.statusUser);

    return Obx(
      () => Column(
        children: [
          for (final opsi in ops) ...[
            GestureDetector(
              onTap: () => controller.pilihPilihan(opsi),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                // Tinggi 48 jadi batas bawah - opsi panjang melebar sendiri.
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: controller.pilihan.value == opsi
                        ? warna.primary
                        : AppColors.border,
                    width: controller.pilihan.value == opsi ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    _Radio(terpilih: controller.pilihan.value == opsi),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        opsi,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: teks.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.terpilih});

  final bool terpilih;

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: terpilih ? warna.primary : AppColors.surface,
        border: Border.all(
          color: terpilih ? warna.primary : AppColors.border,
          width: 2,
        ),
      ),
      child: terpilih
          ? const Center(
              child: SizedBox(
                width: 6,
                height: 6,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

class _Multi extends StatelessWidget {
  const _Multi({required this.controller, required this.pertanyaan});

  final KuisController controller;
  final KuisPertanyaan pertanyaan;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final opsi in pertanyaan.opsi)
            AppChip(
              label: opsi,
              variant: controller.multi.contains(opsi)
                  ? AppChipVariant.selected
                  : AppChipVariant.neutral,
              onTap: () => controller.toggleMulti(opsi),
            ),
        ],
      ),
    );
  }
}

class _Bawah extends StatelessWidget {
  const _Bawah({required this.controller});

  final KuisController controller;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Obx(
        () => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (controller.errorIsi.value != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  controller.errorIsi.value!,
                  textAlign: TextAlign.center,
                  style: teks.bodySmall?.copyWith(
                    fontSize: 12,
                    color: AppColors.danger,
                  ),
                ),
              ),
            AppButton(
              label: 'Lanjut',
              loading: controller.menyimpan.value,
              onPressed: controller.bisaLanjut ? controller.lanjut : null,
            ),
            if (controller.bolehLewati) ...[
              const SizedBox(height: 4),
              GestureDetector(
                onTap: controller.menyimpan.value ? null : controller.lewati,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    'Lewati (opsional)',
                    style: teks.bodySmall?.copyWith(fontSize: 12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
