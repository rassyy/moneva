import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatter.dart';
import '../../core/utils/ikon_kategori.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_chip.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/skeleton.dart';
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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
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
class _Kosong extends StatelessWidget {
  const _Kosong({required this.controller});

  final AnggaranController controller;

  @override
  Widget build(BuildContext context) {
    final belumKuis = !controller.adaProfil;

    return Column(
      children: [
        Expanded(
          child: EmptyStateView(
            icon: Icons.savings_outlined,
            pesan: belumKuis
                ? 'Belum ada batas anggaran'
                : 'Anggaran bulan ini belum ada',
            sub: belumKuis
                ? 'Ikuti kuis dulu, nanti batasnya ikut gaya hidupmu.'
                : 'Tambah batas per kategori biar tahu sisa uangmu.',
            aksiLabel: belumKuis ? 'Ikuti kuis' : 'Tambah Batas',
            onAksi: belumKuis ? controller.keKuis : controller.bukaSheet,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Text(
belumKuis
                ? 'Atau atur sendiri batasnya per kategori.'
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
        const SizedBox(height: 12),
        _KartuRingkasan(ringkas: ringkas),
        const SizedBox(height: 4),
        _InfoAmbang(controller: controller),
        const SizedBox(height: 12),
        for (final b in ringkas.baris) ...[
          _KartuKategori(controller: controller, baris: b),
          const SizedBox(height: 12),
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

/// Butir 2: kartu ringkasan Total / Terpakai / Sisa.
/// Sisa negatif -> angka danger + teks "lewat".
class _KartuRingkasan extends StatelessWidget {
  const _KartuRingkasan({required this.ringkas});

  final RingkasAnggaran ringkas;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Total batas', style: teks.bodySmall?.copyWith(fontSize: 12)),
          const SizedBox(height: 4),
          Text(formatRupiah(ringkas.total), style: teks.titleLarge),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Kolom(
                  label: 'Terpakai',
                  nilai: formatRupiah(ringkas.terpakai),
                ),
              ),
              Expanded(
                child: _Kolom(
                  label: 'Sisa',
                  nilai: formatRupiah(ringkas.sisa),
                  warna: ringkas.lewat ? AppColors.danger : null,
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
        Text(label, style: teks.bodySmall?.copyWith(fontSize: 12)),
        const SizedBox(height: 2),
        Text(
          nilai,
          style: teks.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: warna,
          ),
        ),
        if (sub != null)
          Text(
            sub!,
            style: teks.bodySmall?.copyWith(
              fontSize: 12,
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

    return Row(
      children: [
        const Icon(
          Icons.shield_outlined,
          size: 14,
          color: AppColors.textSecondary,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            controller.adaProfil
                ? 'Ambang dari profilmu $persen%'
                : 'Ambang bawaan $persen% (profil belum ada)',
            style: teks.bodySmall?.copyWith(fontSize: 12),
          ),
        ),
      ],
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

    return AppCard(
      onTap: () => controller.bukaSheet(barisDipilih: baris),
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
                child: Icon(ikonDariKey(baris.iconKey), size: 24, color: warna),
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
                      style: teks.bodySmall?.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${baris.persen}%',
                style: teks.bodySmall?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: baris.lewat ? AppColors.danger : AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ProgressAnggaran(rasio: baris.rasio, level: baris.level),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  baris.lewat
                      ? labelMelebihi(baris)
                      : 'Sisa ${formatRupiah(baris.sisa)}',
                  style: teks.bodySmall?.copyWith(
                    fontSize: 12,
                    color: baris.lewat ? AppColors.danger : null,
                    fontWeight:
                        baris.lewat ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              Text(
                'Ubah batas',
                style: teks.bodySmall?.copyWith(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}