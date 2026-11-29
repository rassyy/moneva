import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/utils/formatter.dart';
import '../../core/widgets/app_chip.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/skeleton.dart';
import 'baris_transaksi.dart';
import 'riwayat_controller.dart';

/// L10 Riwayat (DESIGN.md bagian 6 L10): search, chip filter
/// semua/masuk/keluar + kategori, daftar per hari (header lengket + total),
/// 4 state, tap baris -> L11.
class RiwayatView extends GetView<RiwayatController> {
  const RiwayatView({super.key});

  @override
  Widget build(BuildContext context) {
    final connectivity = Get.find<ConnectivityController>();

    return Column(
      children: [
        PageHeader(
          judul: 'Riwayat',
          trailing: IconButton(
            onPressed: () => _bukaFilterKategori(context),
            icon: const Icon(Icons.tune, size: 24),
            tooltip: 'Filter kategori',
          ),
        ),
        Obx(
          () => connectivity.offline.value
              ? const OfflineStrip()
              : const SizedBox.shrink(),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppDimens.gutter, 16, AppDimens.gutter, 0),
          child: _BarisCari(controller: controller),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppDimens.gutter, 12, AppDimens.gutter, 0),
          child: _ChipFilter(controller: controller),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppDimens.gutter, 8, AppDimens.gutter, 0),
            child: PageStateView(
              controller: controller,
              loading: (_) => const SkeletonList(jumlah: 6),
              kosong: (_) => EmptyStateView(
                icon: Icons.receipt_long_outlined,
                pesan: 'Belum ada transaksi',
                sub: 'Catat pengeluaran pertama biar riwayatmu keisi.',
                aksiLabel: 'Tambah',
                onAksi: () =>
                    Get.toNamed<dynamic>(AppRoutes.tambahTransaksi),
              ),
              error: (_) => ErrorStateView(onRetry: controller.muat),
              siap: (_) => _DaftarHari(controller: controller),
            ),
          ),
        ),
      ],
    );
  }

  /// Sheet pilih kategori (DESIGN 5.12) - grup bawaan lalu kategori kamu.
  Future<void> _bukaFilterKategori(BuildContext context) async {
    final teks = Theme.of(context).textTheme;
    final dipilih = await showModalBottomSheet<int?>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final style = Theme.of(ctx).textTheme;
        final bawaan = controller.daftarKategori
            .where((k) => (k['is_bawaan'] as num?) == 1)
            .toList();
        final kustom = controller.daftarKategori
            .where((k) => (k['is_bawaan'] as num?) != 1)
            .toList();

        Widget baris(String label, int? id) {
          final aktif = controller.kategoriFilter.value == id;
          return ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(label, style: style.bodyMedium),
            trailing: aktif
                ? Icon(
                    Icons.check,
                    size: 20,
                    color: Theme.of(ctx).colorScheme.primary,
                  )
                : null,
            onTap: () => Navigator.of(ctx).pop(id),
          );
        }

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text('Filter Kategori', style: teks.titleMedium),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).maybePop(),
                      icon: const Icon(Icons.close, size: 24),
                      tooltip: 'Tutup',
                    ),
                  ],
                ),
                baris('Semua kategori', -1),
                for (final k in bawaan)
                  baris(k['nama']! as String, (k['id'] as num?)?.toInt()),
                if (kustom.isNotEmpty) ...[
                  Text(
                    'Kategori kamu',
                    style: style.bodySmall?.copyWith(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  for (final k in kustom)
                    baris(k['nama']! as String, (k['id'] as num?)?.toInt()),
                ],
              ],
            ),
          ),
        );
      },
    );

    if (dipilih == null) return; // ditutup tanpa pilihan
    controller.pilihKategoriFilter(dipilih == -1 ? null : dipilih);
  }
}

/// Search bar (48, radius 12, latar surface, ikon kiri) - DESIGN L10 butir 2.
class _BarisCari extends StatelessWidget {
  const _BarisCari({required this.controller});

  final RiwayatController controller;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
      ),
      child: Row(
        children: [
          const Icon(Icons.search, size: 20, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              key: const Key('field-cari'),
              controller: controller.cari,
              onChanged: controller.ubahKata,
              style: teks.bodyMedium,
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                counterText: '',
                hintText: 'Cari transaksi...',
                hintStyle: teks.bodyMedium?.copyWith(
                  color: AppColors.textDisabled,
                ),
              ),
            ),
          ),
          Obx(() {
            if (controller.kata.value.isEmpty) return const SizedBox.shrink();
            return IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              onPressed: () {
                controller.cari.clear();
                controller.ubahKata('');
              },
              icon: const Icon(Icons.close, size: 18),
              tooltip: 'Bersihkan',
            );
          }),
        ],
      ),
    );
  }
}

/// Chip filter: jenis + kategori + tanggal + dompet (DESIGN L10 butir 3).
/// Filter berbeda bersifat multi-select: aktif bersamaan, bukan saling ganti.
class _ChipFilter extends StatelessWidget {
  const _ChipFilter({required this.controller});

