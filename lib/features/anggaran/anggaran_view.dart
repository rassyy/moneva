import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/utils/formatter.dart';
import '../../core/utils/ikon_kategori.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_chip.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/status_pill.dart';
import '../home/ringkas_bulan.dart';
import 'anggaran_controller.dart';
import 'anggaran_model.dart';
import 'progress_anggaran.dart';

/// L12 Anggaran (DESIGN.md bagian 6 L12). Butir 1 top bar + chip periode,
/// 2 kartu ringkasan 3 kolom, 3 daftar kartu per kategori (progress bar 5.6 +
/// link "Ubah batas"), 4 urut lewat batas dulu. Bottom nav + tab aktif
/// ditangani ShellView. Empat state: skeleton / kosong / error / offline.
class AnggaranView extends GetView<AnggaranController> {
  const AnggaranView({super.key});

  @override
  Widget build(BuildContext context) {
    final connectivity = Get.find<ConnectivityController>();

    return Column(
      children: [
        PageHeader(
          judul: 'Anggaran',
          trailing: IconButton(
            onPressed: controller.bukaSheet,
            icon: const Icon(Icons.add, size: 24),
            tooltip: 'Tambah batas',
          ),
        ),
        Obx(
          () => connectivity.offline.value
              ? const OfflineStrip()
              : const SizedBox.shrink(),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppDimens.gutter, 12, AppDimens.gutter, 0),
            child: PageStateView(
              controller: controller,
              loading: (_) => const _SkeletonAnggaran(),
              kosong: (_) => _Kosong(controller: controller),
              error: (_) => ErrorStateView(onRetry: controller.muat),
              siap: (_) => _Isi(controller: controller),
            ),
          ),
        ),
      ],
    );
  }
}

/// State kosong (DESIGN L12 state): belum ada anggaran untuk periode aktif.
/// Varian belum kuis: "Tambah Batas" (utama, manual) + "Ikuti kuis"
/// (sekunder, L04) - dua-duanya boleh, user ga dikunci di kuis.
/// Varian sudah kuis (T22): "Pakai rencana kuis" (isi otomatis) + "Tambah
/// Batas" (manual), plus pratinjau saran alokasi per kategori.
class _Kosong extends StatelessWidget {
  const _Kosong({required this.controller});

  final AnggaranController controller;

  /// Tombol "Pakai rencana kuis" (T22): isi t_anggaran periode aktif dari
  /// hasil kuis lalu kasih toast. Muat ulang daftar ada di dalam helper.
  Future<void> _pakaiRencana() async {
    final terisi = await controller.pakaiRencanaKuis();
    Get.snackbar(
      'Rencana kuis',
      terisi > 0
          ? 'Anggaran dari rencana kuis sudah dipasang'
          : 'Belum ada alokasi dari kuis yang bisa dipasang',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(milliseconds: 2500),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Gerbang T22 ikut jawaban kuis, bukan profil K-Means - di emulator
    // profil kadang tak tersimpan walau kuis selesai, aksi tetap harus ada.
    final belumKuis = !controller.adaJawabanKuis;

    return Column(
      children: [
        Expanded(
          child: EmptyStateView(
            icon: Icons.savings_outlined,
            pesan: belumKuis
                ? 'Belum ada batas anggaran'
                : 'Anggaran bulan ini belum ada',
            sub: belumKuis
                ? 'Atur batas per kategori sendiri atau ikut kuis buat rekomendasinya.'
                : 'Tambah batas per kategori biar tahu sisa uangmu.',
            aksiLabel: belumKuis ? 'Tambah Batas' : 'Pakai rencana kuis',
            onAksi: belumKuis ? controller.bukaSheet : _pakaiRencana,
            aksiVariant: AppButtonVariant.primary,
            aksiLabel2: belumKuis ? 'Ikuti kuis' : 'Tambah Batas',
            onAksi2: belumKuis ? controller.keKuis : controller.bukaSheet,
          ),
        ),
        if (!belumKuis) _PratinjauSaran(controller: controller),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Text(
            belumKuis
                ? 'Atur sendiri atau ikuti kuis, dua-duanya boleh.'
                : 'Batas per kategori dipakai buat hitung sisa.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  color: belumKuis
                      ? Theme.of(context).colorScheme.primary
                      : AppColors.textSecondary,
                ),
          ),
        ),
      ],
    );
  }
}

/// Pratinjau saran alokasi kuis di varian sudah kuis - nama kategori kiri,
/// nominal kanan (12px sekunder). Tinggi dibatasi 180 biar ga meluber di
/// layar sempit; saran kosong cuma kasih satu teks kecil.
class _PratinjauSaran extends StatelessWidget {
  const _PratinjauSaran({required this.controller});

  final AnggaranController controller;

  @override
  Widget build(BuildContext context) {
    final saran = controller.saranKuis.entries.toList();
    final gaya = Theme.of(context).textTheme.bodySmall?.copyWith(
          fontSize: 12,
          color: AppColors.textSecondary,
        );

    if (saran.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text('Belum ada saran alokasi dari kuis.', style: gaya),
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 180),
      child: ListView.builder(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 8),
        itemCount: saran.length,
        itemBuilder: (context, i) {
          final entri = saran[i];
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    controller.namaKategori(entri.key),
                    style: gaya,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 12),
                Text(formatRupiah(entri.value), style: gaya),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// State loading: skeleton kartu ringkasan + kartu baris (DESIGN 5.14).
class _SkeletonAnggaran extends StatelessWidget {
  const _SkeletonAnggaran();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: const [
        SkeletonKartu(tinggi: 96),
        SizedBox(height: 12),
        SkeletonKartu(tinggi: 88),
        SizedBox(height: 12),
        SkeletonKartu(tinggi: 88),
        SizedBox(height: 12),
        SkeletonKartu(tinggi: 88),
      ],
    );
  }
}

