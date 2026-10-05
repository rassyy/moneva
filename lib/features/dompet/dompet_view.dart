import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatter.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_chip.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/skeleton.dart';
import 'dompet_controller.dart';
import 'dompet_model.dart';

/// L14 Kelola Dompet (DESIGN.md bagian 6 L14). Stack screen (ada affordance
/// back, tanpa bottom nav). Butir 2 kartu ringkasan "Total semua dompet",
/// butir 3 daftar dompet dengan badge "Aktif" di baris default.
/// Empat state: skeleton / kosong / error / offline.
class DompetView extends GetView<DompetController> {
  const DompetView({super.key});

  @override
  Widget build(BuildContext context) {
    final connectivity = Get.find<ConnectivityController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Dompet'),
        actions: [
          IconButton(
            key: const Key('tombol-tambah-dompet'),
            onPressed: controller.bukaSheet,
            icon: const Icon(Icons.add, size: 24),
            tooltip: 'Tambah Dompet',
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
                loading: (_) => const _SkeletonDompet(),
                kosong: (_) => _Kosong(controller: controller),
                error: (_) => ErrorStateView(onRetry: controller.muat),
                siap: (_) => _Isi(controller: controller),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// State kosong: tanpa sesi user (belum login). Tombol aksi tetap ada -
/// "Buat Dompet Utama" (DESIGN L14: Dompet Utama selalu ada).
class _Kosong extends StatelessWidget {
  const _Kosong({required this.controller});

  final DompetController controller;

  @override
  Widget build(BuildContext context) {
    return EmptyStateView(
      icon: Icons.account_balance_wallet_outlined,
      pesan: 'Belum ada dompet',
      sub: 'Bikin Dompet Utama dulu buat mulai catat transaksi.',
      aksiLabel: 'Buat Dompet Utama',
      onAksi: controller.bukaSheet,
    );
  }
}

/// State loading: skeleton kartu ringkasan + 3 baris (DESIGN 5.14).
class _SkeletonDompet extends StatelessWidget {
  const _SkeletonDompet();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: const [
        SkeletonKartu(tinggi: 88),
        SizedBox(height: 16),
        SkeletonKartu(tinggi: 68),
        SizedBox(height: 12),
        SkeletonKartu(tinggi: 68),
        SizedBox(height: 12),
        SkeletonKartu(tinggi: 68),
      ],
    );
  }
}

/// Butir 2 + 3: kartu ringkasan + daftar dompet.
class _Isi extends StatelessWidget {
  const _Isi({required this.controller});

  final DompetController controller;

  @override
  Widget build(BuildContext context) {
    final ringkas = controller.ringkas;

    return ListView(
      key: const Key('daftar-dompet'),
      padding: EdgeInsets.zero,
      children: [
        _KartuRingkasan(ringkas: ringkas),
        const SizedBox(height: 16),
        for (final b in ringkas.baris) ...[
          _BarisDompet(controller: controller, baris: b),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

/// Butir 2: "Total semua dompet" 12 + angka 20/700.
class _KartuRingkasan extends StatelessWidget {
  const _KartuRingkasan({required this.ringkas});

  final RingkasDompet ringkas;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return AppCard(
      tonal: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total semua dompet',
                  style: teks.bodySmall?.copyWith(fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  formatRupiah(ringkas.totalSaldo),
                  style: teks.titleLarge,
                ),
                const SizedBox(height: 2),
                Text(
                  '${ringkas.jumlah} dompet aktif',
                  style: teks.bodySmall?.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.savings_outlined,
            size: 24,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

/// Butir 3: baris dompet tinggi 68 - ikon 24 + nama 14/600 + badge "Aktif"
/// (default) + saldo 14/700 di kanan.
class _BarisDompet extends StatelessWidget {
  const _BarisDompet({required this.controller, required this.baris});

  final DompetController controller;
  final BarisDompet baris;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;
    final negatif = baris.saldo < 0;

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      onTap: () => controller.bukaSheet(barisDipilih: baris),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.account_balance_wallet_outlined,
              size: 24,
              color: scheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  baris.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: teks.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                if (baris.isDefault)
                  const AppChip(label: 'Aktif', kecil: true)
                else
                  Text(
                    'Saldo awal ${formatRupiah(baris.saldoAwal)}',
                    maxLines: 1,
                    style: teks.bodySmall?.copyWith(fontSize: 12),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                formatRupiah(baris.saldo),
                style: teks.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: negatif ? AppColors.danger : AppColors.textPrimary,
                ),
              ),
              Text(
                '${baris.jumlahTransaksi} transaksi',
                style: teks.bodySmall?.copyWith(fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
