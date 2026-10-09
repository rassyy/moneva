import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/state/page_state_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/utils/formatter.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/konfirmasi_dialog.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/pastel_icon.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/status_pill.dart';
import 'hutang_controller.dart';
import 'hutang_model.dart';

/// L16 Hutang Piutang (DESIGN.md bagian 6 L16). Stack screen tanpa bottom nav.
/// Butir 2 segmented control Harus Terima / Harus Bayar, butir 3 kartu
/// ringkasan total + "{n} belum lunas", butir 4 daftar baris 76 dengan chip
/// jatuh tempo + aksi "Tandai lunas".
/// Empat state: skeleton / kosong / error / offline.
class HutangView extends GetView<HutangController> {
  const HutangView({super.key});

  @override
  Widget build(BuildContext context) {
    final connectivity = Get.find<ConnectivityController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hutang Piutang'),
        actions: [
          IconButton(
            key: const Key('tombol-tambah-hutang'),
            onPressed: controller.bukaSheet,
            icon: const Icon(Icons.add, size: 24),
            tooltip: 'Tambah Hutang Piutang',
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
          // Segmented control (butir 2) SELALU tampil - termasuk saat kosong
          // dan error, soalnya itu satu-satunya cara pindah tab saat tabel
          // belum ada isinya.
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.gutter,
              16,
              AppDimens.gutter,
              0,
            ),
            child: Obx(
              // status dipakai supaya widget ikut rebuild saat muat ulang.
              () => _Segmented(
                controller: controller,
                aktif: controller.status.value != PageStatus.loading,
              ),
            ),
          ),
          Expanded(
            child: PageStateView(
              controller: controller,
              loading: (_) => const _SkeletonHutang(),
              kosong: (_) => _Kosong(controller: controller),
              error: (_) => ErrorStateView(onRetry: controller.muat),
              siap: (_) => _Isi(controller: controller),
            ),
          ),
        ],
      ),
    );
  }
}

/// State kosong (DESIGN L16): ilustrasi + kalimat + subteks + tombol "Tambah".
/// Bedanya per tab: "Harus terima" kosong != "Harus bayar" kosong.
class _Kosong extends StatelessWidget {
  const _Kosong({required this.controller});

  final HutangController controller;

  @override
  Widget build(BuildContext context) {
    final terima = controller.tabTerima;

    return EmptyStateView(
      icon: terima
          ? Icons.call_received_outlined
          : Icons.call_made_outlined,
      pesan: terima ? 'Belum ada piutang' : 'Belum ada hutang',
      sub: terima
          ? 'Catat biar ga lupa. Kalau dipinang orang, masuk di sini.'
          : 'Catat biar ga lupa. Kalau kamu yang pinjam, masuk di sini.',
      aksiLabel: 'Tambah',
      onAksi: controller.bukaSheet,
    );
  }
}

/// State loading: skeleton kartu ringkasan + 3 baris (DESIGN 5.14).
class _SkeletonHutang extends StatelessWidget {
  const _SkeletonHutang();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: const [
        SkeletonKartu(tinggi: 88),
        SizedBox(height: 16),
        SkeletonKartu(tinggi: 76),
        SizedBox(height: 12),
        SkeletonKartu(tinggi: 76),
        SizedBox(height: 12),
        SkeletonKartu(tinggi: 76),
      ],
    );
  }
}

class _Isi extends StatelessWidget {
  const _Isi({required this.controller});

  final HutangController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: ListView(
        key: const Key('daftar-hutang'),
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          _KartuRingkasan(controller: controller),
          const SizedBox(height: 16),
          if (controller.daftar.isNotEmpty)
            for (final b in controller.daftar) ...[
              _BarisHutang(controller: controller, baris: b),
              const SizedBox(height: 12),
            ]
          else
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                controller.tabTerima
                    ? 'Semua piutang sudah lunas.'
                    : 'Semua hutang sudah lunas.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          if (controller.riwayatLunas.isNotEmpty) ...[
            const SizedBox(height: 4),
            _RiwayatLunas(controller: controller),
          ],
        ],
      ),
    );
  }
}

/// Butir 2: segmented control "Harus Terima" | "Harus Bayar".
/// [aktif] false hanya saat masih loading - tab harus bisa diganti juga di
/// state kosong (itu satu-satunya cara lihat tab yang ada isinya).
class _Segmented extends StatelessWidget {
  const _Segmented({required this.controller, required this.aktif});

  final HutangController controller;
  final bool aktif;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final arah = controller.arahAktif;

    Widget segmen(String nilai, String label) {
      final terpilih = arah == nilai;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: aktif ? () => controller.pilihArah(nilai) : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 36,
            decoration: BoxDecoration(
              color: terpilih ? AppColors.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              boxShadow: terpilih ? AppShadows.ambientSm : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: terpilih ? FontWeight.w700 : FontWeight.w500,
                    color: terpilih ? scheme.primary : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      key: const Key('segmen-arah'),
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          segmen(arahPiutang, 'Harus Terima'),
          segmen(arahHutang, 'Harus Bayar'),
        ],
      ),
    );
  }
}

/// Butir 3: kartu ringkasan "Total Rp 130.000" (28/700) + "{n} belum lunas".
/// Chip riwayat lunas muncul kalau ada yang sudah dibayar (butir 4).
class _KartuRingkasan extends StatelessWidget {
  const _KartuRingkasan({required this.controller});

  final HutangController controller;