  final RiwayatController controller;

  Future<void> _bukaFilterDompet(BuildContext context) async {
    final dipilih = await showModalBottomSheet<int?>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text('Filter Dompet', style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 4),
            _barisDompet(ctx, 'Semua dompet', null),
            for (final dompet in controller.daftarDompet)
              _barisDompet(
                ctx,
                dompet['nama']! as String,
                (dompet['id'] as num?)?.toInt(),
              ),
          ],
        ),
      ),
    );
    if (dipilih == null) return;
    controller.pilihDompetFilter(dipilih == -1 ? null : dipilih);
  }

  Widget _barisDompet(BuildContext context, String label, int? id) {
    final aktif = controller.dompetFilter.value == id;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: aktif
          ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
          : null,
      onTap: () => Navigator.of(context).pop(id ?? -1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Obx(() {
      Widget segmen(String nilai, String label) {
        final aktif = controller.jenisFilter.value == nilai;
        return Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => controller.ubahJenis(nilai),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: aktif ? AppColors.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                boxShadow: aktif ? AppShadows.ambientSm : null,
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: aktif ? FontWeight.w700 : FontWeight.w500,
                  color: aktif ? scheme.primary : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        );
      }

      final idKategori = controller.kategoriFilter.value;
      final idDompet = controller.dompetFilter.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
            ),
            child: Row(
              children: [
                segmen('semua', 'Semua'),
                segmen('masuk', 'Masuk'),
                segmen('keluar', 'Keluar'),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                AppChip(
                  label: idKategori == null
                      ? 'Semua kategori'
                      : controller.namaKategori(idKategori),
                  variant: idKategori == null
                      ? AppChipVariant.neutral
                      : AppChipVariant.selected,
                  icon: idKategori == null ? Icons.tune : null,
                  kecil: true,
                  onTap: () => controller.pilihKategoriFilter(null),
                ),
                AppChip(
                  label: 'Hari ini',
                  variant: controller.hariIniFilter.value
                      ? AppChipVariant.selected
                      : AppChipVariant.neutral,
                  icon: Icons.today_outlined,
                  kecil: true,
                  onTap: controller.toggleHariIni,
                ),
                AppChip(
                  key: const Key('chip-dompet'),
                  label: idDompet == null
                      ? 'Semua dompet'
                      : controller.namaDompet(idDompet),
                  variant: idDompet == null
                      ? AppChipVariant.neutral
                      : AppChipVariant.selected,
                  icon: idDompet == null
                      ? Icons.account_balance_wallet_outlined
                      : null,
                  kecil: true,
                  onTap: () => _bukaFilterDompet(context),
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
}

/// Daftar per hari: header lengket (SliverPersistentHeader pinned) + baris
/// transaksi; total net hari itu di kanan label grup (L10 butir 6).
class _DaftarHari extends StatelessWidget {
  const _DaftarHari({required this.controller});

  final RiwayatController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.kosongKarenaFilter) {
        return EmptyStateView(
          icon: Icons.filter_alt_off_outlined,
          pesan: 'Tidak ada transaksi yang cocok',
          sub: 'Coba ubah kata kunci atau filternya.',
          aksiLabel: 'Hapus filter',
          onAksi: controller.bersihkanFilter,
        );
      }

      final grup = controller.kelompok;

      return CustomScrollView(
        key: const Key('daftar-riwayat'),
        slivers: [
          for (final g in grup) ...[
            SliverPersistentHeader(
              pinned: true,
              delegate: _DelegateGrup(label: g.label, total: g.total),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.border.withValues(alpha: 0.7),
                    ),
                    boxShadow: AppShadows.ambientSm,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (var i = 0; i < g.baris.length; i++) ...[
                        BarisTransaksi(
                          baris: g.baris[i],
                          grouped: true,
                          onTap: () =>
                              controller.bukaDetail(g.baris[i]['id']! as int),
                        ),
                        if (i < g.baris.length - 1)
                          Divider(
                            height: 1,
                            indent: AppDimens.dividerIndent + 12,
                            color: AppColors.border.withValues(alpha: 0.6),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
          // Padding bawah 80 (ketentuan layar utama) biar ga ketutup nav.
          const SliverToBoxAdapter(child: SizedBox(height: 80)),
        ],
      );
    });
  }
}

class _DelegateGrup extends SliverPersistentHeaderDelegate {
  const _DelegateGrup({required this.label, required this.total});

  final String label;
  final double total;

  @override
  double get minExtent => 32;

  @override
  double get maxExtent => 32;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final teks = Theme.of(context).textTheme;
    final positif = total >= 0;
    final tanda = positif ? '+' : '-';

    return Container(
      color: AppColors.background,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: teks.bodySmall?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            '$tanda${formatRupiah(total.abs())}',
            style: teks.bodySmall?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: positif ? AppColors.success : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _DelegateGrup old) =>
      old.label != label || old.total != total;
}
