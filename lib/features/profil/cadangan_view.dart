// L13b Cadangan Data (T20) - ekspor ke share sheet + impor dari file user.
//
// Urutan layar:
//   1. kartu "Simpan cadangan"  -> tombol kirim file ke share sheet (Downloads)
//   2. kartu "Pulihkan data"    -> file picker -> pratinjau -> mode impor
//   3. pesan peringatan wajib (kartu task T20): file memuat data keuangan +
//      hash kata sandi.
//
// Empat state: loading skeleton / kosong (belum ada akun) / error + coba
// lagi / offline strip. Prioritas render error > offline > loading.

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/backup/cadangan_format.dart';
import '../../core/backup/cadangan_service.dart';
import '../../core/connectivity/connectivity_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/konfirmasi_dialog.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/skeleton.dart';
import 'cadangan_controller.dart';

/// Peringatan isi file (PRD bagian 11 + kartu task T20) - sengaja hardcoded
/// karena harus selalu tampil di 3 bahasa sama artinya.
const String peringatanIsiFile =
    'File ini memuat data keuangan dan hash kata sandi. Simpan baik-baik, '
    'jangan dibagikan ke sembarang orang.';

class CadanganView extends GetView<CadanganController> {
  const CadanganView({super.key});

  @override
  Widget build(BuildContext context) {
    final connectivity = Get.find<ConnectivityController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Cadangan Data')),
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
                loading: (_) => const _SkeletonCadangan(),
                kosong: (_) => EmptyStateView(
                  icon: Icons.cloud_off_outlined,
                  pesan: 'Belum ada akun aktif',
                  sub: 'Masuk dulu sebelum membuat atau memulihkan cadangan.',
                  aksiLabel: 'Ke Login',
                  onAksi: controller.keLogin,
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
}

class _SkeletonCadangan extends StatelessWidget {
  const _SkeletonCadangan();

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: const [
        SkeletonKartu(tinggi: 220),
        SizedBox(height: 16),
        SkeletonKartu(tinggi: 176),
      ],
    );
  }
}

class _Isi extends StatelessWidget {
  const _Isi({required this.controller});

  final CadanganController controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('isi-cadangan'),
      children: [
        _KartuEkspor(controller: controller),
        const SizedBox(height: 16),
        _KartuImpor(controller: controller),
        const SizedBox(height: 16),
        Obx(
          () => controller.pesan.value == null
              ? const SizedBox.shrink()
              : _PesanTeks(teks: controller.pesan.value!),
        ),
      ],
    );
  }
}

/// Kartu ekspor + peringatan isi file (wajib tampil sebelum tombol ditekan).
class _KartuEkspor extends StatelessWidget {
  const _KartuEkspor({required this.controller});

