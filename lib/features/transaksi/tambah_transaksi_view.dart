import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/locale/locale_controller.dart';
import '../../core/date/sekarang.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/utils/formatter.dart';
import '../../core/utils/ikon_kategori.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_chip.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/skeleton.dart';
import '../home/ringkas_bulan.dart';
import 'tambah_transaksi_controller.dart';

/// L09 Tambah Transaksi (DESIGN.md bagian 6 L09): modal tanpa bottom nav,
/// segmented Keluar/Masuk, nominal live format, chip kategori (9 bawaan +
/// kustom) + label prediksi AI, tanggal + dompet, Simpan -> balik ke layar
/// asal + refresh.
class TambahTransaksiView extends GetView<TambahTransaksiController> {
  const TambahTransaksiView({super.key});

  @override
  Widget build(BuildContext context) {
    final connectivity = Get.find<ConnectivityController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tambah Transaksi'),
        actions: [
          IconButton(
            onPressed: Get.back,
            icon: const Icon(Icons.close, size: 24),
            tooltip: 'Tutup',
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
                loading: (_) => const _SkeletonForm(),
                kosong: (_) => EmptyStateView(
                  icon: Icons.category_outlined,
                  pesan: 'Kategori & dompet belum ada',
                  sub: 'Tambah kategori atau dompet dulu, terus coba lagi.',
                  aksiLabel: 'Coba lagi',
                  onAksi: controller.muat,
                ),
                error: (_) => ErrorStateView(onRetry: controller.muat),
                siap: (_) => _Form(controller: controller),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// State loading: skeleton mengikuti layout form asli (5.14).
class _SkeletonForm extends StatelessWidget {
  const _SkeletonForm();

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: const [
        SkeletonBox(tinggi: 44, radius: 12),
        SizedBox(height: 16),
        SkeletonBox(tinggi: 88, radius: 12),
        SizedBox(height: 16),
        SkeletonBox(tinggi: 56, radius: 12),
        SizedBox(height: 16),
        SkeletonBox(lebar: 240, tinggi: 40, radius: 999),
        SizedBox(height: 16),
        SkeletonBox(tinggi: 56, radius: 12),
        SizedBox(height: 16),
        SkeletonBox(tinggi: 52, radius: 12),
      ],
    );
  }
}

class _Form extends StatelessWidget {
  const _Form({required this.controller});

  final TambahTransaksiController controller;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return ListView(
      children: [
        _SegmentedJenis(controller: controller),
        const SizedBox(height: 16),
        _FieldNominal(controller: controller),
        Obx(
          () => AppTextField(
            key: const Key('field-deskripsi'),
            label: 'DESKRIPSI',
            hint: 'Misal: grabfood nasi padang',
            controller: controller.deskripsi,
            errorText: controller.errorDeskripsi.value,
            onChanged: controller.ubahDeskripsi,
          ),
        ),
        const SizedBox(height: 8),
        _StatusAi(controller: controller),
        const SizedBox(height: 8),
        Text(
          'KATEGORI',
          style: teks.labelSmall?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        _GridKategori(controller: controller),
        const SizedBox(height: 4),
        SizedBox(
          height: 16,
          child: Obx(() {
            final error = controller.errorKategori.value;
            if (error == null) return const SizedBox.shrink();
            return Text(
              error,
              style: teks.bodySmall?.copyWith(
                fontSize: 12,
                color: AppColors.danger,
              ),
            );
          }),
        ),
        Row(
          children: [
            Expanded(
              child: Obx(
                () => _FieldPilihan(
                  label: 'TANGGAL',
                  nilai: _labelTanggal(controller.tanggal.value),
                  icon: Icons.calendar_today_outlined,
                  onTap: () => _pilihTanggal(context),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Obx(() {
                final dompet = controller.daftarDompet.firstWhere(
                  (d) => (d['id'] as num?)?.toInt() == controller.dompetId.value,
                  orElse: () => const <String, Object?>{},
                );
                return _FieldPilihan(
                  label: 'DOMPET',
                  nilai: (dompet['nama'] as String?) ?? 'Pilih dompet',
                  icon: Icons.account_balance_wallet_outlined,
                  onTap: () => _pilihDompet(context),
                );
              }),
            ),
          ],
        ),
        // Error tanggal inline (T19) - ruang 16px selalu dialokasikan biar
        // layout tidak melompat saat pesan muncul (DESIGN 5.2).
        SizedBox(
          height: 16,
          child: Obx(() {
            final error = controller.errorTanggal.value;
            if (error == null) return const SizedBox.shrink();
            return Text(
              error,
              style: teks.bodySmall?.copyWith(
                fontSize: 12,
                color: AppColors.danger,
              ),
            );
          }),
        ),
        SizedBox(
          height: 16,
          child: Obx(() {
            final error = controller.errorSimpan.value;
            if (error == null) return const SizedBox.shrink();
            return Text(
              error,
              style: teks.bodySmall?.copyWith(
                fontSize: 12,
                color: AppColors.danger,
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
        Obx(
          () => AppButton(
            label: 'Simpan',
            onPressed: controller.simpan,
            loading: controller.menyimpan.value,
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  String _labelTanggal(DateTime t) {
    final now = sekarang();
    final sama = t.year == now.year && t.month == now.month && t.day == now.day;
    final pendek = tanggalPendek(isoTanpaZona(t));
    return sama ? 'Hari ini, $pendek' : pendek;
  }

  /// Tanggal transaksi tidak boleh masa depan (T19) - jadi batas atas picker
  /// adalah hari ini, bukan tahun 2100. Menu retak maksimum 5 tahun ke bawah
  /// supaya user tetap bisa koreksi tanggal salah input.
  Future<void> _pilihTanggal(BuildContext context) async {
    final now = sekarang();
    final hasil = await showDatePicker(
      context: context,
      initialDate: controller.tanggal.value,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year, now.month, now.day),
      helpText: 'Tanggal transaksi',
    );
    if (hasil != null) {
      controller.tanggal.value = hasil;
      controller.errorTanggal.value = null;
    }
  }

  Future<void> _pilihDompet(BuildContext context) async {
    final dipilih = await showModalBottomSheet<String?>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final teks = Theme.of(ctx).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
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
                      child: Text('Pilih Dompet', style: teks.titleMedium),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).maybePop(),
                      icon: const Icon(Icons.close, size: 24),
                      tooltip: 'Tutup',
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                for (final d in controller.daftarDompet)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(d['nama']! as String, style: teks.bodyMedium),
                    trailing: (d['is_default'] as num?) == 1
                        ? AppChip(label: 'Aktif')
                        : null,
                    onTap: () => Navigator.of(ctx).pop('${d['id']}'),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (dipilih != null) {
      controller.dompetId.value = int.tryParse(dipilih);
    }
  }
}

/// Segmented control Keluar/Masuk (tinggi 44, latar border, radius 12).
class _SegmentedJenis extends StatelessWidget {
  const _SegmentedJenis({required this.controller});

  final TambahTransaksiController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Obx(() {
      Widget segmen(String nilai, String label, IconData ikon) {
        final aktif = controller.jenis.value == nilai;
        return Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => controller.ubahJenis(nilai),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              height: 36,
              decoration: BoxDecoration(
                color: aktif ? AppColors.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                boxShadow: aktif ? AppShadows.ambientSm : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    ikon,
                    size: 16,
                    color: aktif ? scheme.primary : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: aktif ? FontWeight.w700 : FontWeight.w500,
                      color: aktif ? scheme.primary : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      return Container(
        height: 44,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            segmen('keluar', 'Keluar', Icons.north_east),
            segmen('masuk', 'Masuk', Icons.south_west),
          ],
        ),
      );
    });
  }
}

/// Field nominal (88): prefix Rp, display 28/700, quick pills live, error inline.
class _FieldNominal extends StatefulWidget {
  const _FieldNominal({required this.controller});

  final TambahTransaksiController controller;

  @override
  State<_FieldNominal> createState() => _FieldNominalState();
}

class _FieldNominalState extends State<_FieldNominal> {
  late final FocusNode _fokus = FocusNode()..addListener(() => setState(() {}));

  @override
  void dispose() {
    _fokus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme.primary;

    return Obx(() {
      final adaError = widget.controller.errorNominal.value != null;

      Color garis = AppColors.border;
      double tebal = 1;
      if (adaError) {
        garis = AppColors.danger;
        tebal = 2;
      } else if (_fokus.hasFocus) {
        garis = warna;
        tebal = 2;
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'NOMINAL TRANSAKSI',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            constraints: const BoxConstraints(minHeight: 80),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: garis, width: tebal),
            ),
            child: Row(
              children: [
                const Text(
                  'Rp',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    key: const Key('field-nominal'),
                    focusNode: _fokus,
                    controller: widget.controller.nominal,
                    keyboardType: TextInputType.number,
                    onChanged: widget.controller.ubahNominal,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Plus Jakarta Sans',
                      color: AppColors.textPrimary,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                    decoration: const InputDecoration(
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
                      hintText: '0',
                      hintStyle: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Plus Jakarta Sans',
                        color: AppColors.textDisabled,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 16,
            child: Text(
              widget.controller.errorNominal.value ?? '',
              maxLines: 1,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.danger,
              ),
            ),
          ),
        ],
      );
    });
  }
}

/// Status prediksi AI: chip skeleton "Menganalisis..." saat debounce jalan,
/// label "AI: {kategori} ({confidence}%)" kalau hasilnya otomatis.
class _StatusAi extends StatelessWidget {
  const _StatusAi({required this.controller});

  final TambahTransaksiController controller;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return Obx(() {
      if (controller.aiMemuat.value) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            SkeletonBox(lebar: 240, tinggi: 40, radius: 999),
            SizedBox(height: 6),
            Text(
              'Menganalisis...',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        );
      }

      final label = controller.labelAi.value;
      if (label == null) return const SizedBox.shrink();

      final scheme = Theme.of(context).colorScheme;
      final locale = Get.find<LocaleController>();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, size: 14, color: scheme.primary),
              const SizedBox(width: 6),
              Text(
                label,
                style: teks.bodySmall?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
          // Info kecil: transparency wajib (PRD bagian 8 - label klaster tidak
          // pernah ditampilkan, tapi cara kerjanya membuka L17).
          const SizedBox(height: 4),
          GestureDetector(
            key: const Key('link-cara-kerja-ai'),
            onTap: controller.keCaraKerjaAi,
            child: Text(
              locale.tr('ai_why_link'),
              style: teks.bodySmall?.copyWith(
                fontSize: 12,
                color: scheme.primary,
              ),
            ),
          ),
        ],
      );
    });
  }
}

/// Chip grid kategori: 9 bawaan, lalu grup "Kategori kamu" (custom).
/// Aktif = chip-selected (DESIGN 5.4), sisanya chip-category.
class _GridKategori extends StatelessWidget {
  const _GridKategori({required this.controller});

  final TambahTransaksiController controller;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    Widget chip(Map<String, Object?> k) {
      final id = (k['id'] as num?)?.toInt() ?? 0;
      final terpilih = controller.kategoriId.value == id;
      return AppChip(
        label: k['nama']! as String,
        variant: terpilih
            ? AppChipVariant.selected
            : AppChipVariant.category,
        warna: warnaDariHex(k['warna'] as String?),
        icon: terpilih ? null : ikonDariKey((k['icon_key'] as String?) ?? ''),
        onTap: () => controller.pilihKategori(id),
      );
    }

    return Obx(() {
      // is_hidden = 1 tidak muncul di picker (DESIGN L18 butir 2), tapi
      // transaksi lama tetap pakai kategori itu.
      final tampil = controller.daftarKategori
          .where((k) => (k['is_hidden'] as num?) != 1)
          .toList();
      final bawaan = tampil
          .where((k) => (k['is_bawaan'] as num?) == 1)
          .toList();
      final kustom = tampil
          .where((k) => (k['is_bawaan'] as num?) != 1)
          .toList();

      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final k in bawaan) chip(k),
          if (kustom.isNotEmpty) ...[
            SizedBox(
              width: double.infinity,
              child: Text(
                'Kategori kamu',
                style: teks.bodySmall?.copyWith(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            for (final k in kustom) chip(k),
          ],
        ],
      );
    });
  }
}

/// Field pilihan (Tanggal / Dompet): label di atas, nilai + ikon, tap -> sheet
/// atau date picker. Ruang error 16 selalu dialokasikan (5.2).
class _FieldPilihan extends StatelessWidget {
  const _FieldPilihan({
    required this.label,
    required this.nilai,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String nilai;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: teks.labelSmall?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 4),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Icon(icon, size: 18, color: AppColors.textSecondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    nilai,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: teks.bodyMedium,
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        const SizedBox(height: 16),
      ],
    );
  }
}
