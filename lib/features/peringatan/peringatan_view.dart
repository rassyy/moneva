import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/skeleton.dart';
import 'peringatan_controller.dart';
import 'peringatan_model.dart';

/// L15 Daftar Peringatan (DESIGN.md bagian 6 L15). Butir 1 top bar + "Tandai
/// semua dibaca", butir 2 daftar item 76 (ikon level 32, judul, subteks,
/// waktu, titik `info` kalau belum dibaca), butir 3 tanpa bottom nav,
/// butir 4 tombol "Abian" per item.
///
/// Empat state: skeleton / kosong / error / offline.
class PeringatanView extends GetView<PeringatanController> {
  const PeringatanView({super.key});

  @override
  Widget build(BuildContext context) {
    final connectivity = Get.find<ConnectivityController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Peringatan'),
        actions: [
          Obx(
            () => controller.adaBelumDibaca()
                ? TextButton(
                    key: const Key('tandai-semua-dibaca'),
                    onPressed: controller.tandaiSemuaDibaca,
                    child: Text(
                      'Tandai semua dibaca',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
      body: Column(
        children: [
          Obx(
            () => connectivity.offline.value
                ? const OfflineStrip()
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: PageStateView(
                controller: controller,
                loading: (_) => const _SkeletonPeringatan(),
                kosong: (_) => const _Kosong(),
                error: (_) => ErrorStateView(onRetry: controller.muat),
                siap: (_) => _Daftar(controller: controller),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// State kosong (DESIGN L15): ikon centang 64 `success` + kalimat + subteks.
class _Kosong extends StatelessWidget {
  const _Kosong();

  @override
  Widget build(BuildContext context) {
    return const EmptyStateView(
      icon: Icons.check_circle_outline,
      warnaIkon: AppColors.success,
      pesan: 'Belum ada peringatan',
      sub: 'Belum ada peringatan. Kerja bagus!',
    );
  }
}

/// State loading: skeleton baris (DESIGN 5.14).
class _SkeletonPeringatan extends StatelessWidget {
  const _SkeletonPeringatan();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: const [
        SkeletonKartu(tinggi: 76),
        SizedBox(height: 12),
        SkeletonKartu(tinggi: 76),
        SizedBox(height: 12),
        SkeletonKartu(tinggi: 76),
      ],
    );
  }
}

class _Daftar extends StatelessWidget {
  const _Daftar({required this.controller});

  final PeringatanController controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('daftar-peringatan'),
      padding: EdgeInsets.zero,
      children: [
        for (final b in controller.daftar) ...[
          _ItemPeringatan(controller: controller, baris: b),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

/// Butir 2: baris 76. Ikon level 32 (latar `warning` 15% / `danger` 15%),
/// judul 14/600 + subteks 12, waktu 12, titik `info` 8 kalau belum dibaca,
/// tombol "Abaikan" 12 `primary` (butir 4).
class _ItemPeringatan extends StatelessWidget {
  const _ItemPeringatan({required this.controller, required this.baris});

  final PeringatanController controller;
  final BarisPeringatan baris;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final warna = baris.bahaya ? AppColors.danger : AppColors.warning;

    return AppCard(
      onTap: () => controller.bukaItem(baris),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: warna.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              baris.bahaya
                  ? Icons.error_outline
                  : Icons.warning_amber_outlined,
              size: 18,
              color: warna,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        baris.judul,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: teks.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (!baris.sudahDibaca)
                      Container(
                        key: Key('titik-unread-${baris.id}'),
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(left: 8),
                        decoration: const BoxDecoration(
                          color: AppColors.info,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  baris.subteks,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: teks.bodySmall?.copyWith(fontSize: 12),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      waktuRelatif(baris.dibuatPada),
                      style: teks.bodySmall?.copyWith(fontSize: 12),
                    ),
                    const Spacer(),
                    // "Abaikan" (butir 4) - GestureDetector supaya bukan area
                    // tap kartu: klik "Abaikan" tidak membuka L12.
                    GestureDetector(
                      key: Key('abaikan-${baris.id}'),
                      onTap: () => controller.abaikan(baris),
                      child: Text(
                        'Abaikan',
                        style: teks.bodySmall?.copyWith(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
