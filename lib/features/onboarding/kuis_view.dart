import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/skeleton.dart';
import 'kuis_controller.dart';
import 'kuis_pertanyaan.dart';

/// L04 Kuis Onboarding (DESIGN.md bagian 6 L4):
/// top bar ← + judul tengah, bar progres pill nomor/13 tersemat atas,
/// visual anchor topik per soal, satu soal per layar dengan transisi halus,
/// tipe A nominal (+ quick-fill) / B pilihan / C multi-select / T teks (Q0),
/// tombol Lanjut menempel bawah.
class KuisView extends GetView<KuisController> {
  const KuisView({super.key});

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final offline = Get.find<ConnectivityController>().offline;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        title: Text(
          'Kuis Keuangan',
          style: teks.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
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
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: SkeletonBox(tinggi: 8, radius: 999)),
              SizedBox(width: 12),
              SkeletonBox(tinggi: 24, lebar: 64, radius: 999),
            ],
          ),
          SizedBox(height: 24),
          Row(
            children: [
              SkeletonBox(tinggi: 40, lebar: 40, radius: 12),
              SizedBox(width: 10),
              SkeletonBox(tinggi: 14, lebar: 100, radius: 6),
            ],
          ),
          SizedBox(height: 16),
          SkeletonBox(tinggi: 24, lebar: 260, radius: 6),
          SizedBox(height: 10),
          SkeletonBox(tinggi: 14, lebar: 200, radius: 6),
          SizedBox(height: 24),
          SkeletonKartu(tinggi: 88),
          SizedBox(height: 12),
          SkeletonKartu(tinggi: 56),
          SizedBox(height: 10),
          SkeletonKartu(tinggi: 56),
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
    final warna = Theme.of(context).colorScheme;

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

      final meta = _metaTopik(p.kode, warna.primary);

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
        // Ketuk di luar field = blur -> format titik ribuan.
        child: Listener(
          onPointerDown: (_) {
            if (controller.fokusNominal.hasFocus) {
              controller.fokusNominal.unfocus();
            }
          },
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: _Progres(controller: controller),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, anim) {
                        final geser = controller.arahMaju ? 0.06 : -0.06;
                        return FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: Offset(geser, 0),
                              end: Offset.zero,
                            ).animate(anim),
                            child: child,
                          ),
                        );
                      },
                      child: Column(
                        key: ValueKey(p.kode),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _HeaderTopik(meta: meta),
                          const SizedBox(height: 14),
                          Text(
                            p.teksUntuk(controller.statusUser),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: teks.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              height: 1.28,
                            ),
                          ),
                          if (p.helper != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              p.helper!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: teks.bodyMedium?.copyWith(
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ],
                          const SizedBox(height: 22),
                          _Jawaban(controller: controller, pertanyaan: p),
                        ],
                      ),
                    ),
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

class _MetaTopik {
  const _MetaTopik({
    required this.label,
    required this.icon,
    required this.warna,
  });

  final String label;
  final IconData icon;
  final Color warna;
}