  @override
  Widget build(BuildContext context) {
    final ringkas = controller.ringkas;

    return AppCard(
      tonal: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total ${controller.labelTabAktif.toLowerCase()}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              StatusPill(
                label: '${ringkas.belumLunas} belum lunas',
                color: AppColors.warning,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            formatRupiah(ringkas.totalSisa),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              fontFamily: 'Plus Jakarta Sans',
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.lightbulb_outline, size: 14, color: AppColors.warning),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  controller.tabTerima
                      ? 'Piutang teman tidak mengurangi saldo dompet utama hingga ditandai lunas.'
                      : 'Hutang ke pihak lain perlu dilunasi sebelum jatuh tempo.',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
          if (ringkas.sudahLunas > 0) ...[
            const SizedBox(height: 10),
            StatusPill(
              key: const Key('chip-sudah-lunas'),
              label: '${ringkas.sudahLunas} sudah lunas',
              icon: Icons.check_circle_outline,
              color: AppColors.success,
            ),
          ],
        ],
      ),
    );
  }
}

/// Chip riwayat lunas: daftar singkat yang sudah dibayar, dengan aksi buka lagi
/// (status kembali 'berjalan') dan hapus.
class _RiwayatLunas extends StatelessWidget {
  const _RiwayatLunas({required this.controller});

  final HutangController controller;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Sudah lunas', style: teks.labelSmall),
        const SizedBox(height: 8),
        for (final b in controller.riwayatLunas) ...[
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  size: 18,
                  color: AppColors.success,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        b.namaPihak,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: teks.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        // Riwayat: nominal + chip jatuh tempo (kalau ada tanggal).
                        '${formatRupiah(b.nominal)}'
                        '${b.tanggalJatuhTempo == null ? '' : ' · ${b.chipJatuhTempo().label}'}',
                        maxLines: 1,
                        style: teks.bodySmall?.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Text(
                  'Buka lagi',
                  style: teks.bodySmall?.copyWith(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
            onTap: () => _konfirmasiBukaLagi(context, controller, b),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Future<void> _konfirmasiBukaLagi(
    BuildContext context,
    HutangController controller,
    BarisHutang baris,
  ) async {
    final ya = await konfirmasiDialog(
      context,
      judul: 'Buka lagi jadi belum lunas?',
      isi: '${baris.namaPihak} masuk lagi ke daftar yang belum lunas.',
      labelAksi: 'Buka Lagi',
    );
    if (ya) await controller.bukaLagi(baris.id);
  }
}

/// Butir 4: baris 76 - nama 14/600 - subteks (sisa / tanggal) - nominal
/// 14/700 kanan atas - chip jatuh tempo + "Tandai lunas" di bawah.
class _BarisHutang extends StatelessWidget {
  const _BarisHutang({required this.controller, required this.baris});

  final HutangController controller;
  final BarisHutang baris;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final chip = baris.chipJatuhTempo();
    final warna = baris.adalahPiutang ? AppColors.success : AppColors.danger;

    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () => controller.bukaSheet(barisDipilih: baris),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PastelIcon(
                icon: baris.adalahPiutang
                    ? Icons.call_received
                    : Icons.call_made,
                color: warna,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      baris.namaPihak,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: teks.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      baris.sisa == baris.nominal
                          ? 'Belum ada yang dibayar'
                          : 'Sisa ${formatRupiah(baris.sisa)} dari ${formatRupiah(baris.nominal)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: teks.bodySmall?.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatRupiah(baris.nominal),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: warna,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Flexible(child: _ChipTempo(chip: chip)),
              const Spacer(),
              InkWell(
                key: Key('tandai-lunas-${baris.id}'),
                onTap: () => _konfirmasiLunas(context, controller, baris),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check, size: 12, color: AppColors.success),
                      SizedBox(width: 4),
                      Text(
                        'Tandai lunas',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Dialog konfirmasi tandai lunas (DESIGN L16 butir 4): item hilang dari
  /// daftar berjalan, chip muncul di kartu riwayat, toast muncul.
  Future<void> _konfirmasiLunas(
    BuildContext context,
    HutangController controller,
    BarisHutang baris,
  ) async {
    final ya = await konfirmasiDialog(
      context,
      judul: 'Tandai sudah lunas?',
      isi: '${baris.namaPihak} - ${formatRupiah(baris.sisa)} sudah lunas? '
          'Baris ini pindah ke riwayat.',
      labelAksi: 'Tandai Lunas',
    );
    if (!ya) return;

    final ok = await controller.tandaiLunas(baris.id);
    if (!ok || !context.mounted) return;

    Get.snackbar(
      'Ditandai lunas',
      '${baris.namaPihak} dipindah ke riwayat.',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(milliseconds: 2500),
    );
  }
}

/// Chip jatuh tempo (DESIGN L16 butir 4): normal netral, <=3 hari `warning`
/// 15%, lewat `danger` 15%.
class _ChipTempo extends StatelessWidget {
  const _ChipTempo({required this.chip});

  final ChipJatuhTempo chip;

  @override
  Widget build(BuildContext context) {
    late final Color warna;
    late final Color tulis;
    switch (chip.tone) {
      case ChipNada.netral:
        warna = AppColors.border;
        tulis = AppColors.textSecondary;
      case ChipNada.warning:
        warna = AppColors.warning;
        tulis = AppColors.warning;
      case ChipNada.danger:
        warna = AppColors.danger;
        tulis = AppColors.danger;
    }

    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: warna == AppColors.border
            ? warna
            : warna.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        chip.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 12,
              color: tulis,
              fontWeight: chip.tone == ChipNada.netral
                  ? FontWeight.w400
                  : FontWeight.w600,
            ),
      ),
    );
  }
}
