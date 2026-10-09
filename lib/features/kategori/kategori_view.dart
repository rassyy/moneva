import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/utils/ikon_kategori.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/konfirmasi_dialog.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/pastel_icon.dart';
import '../../core/widgets/skeleton.dart';
import '../home/ringkas_bulan.dart' show warnaDariHex;
import 'kategori_controller.dart';
import 'kategori_model.dart';

/// L18 Kelola Kategori (DESIGN.md bagian 6 L18). Stack screen tanpa bottom nav.
/// Grup "Kategori bawaan" (9 baris, no hapus) + grup "Kategori kamu"
/// (baris + chip kata kunci + hapus) + counter "n dari 20 kategori kustom".
///
/// Empat state: skeleton / kosong / error / offline.
class KategoriView extends GetView<KategoriController> {
  const KategoriView({super.key});

  @override
  Widget build(BuildContext context) {
    final connectivity = Get.find<ConnectivityController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Kategori'),
        actions: [
          // Ikon + ikut berubah kalau daftar custom berubah (batas 20).
          Obx(() {
            controller.revisi.value;
            final boleh = controller.bolehTambah;
            return IconButton(
              key: const Key('tombol-tambah-kategori'),
              onPressed: boleh ? controller.bukaSheet : null,
              icon: const Icon(Icons.add, size: 24),
              tooltip: 'Tambah Kategori',
            );
          }),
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
                loading: (_) => const _SkeletonKategori(),
                kosong: (_) => EmptyStateView(
                  icon: Icons.category_outlined,
                  pesan: 'Belum ada kategori',
                  sub: 'Masuk dulu buat kelola kategori transaksi kamu.',
                  aksiLabel: 'Ke Login',
                  onAksi: () => Get.offAllNamed('/login'),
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

/// State loading: skeleton 2 grup + 6 baris (DESIGN 5.14).
class _SkeletonKategori extends StatelessWidget {
  const _SkeletonKategori();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: const [
        SkeletonBox(lebar: 120, tinggi: 12, radius: 4),
        SizedBox(height: 12),
        SkeletonKartu(tinggi: 64),
        SizedBox(height: 12),
        SkeletonKartu(tinggi: 64),
        SizedBox(height: 12),
        SkeletonBox(lebar: 120, tinggi: 12, radius: 4),
        SizedBox(height: 12),
        SkeletonKartu(tinggi: 64),
      ],
    );
  }
}

/// Dua grup + counter (DESIGN L18 butir 2, 3, 5).
class _Isi extends StatelessWidget {
  const _Isi({required this.controller});

  final KategoriController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final teks = theme.textTheme;
    final daftar = controller.daftar;

    return ListView(
      key: const Key('daftar-kategori'),
      padding: const EdgeInsets.only(bottom: 40),
      children: [
        // Grup 1: Kategori bawaan
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8),
          child: Text(
            'Kategori bawaan',
            style: teks.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        for (final b in daftar.bawaan) ...[
          _BarisKategoriBawaan(controller: controller, baris: b),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 4),
        Text(
          'Kategori bawaan tidak bisa dihapus karena dipakai label analisis otomatis.',
          style: teks.bodySmall?.copyWith(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 24),

        // Grup 2: Kategori kamu + counter
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  'Kategori kamu',
                  style: teks.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Text(
                daftar.counter,
                style: teks.bodySmall?.copyWith(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        if (daftar.custom.isEmpty)
          _KosongCustom(controller: controller)
        else
          for (final c in daftar.custom) ...[
            _BarisKategoriCustom(controller: controller, baris: c),
            const SizedBox(height: 10),
          ],
        if (daftar.batasTercapai) ...[
          const SizedBox(height: 4),
          Text(
            'Batas $maksKategoriKustom kategori kustom tercapai',
            key: const Key('teks-batas-kategori'),
            style: teks.bodySmall?.copyWith(
              fontSize: 12,
              color: AppColors.textDisabled,
            ),
          ),
        ],
      ],
    );
  }
}

/// State kosong grup custom: ilustrasi + kalimat + tombol aksi (DESIGN 7).
class _KosongCustom extends StatelessWidget {
  const _KosongCustom({required this.controller});

  final KategoriController controller;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.auto_awesome_outlined,
            size: 32,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 12),
          Text('Belum ada kategori kamu', style: teks.titleSmall),
          const SizedBox(height: 4),
          Text(
            'Bikin kategori sendiri plus kata kunci, biar MONEVA ikut aturanmu.',
            style: teks.bodySmall?.copyWith(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            key: const Key('tombol-tambah-kategori-kosong'),
            onTap: controller.bolehTambah ? controller.bukaSheet : null,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Tambah kategori',
                  style: teks.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: controller.bolehTambah
                        ? Theme.of(context).colorScheme.primary
                        : AppColors.textDisabled,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, size: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Baris kategori bawaan (tinggi 64): pastel icon 40x40 + nama 14/600 +
/// toggle mata.
class _BarisKategoriBawaan extends StatelessWidget {
  const _BarisKategoriBawaan({required this.controller, required this.baris});

  final KategoriController controller;
  final BarisKategori baris;

  @override
  Widget build(BuildContext context) {
    return _Baris(
      baris: baris,
      subJudul: const Text(
        'Bawaan Sistem',
        style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
      ),
      onTap: null,
      trailing: IconButton(
        key: Key('toggle-bawaan-${baris.id}'),
        onPressed: () => controller.setHidden(baris.id, !baris.isHidden),
        icon: Icon(
          baris.isHidden
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined,
          size: 20,
        ),
        color: baris.isHidden ? AppColors.textDisabled : AppColors.textSecondary,
        tooltip: baris.isHidden ? 'Tampilkan di picker' : 'Sembunyikan dari picker',
      ),
    );
  }
}

/// Baris kategori custom (tinggi 64): pastel icon 40x40 + nama 14/600 +
/// chip kata kunci + pensil + hapus `danger`.
class _BarisKategoriCustom extends StatelessWidget {
  const _BarisKategoriCustom({required this.controller, required this.baris});

  final KategoriController controller;
  final BarisKategori baris;

  @override
  Widget build(BuildContext context) {
    final tampil = baris.kataKunci.take(3).toList();
    final sisa = baris.kataKunci.length - tampil.length;

    return _Baris(
      baris: baris,
      subJudul: baris.kataKunci.isNotEmpty
          ? Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final k in tampil)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        k,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  if (sisa > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '+$sisa',
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            )
          : Text(
              '${baris.jumlahTransaksi} transaksi',
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
      onTap: () => controller.bukaSheet(barisDipilih: baris),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: Key('ubah-kategori-${baris.id}'),
            onPressed: () =>
                controller.bukaSheet(barisDipilih: baris),
            icon: const Icon(Icons.edit_outlined, size: 18),
            color: AppColors.textSecondary,
            tooltip: 'Ubah kategori',
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            key: Key('hapus-kategori-${baris.id}'),
            onPressed: () => _konfirmasiHapus(context, controller, baris),
            icon: const Icon(Icons.delete_outline, size: 18),
            color: AppColors.danger,
            tooltip: 'Hapus kategori',
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  /// Kartu task T16: kalau sudah dipakai transaksi, kategori tidak dihapus
  /// tapi disembunyikan - dialog yang kali ini menjelaskan itu.
  Future<void> _konfirmasiHapus(
    BuildContext context,
    KategoriController controller,
    BarisKategori baris,
  ) async {
    final dipakai = baris.jumlahTransaksi > 0;

    final ya = await konfirmasiDialog(
      context,
      judul: dipakai ? 'Kategori masih dipakai?' : 'Hapus kategori?',
      isi: dipakai
          ? 'Kategori ${baris.nama} dipakai ${baris.jumlahTransaksi} transaksi. '
              'Kategori tidak dihapus, cuma disembunyikan dari pilihan.'
          : 'Kategori ${baris.nama} akan dihapus. Transaksi kamu tetap aman.',
      labelAksi: dipakai ? 'Sembunyikan' : 'Hapus',
      bahaya: !dipakai,
    );
    if (!ya) return;

    final hasil = await controller.hapus(baris.id);
    if (!context.mounted) return;

    Get.snackbar(
      dipakai ? 'Kategori disembunyikan' : 'Kategori dihapus',
      dipakai
          ? 'Kategori ${baris.nama} disembunyikan dari pilihan. '
              'Transaksi lamanya tetap pakai kategori ini.'
          : baris.nama,
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(milliseconds: 2500),
      mainButton: dipakai
          ? TextButton(
              onPressed: () async {
                await controller.batalkanSembunyi();
                Get.closeCurrentSnackbar();
              },
              child: const Text(
                'Batalkan',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
              ),
            )
          : null,
    );

    if (hasil == HasilHapusKategori.ditolak) {
      Get.snackbar(
        'Tidak bisa dihapus',
        alasanTidakBolehHapus(baris) ?? 'Kategori ini tidak bisa dihapus',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(milliseconds: 2500),
      );
    }
  }
}

/// Kerangka baris L18: pastel icon 40x40 + nama 14/600 + subjudul/meta.
class _Baris extends StatelessWidget {
  const _Baris({
    required this.baris,
    required this.trailing,
    this.subJudul,
    this.onTap,
  });

  final BarisKategori baris;
  final Widget? trailing;
  final Widget? subJudul;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final warna = warnaDariHex(baris.warna);

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      onTap: onTap,
      child: Row(
        children: [
          PastelIcon(
            icon: ikonDariKey(baris.iconKey),
            color: warna,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        baris.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: teks.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: baris.isHidden
                              ? AppColors.textDisabled
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (baris.isHidden)
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Text(
                          'Disembunyikan',
                          style: teks.bodySmall?.copyWith(
                            fontSize: 11,
                            color: AppColors.textDisabled,
                          ),
                        ),
                      ),
                  ],
                ),
                if (subJudul != null) ...[
                  const SizedBox(height: 2),
                  subJudul!,
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}