_MetaTopik _metaTopik(String kode, Color primary) {
  switch (kode) {
    case 'Q0':
      return _MetaTopik(
        label: 'KENALAN DULU',
        icon: Icons.waving_hand_rounded,
        warna: primary,
      );
    case 'Q1':
      return const _MetaTopik(
        label: 'PEMASUKAN',
        icon: Icons.account_balance_wallet_rounded,
        warna: AppColors.success,
      );
    case 'Q2':
    case 'Q3':
      return const _MetaTopik(
        label: 'TEMPAT TINGGAL',
        icon: Icons.home_rounded,
        warna: AppColors.kos,
      );
    case 'Q4':
      return const _MetaTopik(
        label: 'TRANSPORTASI',
        icon: Icons.directions_bus_rounded,
        warna: AppColors.transportasi,
      );
    case 'Q5':
    case 'Q6':
      return const _MetaTopik(
        label: 'LANGGANAN RUTIN',
        icon: Icons.subscriptions_rounded,
        warna: AppColors.hiburan,
      );
    case 'Q7':
      return const _MetaTopik(
        label: 'MAKAN HARIAN',
        icon: Icons.restaurant_rounded,
        warna: AppColors.makanan,
      );
    case 'Q8':
    case 'Q9':
      return const _MetaTopik(
        label: 'BELANJA ONLINE',
        icon: Icons.shopping_bag_rounded,
        warna: AppColors.belanjaOnline,
      );
    case 'Q10':
      return _MetaTopik(
        label: 'PRIORITAS KEUANGAN',
        icon: Icons.flag_rounded,
        warna: primary,
      );
    case 'Q11':
      return const _MetaTopik(
        label: 'TARGET TABUNGAN',
        icon: Icons.savings_rounded,
        warna: AppColors.success,
      );
    case 'Q12':
      return const _MetaTopik(
        label: 'RENCANA BESAR',
        icon: Icons.auto_awesome_rounded,
        warna: AppColors.kuliah,
      );
    default:
      return _MetaTopik(
        label: 'KUIS KEUANGAN',
        icon: Icons.quiz_outlined,
        warna: primary,
      );
  }
}

class _HeaderTopik extends StatelessWidget {
  const _HeaderTopik({required this.meta});

  final _MetaTopik meta;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: meta.warna.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Icon(meta.icon, size: 20, color: meta.warna),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            meta.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: teks.labelSmall?.copyWith(
              color: meta.warna,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
            ),
          ),
        ),
      ],
    );
  }
}

class _Progres extends StatelessWidget {
  const _Progres({required this.controller});

  final KuisController controller;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final warna = Theme.of(context).colorScheme;

