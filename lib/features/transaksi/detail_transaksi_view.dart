import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/utils/formatter.dart';
import '../../core/utils/ikon_kategori.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/pastel_icon.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/status_pill.dart';
import '../home/ringkas_bulan.dart';
import 'detail_transaksi_controller.dart';

/// L11 Detail / Edit / Hapus Transaksi (DESIGN.md bagian 6 L11):
/// kartu nominal besar, daftar properti, Edit -> L09 mode update,
/// Hapus -> dialog konfirmasi (bukan snackbar langsung) -> balik ke L10.
class DetailTransaksiView extends GetView<DetailController> {
  const DetailTransaksiView({super.key});

  @override
  Widget build(BuildContext context) {
    final connectivity = Get.find<ConnectivityController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Transaksi'),
        actions: [
          IconButton(
            onPressed: () => _konfirmasiHapus(context),
            icon: const Icon(
              Icons.delete_outline,
              size: 22,
              color: AppColors.danger,
            ),
            tooltip: 'Hapus',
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
                24,
              ),
              child: PageStateView(
                controller: controller,
                loading: (_) => const _SkeletonDetail(),
                kosong: (_) => EmptyStateView(
                  icon: Icons.receipt_long_outlined,
                  pesan: 'Transaksi tidak ditemukan',
                  sub: 'Baris ini mungkin udah dihapus.',
                  aksiLabel: 'Kembali',
                  onAksi: Get.back,
                ),
                error: (_) => ErrorStateView(onRetry: controller.muat),
                siap: (_) => _Isi(controller: controller),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Dialog hapus (5.13): judul 16/600, isi 14 secondary, Batal + Hapus.
  Future<void> _konfirmasiHapus(BuildContext context) async {
    if (await _dialogHapus(context) == true) await controller.hapus();
  }
}

/// Konfirmasi hapus dipakai ikon sampah (top bar) + tombol Hapus (isi).
Future<bool?> _dialogHapus(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) {
      final teks = Theme.of(ctx).textTheme;
      return Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hapus transaksi ini?', style: teks.titleMedium),
                const SizedBox(height: 8),
                Text(
                  'Tindakan tidak bisa dibatalkan.',
                  style: teks.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text('Batal'),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.danger,
                      ),
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text('Hapus'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _SkeletonDetail extends StatelessWidget {
  const _SkeletonDetail();

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: const [
        SkeletonKartu(tinggi: 96),
        SizedBox(height: 12),
        SkeletonRow(),
        SizedBox(height: 12),
        SkeletonRow(),
        SizedBox(height: 16),
        SkeletonBox(tinggi: 52, radius: 12),
      ],
    );
  }
}

class _Isi extends StatelessWidget {
  const _Isi({required this.controller});

  final DetailController controller;

  @override
  Widget build(BuildContext context) {
    final baris = controller.baris!;
    final masuk = baris['jenis'] == 'masuk';
    final nominal = ((baris['nominal'] as num?) ?? 0).toInt();
    final tanggal = (baris['tanggal'] as String?) ?? '';
    final warnaJenis = masuk ? AppColors.success : AppColors.danger;

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        // Kartu nominal besar (L11 butir 2) - hero tonal card.
        AppCard(
          tonal: true,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            children: [
              StatusPill(
                label: masuk ? 'Masuk' : 'Keluar',
                icon: masuk ? Icons.south_west : Icons.north_east,
                color: warnaJenis,
              ),
              const SizedBox(height: 12),
              Text(
                formatRupiah(nominal),
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Plus Jakarta Sans',
                  color: warnaJenis,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 13,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    jamDari(tanggal).isEmpty
                        ? tanggalPendek(tanggal)
                        : '${tanggalPendek(tanggal)} · ${jamDari(tanggal)} WIB',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              StatusPill(
                label: 'Tersinkron dengan ${controller.namaDompet}',
                icon: Icons.check_circle_outline,
                color: AppColors.success,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Daftar properti (L11 butir 3)
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              // Kategori
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    PastelIcon(
                      icon: ikonDariKey(controller.iconKategori ?? ''),
                      color: warnaDariHex(controller.warnaKategori),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Kategori',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            controller.namaKategori,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (controller.otomatis) ...[
                            const SizedBox(height: 4),
                            Text(
                              controller.confidence == null
                                  ? 'dianalisis otomatis'
                                  : 'dianalisis otomatis (${(controller.confidence! * 100).round()}%)',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF0D9488),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(
                indent: 56,
                height: 1,
                color: AppColors.border,
              ),

              // Deskripsi
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    const PastelIcon(
                      icon: Icons.notes_outlined,
                      color: Color(0xFF6366F1),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Deskripsi',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            controller.deskripsi.isEmpty
                                ? '-'
                                : controller.deskripsi,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(
                indent: 56,
                height: 1,
                color: AppColors.border,
              ),

              // Tanggal
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    const PastelIcon(
                      icon: Icons.calendar_today_outlined,
                      color: Color(0xFF3B82F6),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Waktu Transaksi',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tanggalPendek(tanggal),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(
                indent: 56,
                height: 1,
                color: AppColors.border,
              ),

              // Dompet
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    const PastelIcon(
                      icon: Icons.account_balance_wallet_outlined,
                      color: Color(0xFF14B8A6),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Sumber Dana',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            controller.namaDompet,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        AppButton(
          label: 'Edit Transaksi',
          onPressed: controller.edit,
        ),
        const SizedBox(height: 10),
        AppButton(
          label: 'Hapus',
          variant: AppButtonVariant.danger,
          onPressed: () async {
            if (await _dialogHapus(context) == true) await controller.hapus();
          },
        ),
      ],
    );
  }
}