  final CadanganController controller;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.upload_file_outlined,
                size: 24,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 12),
              Text('Simpan cadangan', style: teks.titleMedium),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Semua data akun, transaksi, anggaran, dompet, kategori, hutang '
            'piutang, kuis dan peringatan disatukan jadi satu file JSON.',
            style: teks.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.warning_amber_outlined,
                  size: 20,
                  color: AppColors.warning,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    peringatanIsiFile,
                    key: const Key('peringatan-isi-file'),
                    style: teks.bodySmall?.copyWith(
                      fontSize: 12,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Obx(
            () => AppButton(
              key: const Key('tombol-ekspor-cadangan'),
              label: 'Simpan ke Downloads',
              icon: Icons.ios_share,
              loading: controller.sibuk.value,
              onPressed: controller.sibuk.value ? null : controller.ekspor,
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuImpor extends StatelessWidget {
  const _KartuImpor({required this.controller});

  final CadanganController controller;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.download_outlined,
                size: 24,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 12),
              Text('Pulihkan data', style: teks.titleMedium),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Pilih file cadangan, lihat isinya dulu, lalu pilih Ganti (data '
            'lama dihapus) atau Gabung (id lama tidak ditimpa).',
            style: teks.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Obx(
            () => AppButton(
              key: const Key('tombol-impor-cadangan'),
              label: 'Pilih file JSON',
              variant: AppButtonVariant.outline,
              icon: Icons.folder_open_outlined,
              loading: controller.sibuk.value,
              onPressed: controller.sibuk.value ? null : () => _alur(context),
            ),
          ),
        ],
      ),
    );
  }

  /// Alur impor: pilih file -> pesan galat ATAU pratinjau -> pilih mode ->
  /// (Ganti = konfirmasi jumlah data hilang) -> terapkan -> hasil.
  Future<void> _alur(BuildContext context) async {
    final hasil = await controller.ambilFile();

    if (!context.mounted) return;
    if (!hasil.valid || hasil.isi == null) {
      final galat = hasil.galat ?? 'File tidak bisa dibaca.';
      // Pilihan dibatalkan user = bukan error, cukup pesan biasa.
      if (galat == 'Pemilihan file dibatalkan.') {
        controller.pesan.value = galat;
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (ctx) => _DialogGalat(galat: galat),
      );
      return;
    }

    final mode = await _pratinjau(context, hasil.isi!);
    if (mode == null || !context.mounted) return;

    if (mode == ModeImpor.ganti) {
      final hilang = await controller.hitungYangHilang();
      if (!context.mounted) return;
      final ya = await konfirmasiDialog(
        context,
        judul: 'Ganti semua data di HP?',
        isi: 'Data lama yang akan hilang: ${ringkasHitung(hilang)}. '
            'Semuanya diganti dengan isi file cadangan. Tindakan ini tidak '
            'bisa dibatalkan.',
        labelAksi: 'Ganti Data',
        bahaya: true,
      );
      if (!ya || !context.mounted) return;
    }

    final impor = await controller.jalankanImpor(mode);
    if (!context.mounted) return;
    await _hasil(context, impor);
  }

  /// Pratinjau isi file + pilihan mode (Ganti / Gabung / Batal).
  Future<ModeImpor?> _pratinjau(
    BuildContext context,
    IsiCadangan isi,
  ) {
    final hitung = hitungTabel(isi);

    return showDialog<ModeImpor>(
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
                  Text('Isi file cadangan', style: teks.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    '${isi.total} baris dari 9 tabel',
                    key: const Key('pratinjau-total'),
                    style: teks.bodySmall?.copyWith(fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  for (final nama in tabelCadangan)
                    if ((hitung[nama] ?? 0) > 0)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                namaTabel[nama]!,
                                style: teks.bodyMedium,
                              ),
                            ),
                            Text(
                              '${hitung[nama]}',
                              key: Key('pratinjau-$nama'),
                              style: teks.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('Batal'),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: TextButton(
                          key: const Key('tombol-mode-gabung'),
                          onPressed: () =>
                              Navigator.of(ctx).pop(ModeImpor.gabung),
                          child: const Text('Gabung'),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: TextButton(
                          key: const Key('tombol-mode-ganti'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.danger,
                          ),
                          onPressed: () =>
                              Navigator.of(ctx).pop(ModeImpor.ganti),
                          child: const Text('Ganti'),
                        ),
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

  /// Dialog hasil impor + aksi muat ulang (data sudah berganti total).
  Future<void> _hasil(BuildContext context, HasilImpor? impor) async {
    final teks = Theme.of(context).textTheme;

    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  impor == null ? 'Impor gagal' : 'Impor selesai',
                  style: teks.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  impor == null
                      ? (controller.pesan.value ??
                            'Data lama tetap seperti semula.')
                      : 'Masuk ${impor.totalMasuk} baris, dilewati '
                          '${impor.totalDilewati} baris.',
                  style: teks.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Tutup'),
                    ),
                    if (impor != null) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: TextButton(
                          key: const Key('tombol-muat-ulang'),
                          onPressed: () => Navigator.of(ctx).pop(true),
                          child: const Text('Muat ulang data'),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (impor != null && context.mounted) {
      await controller.setelahImpor();
    }
  }
}

class _DialogGalat extends StatelessWidget {
  const _DialogGalat({required this.galat});

  final String galat;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 24,
                    color: AppColors.danger,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text('File tidak bisa dipakai', style: teks.titleMedium)),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                galat,
                key: const Key('pesan-galat-impor'),
                style: teks.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Tutup'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PesanTeks extends StatelessWidget {
  const _PesanTeks({required this.teks});

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        teks,
        key: const Key('pesan-status-cadangan'),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12),
      ),
    );
  }
}