    return Row(
      children: [
        Expanded(
          child: Container(
            height: 8,
            decoration: BoxDecoration(
              color: AppColors.border.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Obx(
              () => AnimatedFractionallySizedBox(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                alignment: Alignment.centerLeft,
                widthFactor: controller.progres,
                heightFactor: 1,
                child: Container(
                  decoration: BoxDecoration(
                    color: warna.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Obx(
          () => Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: warna.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${controller.nomor} dari ${kuisSemua.length}',
              style: teks.labelSmall?.copyWith(
                color: warna.primary,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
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

class _PresetNominal {
  const _PresetNominal(this.label, this.nilai);

  final String label;
  final int nilai;
}

List<_PresetNominal> _presetUntuk(String kode) {
  switch (kode) {
    case 'Q1':
      return const [
        _PresetNominal('Rp 1 jt', 1000000),
        _PresetNominal('Rp 2 jt', 2000000),
        _PresetNominal('Rp 3 jt', 3000000),
        _PresetNominal('Rp 5 jt', 5000000),
      ];
    case 'Q3':
      return const [
        _PresetNominal('Rp 500 rb', 500000),
        _PresetNominal('Rp 800 rb', 800000),
        _PresetNominal('Rp 1,2 jt', 1200000),
        _PresetNominal('Rp 1,5 jt', 1500000),
      ];
    case 'Q4':
      return const [
        _PresetNominal('Rp 25 rb', 25000),
        _PresetNominal('Rp 50 rb', 50000),
        _PresetNominal('Rp 100 rb', 100000),
        _PresetNominal('Rp 150 rb', 150000),
      ];
    case 'Q6':
      return const [
        _PresetNominal('Rp 50 rb', 50000),
        _PresetNominal('Rp 100 rb', 100000),
        _PresetNominal('Rp 200 rb', 200000),
        _PresetNominal('Rp 300 rb', 300000),
      ];
    case 'Q7':
      return const [
        _PresetNominal('Rp 25 rb', 25000),
        _PresetNominal('Rp 40 rb', 40000),
        _PresetNominal('Rp 60 rb', 60000),
        _PresetNominal('Rp 100 rb', 100000),
      ];
    case 'Q9':
      return const [
        _PresetNominal('Rp 50 rb', 50000),
        _PresetNominal('Rp 100 rb', 100000),
        _PresetNominal('Rp 250 rb', 250000),
        _PresetNominal('Rp 500 rb', 500000),
      ];
    case 'Q11':
      return const [
        _PresetNominal('Rp 0', 0),
        _PresetNominal('Rp 200 rb', 200000),
        _PresetNominal('Rp 500 rb', 500000),
        _PresetNominal('Rp 1 jt', 1000000),
      ];
    default:
      return const [];
  }
}

class _Nominal extends StatelessWidget {
  const _Nominal({required this.controller, required this.pertanyaan});

  final KuisController controller;
  final KuisPertanyaan pertanyaan;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final warna = Theme.of(context).colorScheme;
    final presets = _presetUntuk(pertanyaan.kode);

    return Obx(() {
      final error = controller.errorNominal;
      final fokus = controller.isNominalFokus.value;
      final aktifNilai =
          controller.nominalCtrl.text.trim().isEmpty ? null : controller.nilaiNominal;

      final Color garis;
      if (error != null) {
        garis = AppColors.danger;
      } else if (fokus) {
        garis = warna.primary;
      } else {
        garis = AppColors.border.withValues(alpha: 0.85);
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () =>
                FocusScope.of(context).requestFocus(controller.fokusNominal),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              // Tinggi 88 jadi batas bawah - teks besar tetap lega (T23).
              constraints: const BoxConstraints(minHeight: 88),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: garis,
                  width: (error != null || fokus) ? 1.8 : 1,
                ),
                boxShadow: fokus && error == null
                    ? AppShadows.tonal(warna.primary)
                    : AppShadows.ambientSm,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: warna.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Rp',
                      style: teks.titleSmall?.copyWith(
                        color: warna.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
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
                            color: AppColors.textPrimary,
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
          const SizedBox(height: 6),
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
                      fontWeight: FontWeight.w500,
                    ),
                  ),
          ),
          if (presets.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Pilih cepat',
              style: teks.labelSmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final preset in presets)
                  _ChipPreset(
                    label: preset.label,
                    terpilih: aktifNilai == preset.nilai.toDouble(),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      controller.pilihPresetNominal(preset.nilai);
                    },
                  ),
              ],
            ),
          ],
        ],
      );
    });
  }
}

class _ChipPreset extends StatelessWidget {
  const _ChipPreset({
    required this.label,
    required this.terpilih,
    required this.onTap,
  });

  final String label;
  final bool terpilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final warna = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: terpilih
              ? warna.primary.withValues(alpha: 0.12)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: terpilih
                ? warna.primary
                : AppColors.border.withValues(alpha: 0.85),
            width: terpilih ? 1.4 : 1,
          ),
        ),
        child: Text(
          label,
          style: teks.bodySmall?.copyWith(
            fontSize: 12,
            color: terpilih ? warna.primary : AppColors.textPrimary,
            fontWeight: terpilih ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

/// Field nama (Q0): kartu TextField fokus-reaktif dengan ikon profil,
/// pesan error panjang karakter muncul di bawahnya.
class _Teks extends StatelessWidget {
  const _Teks({required this.controller, required this.pertanyaan});

  final KuisController controller;
  final KuisPertanyaan pertanyaan;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final warna = Theme.of(context).colorScheme;

    return Obx(() {
      final error = controller.errorTeks;
      final fokus = controller.isTeksFokus.value;
      final panjang = controller.teksCtrl.text.trim().length;

      final Color garis;
      if (error != null) {
        garis = AppColors.danger;
      } else if (fokus) {
        garis = warna.primary;
      } else {
        garis = AppColors.border.withValues(alpha: 0.85);
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: garis,
                width: (error != null || fokus) ? 1.8 : 1,
              ),
              boxShadow: fokus && error == null
                  ? AppShadows.tonal(warna.primary)
                  : AppShadows.ambientSm,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.person_outline_rounded,
                  size: 20,
                  color: fokus ? warna.primary : AppColors.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: controller.teksCtrl,
                    focusNode: controller.fokusTeks,
                    onChanged: controller.ubahTeks,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.done,
                    style: teks.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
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
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: error != null
                    ? Text(
                        error,
                        style: teks.bodySmall?.copyWith(
                          fontSize: 12,
                          color: AppColors.danger,
                          fontWeight: FontWeight.w500,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              if (panjang > 0)
                Text(
                  '$panjang/30',
                  style: teks.bodySmall?.copyWith(
                    fontSize: 11,
                    color: panjang > 30
                        ? AppColors.danger
                        : AppColors.textSecondary,
                  ),
                ),
            ],
          ),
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

    return Obx(() {
      final pilihanAktif = controller.pilihan.value;
      return Column(
        children: [
          for (final opsi in ops) ...[
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                controller.pilihPilihan(opsi);
              },
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                constraints: const BoxConstraints(minHeight: 56),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: pilihanAktif == opsi
                      ? warna.primary.withValues(alpha: 0.08)
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: pilihanAktif == opsi
                        ? warna.primary
                        : AppColors.border.withValues(alpha: 0.8),
                    width: pilihanAktif == opsi ? 1.6 : 1,
                  ),
                  boxShadow: pilihanAktif == opsi
                      ? AppShadows.tonal(warna.primary)
                      : AppShadows.ambientSm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        opsi,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: teks.bodyMedium?.copyWith(
                          fontWeight: pilihanAktif == opsi
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    _CekPilihan(terpilih: pilihanAktif == opsi),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      );
    });
  }
}

class _CekPilihan extends StatelessWidget {
  const _CekPilihan({required this.terpilih});

  final bool terpilih;

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: terpilih ? warna.primary : Colors.transparent,
        border: Border.all(
          color: terpilih ? warna.primary : AppColors.border,
          width: 1.8,
        ),
      ),
      child: terpilih
          ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
          : null,
    );
  }
}

IconData _ikonOpsiMulti(String opsi) {
  switch (opsi) {
    case 'Streaming':
      return Icons.live_tv_rounded;
    case 'Paket data atau WiFi':
      return Icons.wifi_rounded;
    case 'Cloud storage':
      return Icons.cloud_outlined;
    case 'Cicilan HP atau laptop':
      return Icons.devices_rounded;
    case 'Ga ada':
      return Icons.block_rounded;
    default:
      return Icons.more_horiz_rounded;
  }
}

class _Multi extends StatelessWidget {
  const _Multi({required this.controller, required this.pertanyaan});

  final KuisController controller;
  final KuisPertanyaan pertanyaan;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final warna = Theme.of(context).colorScheme;

    return Obx(() {
      final aktif = controller.multi.toSet();
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final opsi in pertanyaan.opsi)
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                controller.toggleMulti(opsi);
              },
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: aktif.contains(opsi)
                      ? warna.primary.withValues(alpha: 0.1)
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: aktif.contains(opsi)
                        ? warna.primary
                        : AppColors.border.withValues(alpha: 0.85),
                    width: aktif.contains(opsi) ? 1.5 : 1,
                  ),
                  boxShadow: aktif.contains(opsi)
                      ? AppShadows.tonal(warna.primary)
                      : AppShadows.ambientSm,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      aktif.contains(opsi)
                          ? Icons.check_circle_rounded
                          : _ikonOpsiMulti(opsi),
                      size: 17,
                      color: aktif.contains(opsi)
                          ? warna.primary
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        opsi,
                        style: teks.bodyMedium?.copyWith(
                          fontSize: 13,
                          color: aktif.contains(opsi)
                              ? warna.primary
                              : AppColors.textPrimary,
                          fontWeight: aktif.contains(opsi)
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    });
  }
}

class _Bawah extends StatelessWidget {
  const _Bawah({required this.controller});

  final KuisController controller;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.border.withValues(alpha: 0.6)),
        ),
        boxShadow: AppShadows.navShadow,
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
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
              const SizedBox(height: 6),
              GestureDetector(
                onTap: controller.menyimpan.value ? null : controller.lewati,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Text(
                    'Lewati (opsional)',
                    style: teks.bodySmall?.copyWith(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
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