/// Butir 1 + 2 + 3: chip periode, kartu ringkasan, daftar kartu kategori.
class _Isi extends StatelessWidget {
  const _Isi({required this.controller});

  final AnggaranController controller;

  @override
  Widget build(BuildContext context) {
    final ringkas = controller.ringkas;

    return ListView(
      key: const Key('daftar-anggaran'),
      padding: const EdgeInsets.only(bottom: 80),
      children: [
        _ChipPeriode(controller: controller),
        const SizedBox(height: AppDimens.gapBlock),
        _KartuRingkasan(ringkas: ringkas),
        const SizedBox(height: AppDimens.gapBlock),
        _InfoAmbang(controller: controller),
        const SizedBox(height: AppDimens.gapSection),
        for (final b in ringkas.baris) ...[
          _KartuKategori(controller: controller, baris: b),
          const SizedBox(height: AppDimens.gapItem),
        ],
      ],
    );
  }
}

/// Butir 1: chip periode "Oktober 2026", panah = bulan sebelum/sesudah.
class _ChipPeriode extends StatelessWidget {
  const _ChipPeriode({required this.controller});

  final AnggaranController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        IconButton(
          onPressed: () => controller.geserPeriode(-1),
          icon: const Icon(Icons.chevron_left, size: 24),
          tooltip: 'Bulan sebelumnya',
        ),
        AppChip(
          label: controller.labelPeriode,
          icon: Icons.calendar_today_outlined,
          variant: AppChipVariant.selected,
        ),
        IconButton(
          onPressed: () => controller.geserPeriode(1),
          icon: const Icon(Icons.chevron_right, size: 24),
          tooltip: 'Bulan berikutnya',
        ),
      ],
    );
  }
}

/// Butir 2: kartu ringkasan 3 kolom (Total / Terpakai / Sisa Saldo).
class _KartuRingkasan extends StatelessWidget {
  const _KartuRingkasan({required this.ringkas});

  final RingkasAnggaran ringkas;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (ringkas.lewat) ...[
            Align(
              alignment: Alignment.topRight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Melebihi batas',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.danger,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                child: _Kolom(
                  label: 'Total batas',
                  nilai: formatRupiah(ringkas.total),
                ),
              ),
              Container(
                width: 1,
                height: 32,
                color: AppColors.border,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Kolom(
                  label: 'Terpakai',
                  nilai: formatRupiah(ringkas.terpakai),
                ),
              ),
              Container(
                width: 1,
                height: 32,
                color: AppColors.border,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Kolom(
                  label: 'Sisa',
                  nilai: formatRupiah(ringkas.sisa),
                  warna: ringkas.lewat ? AppColors.danger : AppColors.success,
                  sub: ringkas.lewat ? 'lewat' : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Kolom extends StatelessWidget {
  const _Kolom({
    required this.label,
    required this.nilai,
    this.warna,
    this.sub,
  });

  final String label;
  final String nilai;
  final Color? warna;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: teks.bodySmall?.copyWith(
            fontSize: 11,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            nilai,
            style: teks.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 18,
              color: warna ?? AppColors.textPrimary,
            ),
          ),
        ),
        if (sub != null)
          Text(
            sub!,
            style: teks.bodySmall?.copyWith(
              fontSize: 11,
              color: warna,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }
}

/// Ambang postural dari t_profil_keuangan.skor_sensitivitas (PRD bagian 8).
class _InfoAmbang extends StatelessWidget {
  const _InfoAmbang({required this.controller});

  final AnggaranController controller;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final persen = (controller.ambang * 100).floor();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.warning_amber_rounded,
              size: 20,
              color: AppColors.warning,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ambang Batas Peringatan',
                  style: teks.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  controller.adaProfil
                      ? 'Ambang dari profilmu $persen%'
                      : 'Ambang bawaan $persen% (profil belum ada)',
                  style: teks.bodySmall?.copyWith(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Butir 3: kartu per kategori - ikon 40, nama 14/600, persen 12/700 kanan
/// atas, progress bar 5.6, "terpakai / batas" 12, link "Ubah batas" 12.
class _KartuKategori extends StatelessWidget {
  const _KartuKategori({required this.controller, required this.baris});

  final AnggaranController controller;
  final BarisAnggaran baris;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final warna = warnaDariHex(baris.warna);

    // Sorot "map ke kategori itu" (DESIGN L15 butir 2): kartu yang ditandai
    // AnggaranController.fokusKategoriId dapat latar + border primary,
    // sampai user tap baris lain (bukaSheet) atau pindah tab shell.
    return Obx(() {
      final fokus = controller.fokusKategoriId.value == baris.kategoriId;

      return AppCard(
        onTap: () => controller.bukaSheet(barisDipilih: baris),
        tonal: fokus,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: warna.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(ikonDariKey(baris.iconKey), size: 20, color: warna),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        baris.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: teks.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        teksPemakaianBaris(baris),
                        style: teks.bodySmall?.copyWith(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusPill(
                  label: '${baris.persen}%',
                  color: baris.lewat ? AppColors.danger : warna,
                ),
              ],
            ),
            const SizedBox(height: 12),
            ProgressAnggaran(rasio: baris.rasio, level: baris.level),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    baris.lewat
                        ? labelMelebihi(baris)
                        : 'Sisa ${formatRupiah(baris.sisa)}',
                    style: teks.bodySmall?.copyWith(
                      fontSize: 12,
                      color: baris.lewat ? AppColors.danger : AppColors.textSecondary,
                      fontWeight:
                          baris.lewat ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => controller.bukaSheet(barisDipilih: baris),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Text(
                      'Ubah batas',
                      style: teks.bodySmall?.copyWith(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }
}