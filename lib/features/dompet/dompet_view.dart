import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/utils/formatter.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/pastel_icon.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/status_pill.dart';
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
              padding: const EdgeInsets.fromLTRB(
                AppDimens.gutter,
                16,
                AppDimens.gutter,
                16,
              ),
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
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      key: const Key('daftar-dompet'),
      padding: const EdgeInsets.only(bottom: 40),
      children: [
        _KartuRingkasan(ringkas: ringkas),
        const SizedBox(height: 12),
        // Banner info Dompet Utama
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFDBEAFE)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline, size: 20, color: Color(0xFF3B82F6)),
              const SizedBox(width: 10),
              Expanded(
                child: RichText(
                  text: const TextSpan(
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.3,
                    ),
                    children: [
                      TextSpan(
                        text: 'Dompet Utama ',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      TextSpan(
                        text:
                            'digunakan sebagai sumber dana otomatis saat mencatat pengeluaran harian cepat.',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'DAFTAR DOMPET & REKENING',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                '${ringkas.jumlah} dompet',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        for (final b in ringkas.baris) ...[
          _BarisDompet(controller: controller, baris: b),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 4),
        // Tombol Tambah Sumber Dana Baru
        InkWell(
          onTap: controller.bukaSheet,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: scheme.primary.withValues(alpha: 0.3),
              ),
              color: scheme.primary.withValues(alpha: 0.04),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add, size: 20, color: scheme.primary),
                const SizedBox(width: 6),
                Text(
                  'Tambah Sumber Dana Baru',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Butir 2: "Total semua dompet" 12 + angka 28/700 + pill & indikator aktif.
class _KartuRingkasan extends StatelessWidget {
  const _KartuRingkasan({required this.ringkas});

  final RingkasDompet ringkas;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      tonal: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total semua dompet',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              StatusPill(
                label: '${ringkas.jumlah} dompet',
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            formatRupiah(ringkas.totalSaldo),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              fontFamily: 'Plus Jakarta Sans',
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppColors.success,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${ringkas.jumlah} dompet aktif',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Butir 3: baris dompet tinggi 72 - pastel icon 40x40 + nama 14/600 + badge "Aktif"
/// + saldo 14/700 di kanan + chevron 20.
class _BarisDompet extends StatelessWidget {
  const _BarisDompet({required this.controller, required this.baris});

  final DompetController controller;
  final BarisDompet baris;

  IconData _ambilIkon(String nama) {
    final n = nama.toLowerCase();
    if (n.contains('bank') ||
        n.contains('bca') ||
        n.contains('bri') ||
        n.contains('bni') ||
        n.contains('mandiri') ||
        n.contains('jago') ||
        n.contains('cimb')) {
      return Icons.account_balance;
    }
    if (n.contains('gopay') ||
        n.contains('ovo') ||
        n.contains('dana') ||
        n.contains('shopeepay') ||
        n.contains('linkaja') ||
        n.contains('wallet') ||
        n.contains('e-wallet')) {
      return Icons.account_balance_wallet;
    }
    if (n.contains('tunai') || n.contains('cash') || n.contains('dompet')) {
      return Icons.payments;
    }
    return Icons.account_balance_wallet;
  }

  Color _ambilWarna(String nama) {
    final n = nama.toLowerCase();
    if (n.contains('bank') ||
        n.contains('bca') ||
        n.contains('bri') ||
        n.contains('bni') ||
        n.contains('mandiri') ||
        n.contains('jago') ||
        n.contains('cimb')) {
      return const Color(0xFF3B82F6);
    }
    if (n.contains('gopay') ||
        n.contains('ovo') ||
        n.contains('dana') ||
        n.contains('shopeepay') ||
        n.contains('linkaja') ||
        n.contains('wallet') ||
        n.contains('e-wallet')) {
      return const Color(0xFF8B5CF6);
    }
    if (n.contains('tunai') || n.contains('cash') || n.contains('dompet')) {
      return const Color(0xFFF59E0B);
    }
    return const Color(0xFF14B8A6);
  }

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final negatif = baris.saldo < 0;
    final warna = _ambilWarna(baris.nama);
    final ikon = _ambilIkon(baris.nama);

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      onTap: () => controller.bukaSheet(barisDipilih: baris),
      child: Row(
        children: [
          PastelIcon(
            icon: ikon,
            color: warna,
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
                Row(
                  children: [
                    if (baris.isDefault) ...[
                      const StatusPill(
                        label: 'Aktif',
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: Text(
                        baris.isDefault
                            ? 'Sumber dana utama'
                            : 'Saldo awal ${formatRupiah(baris.saldoAwal)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: teks.bodySmall?.copyWith(fontSize: 12),
                      ),
                    ),
                  ],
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
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${baris.jumlahTransaksi} transaksi',
                style: teks.bodySmall?.copyWith(fontSize: 11),
              ),
            ],
          ),
          const SizedBox(width: 6),
          const Icon(
            Icons.chevron_right,
            size: 20,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}
