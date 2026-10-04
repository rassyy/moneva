import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatter.dart';
import '../../core/utils/ikon_kategori.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_chip.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/skeleton.dart';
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
            icon: const Icon(Icons.delete_outline, size: 24),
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
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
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
    final teks = Theme.of(context).textTheme;
    final baris = controller.baris!;
    final masuk = baris['jenis'] == 'masuk';
    final nominal = ((baris['nominal'] as num?) ?? 0).toInt();
    final tanggal = (baris['tanggal'] as String?) ?? '';

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        // Kartu nominal besar (L11 butir 2).
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                masuk ? 'Masuk' : 'Keluar',
                style: teks.bodySmall?.copyWith(fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                formatRupiah(nominal),
                style: teks.displaySmall?.copyWith(
                  color: masuk ? AppColors.success : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                jamDari(tanggal).isEmpty
                    ? tanggalPendek(tanggal)
                    : '${tanggalPendek(tanggal)} · ${jamDari(tanggal)}',
                style: teks.bodySmall?.copyWith(fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Daftar properti (L11 butir 3).
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const _Label('Kategori'),
                  const Spacer(),
                  AppChip(
                    label: controller.namaKategori,
                    variant: AppChipVariant.category,
                    warna: warnaDariHex(controller.warnaKategori),
                    icon: ikonDariKey(controller.iconKategori ?? ''),
                  ),
                ],
              ),
              if (controller.otomatis) ...[
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    controller.confidence == null
                        ? 'dianalisis otomatis'
                        : 'dianalisis otomatis (${(controller.confidence! * 100).round()}%)',
                    style: teks.bodySmall?.copyWith(fontSize: 11),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 12),
              _BarisNilai(label: 'Deskripsi', nilai: controller.deskripsi),
              const SizedBox(height: 12),
              _BarisNilai(label: 'Tanggal', nilai: tanggalPendek(tanggal)),
              const SizedBox(height: 12),
              _BarisNilai(label: 'Dompet', nilai: controller.namaDompet),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppButton(label: 'Edit Transaksi', onPressed: controller.edit),
        const SizedBox(height: 8),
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

class _Label extends StatelessWidget {
  const _Label(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Text(
      teks,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: AppColors.textSecondary,
      ),
    );
  }
}

class _BarisNilai extends StatelessWidget {
  const _BarisNilai({required this.label, required this.nilai});

  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 96, child: _Label(label)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            nilai,
            textAlign: TextAlign.right,
            style: teks.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
