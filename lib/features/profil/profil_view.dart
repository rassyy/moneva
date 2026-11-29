import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/utils/formatter.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_chip.dart';
import '../../core/widgets/bell_badge_button.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/konfirmasi_dialog.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/skeleton.dart';
import 'profil_controller.dart';

/// L13 Profil Pengguna (DESIGN.md bagian 6 L13) - urutan butir 1..6:
/// kartu header (avatar inisial + nama/email), kartu status, grup Pengaturan
/// (Tema / Bahasa / Notifikasi), grup Lainnya (Dompet / Kategori / Cara Kerja
/// AI / Cadangan Data / Ulangi Kuis / Keluar), bottom nav tab Profil, footer
/// versi.
/// Empat state: skeleton / kosong / error / offline (strip wajib di L13).
class ProfilView extends GetView<ProfilController> {
  const ProfilView({super.key});

  @override
  Widget build(BuildContext context) {
    final connectivity = Get.find<ConnectivityController>();

    return Column(
      children: [
        // Lonceng + badge jumlah peringatan belum dibaca (DESIGN 5.11), sumber
        // sama dengan L08 dan L15 (BadgeBellController).
        PageHeader(
          judul: 'Profil',
          trailing: BellBadgeButton(onTap: controller.kePeringatan),
        ),
        Obx(
          () => connectivity.offline.value
              ? const OfflineStrip()
              : const SizedBox.shrink(),
        ),
        Expanded(
          child: PageStateView(
            controller: controller,
            loading: (_) => const _SkeletonProfil(),
            kosong: (_) => EmptyStateView(
              icon: Icons.person_outline,
              pesan: 'Belum masuk akun',
              sub: 'Masuk dulu buat lihat profil dan pengaturanmu.',
              aksiLabel: 'Ke Login',
              onAksi: () => Get.offAllNamed(AppRoutes.login),
            ),
            error: (_) => ErrorStateView(onRetry: controller.muat),
            siap: (_) => _Isi(controller: controller),
          ),
        ),
      ],
    );
  }
}

/// Butir 6: footer versi, 12 `text-secondary` center.
const String _footer = 'MONEVA v1.0 · Dibuat pakai Flutter';

class _SkeletonProfil extends StatelessWidget {
  const _SkeletonProfil();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppDimens.gutter, 16, AppDimens.gutter, 0),
      child: ListView(
        children: const [
          SkeletonKartu(tinggi: 96),
          SizedBox(height: 12),
          SkeletonKartu(tinggi: 56),
          SizedBox(height: 20),
          SkeletonKartu(tinggi: 176),
          SizedBox(height: 20),
          SkeletonKartu(tinggi: 240),
        ],
      ),
    );
  }
}

class _Isi extends StatelessWidget {
  const _Isi({required this.controller});

  final ProfilController controller;

  @override
  Widget build(BuildContext context) {
    final headerLabelStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
          color: AppColors.textSecondary,
        );

    return ListView(
      key: const Key('daftar-profil'),
      padding: const EdgeInsets.fromLTRB(AppDimens.gutter, 16, AppDimens.gutter, 80),
      children: [
        _KartuHeader(controller: controller),
        const SizedBox(height: 12),
        _KartuDompet(controller: controller),
        const SizedBox(height: 20),
        Text('Pengaturan', style: headerLabelStyle),
        const SizedBox(height: 8),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _Baris(
                ikon: Icons.palette_outlined,
                label: 'Tema Warna',
                warnaIkon: const Color(0xFF8B5CF6),
                warnaLatarIkon: const Color(0xFFF5F3FF),
                trailing: Obx(() => _Nilai(controller.tema.palet.nama)),
                onTap: controller.keTema,
              ),
              const _Pembatas(),
              _Baris(
                ikon: Icons.language,
                label: 'Bahasa Tampilan',
                warnaIkon: const Color(0xFF3B82F6),
                warnaLatarIkon: const Color(0xFFEFF6FF),
                trailing: Obx(() => _Nilai(controller.locale.namaSingkat())),
                onTap: controller.keBahasa,
              ),
              const _Pembatas(),
              _Baris(
                ikon: Icons.notifications_outlined,
                label: 'Notifikasi',
                warnaIkon: const Color(0xFFF59E0B),
                warnaLatarIkon: const Color(0xFFFFFBEB),
                trailing: Obx(
                  () => Switch(
                    value: controller.notifikasi.value,
                    onChanged: controller.setNotifikasi,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text('Lainnya', style: headerLabelStyle),
        const SizedBox(height: 8),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _Baris(
                ikon: Icons.account_balance_wallet_outlined,
                label: 'Kelola Dompet',
                warnaIkon: const Color(0xFF14B8A6),
                warnaLatarIkon: const Color(0xFFF0FDFA),
                onTap: controller.keDompet,
              ),
              const _Pembatas(),
              _Baris(
                ikon: Icons.category_outlined,
                label: 'Kelola Kategori',
                warnaIkon: const Color(0xFFF97316),
                warnaLatarIkon: const Color(0xFFFFF7ED),
                onTap: controller.keKategori,
              ),
              const _Pembatas(),
              _Baris(
                ikon: Icons.auto_awesome_outlined,
                label: 'Cara Kerja AI',
                warnaIkon: const Color(0xFF8B5CF6),
                warnaLatarIkon: const Color(0xFFF5F3FF),
                onTap: controller.keCaraAi,
              ),
              const _Pembatas(),
              // T20: ekspor ke share sheet + impor dari file user.
              _Baris(
                key: const Key('baris-cadangan'),
                ikon: Icons.save_alt_outlined,
                label: 'Cadangan Data',
                warnaIkon: const Color(0xFF6366F1),
                warnaLatarIkon: const Color(0xFFEEF2FF),
                onTap: controller.keCadangan,
              ),
              const _Pembatas(),
              _Baris(
                ikon: Icons.replay,
                label: 'Ulangi Kuis',
                warnaIkon: const Color(0xFF0EA5E9),
                warnaLatarIkon: const Color(0xFFF0F9FF),
                onTap: () => _konfirmasiUlangKuis(context, controller),
              ),
              const _Pembatas(),
              _Baris(
                ikon: Icons.logout,
                label: 'Keluar',
                warnaTeks: AppColors.danger,
                warnaIkon: AppColors.danger,
                warnaLatarIkon: const Color(0xFFFEF2F2),
                onTap: () => _konfirmasiKeluar(context, controller),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(
          _footer,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12),
        ),
      ],
    );
  }

  /// DESIGN L13 butir 4: dialog konfirmasi -> hapus jawaban kuis + profil
  /// keuangan, lalu L04 dari Q1.
  Future<void> _konfirmasiUlangKuis(
    BuildContext context,
    ProfilController controller,
  ) async {
    final ya = await konfirmasiDialog(
      context,
      judul: 'Ulangi kuis keuangan?',
      isi: 'Jawaban kuis dan profil keuangan kamu diganti. Transaksi dan '
          'anggaran tetap aman.',
      labelAksi: 'Ulangi',
    );
    if (ya) await controller.ulangKuis();
  }

  /// DESIGN L13 butir 4: dialog konfirmasi -> sesi dimatikan -> L02.
  Future<void> _konfirmasiKeluar(
    BuildContext context,
    ProfilController controller,
  ) async {
    final ya = await konfirmasiDialog(
      context,
      judul: controller.modeTamu.value ? 'Keluar dari mode tamu?' : 'Keluar?',
      isi: 'Data kamu tetap tersimpan di HP. Kamu bisa login lagi kapan aja.',
      labelAksi: 'Keluar',
      bahaya: true,
    );
    if (ya) await controller.keluar();
  }
}

/// Butir 1 + 2: kartu header profil terpadu - avatar inisial + nama/email +
/// baris status (chip Mahasiswa/Umum + aksi "Ganti status") di bawah divider.
class _KartuHeader extends StatelessWidget {
  const _KartuHeader({required this.controller});

  final ProfilController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: scheme.primary.withValues(alpha: 0.2),
                  ),
                ),
                child: Obx(
                  () => Text(
                    controller.inisial.value,
                    style: teks.titleLarge?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Obx(
                  () => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        controller.nama.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: teks.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        controller.email.value ?? 'Data tersimpan lokal di HP',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: teks.bodySmall?.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(
              height: 1,
              color: AppColors.border.withValues(alpha: 0.6),
            ),
          ),
          Row(
            children: [
              Obx(
                () => AppChip(
                  label: controller.labelStatus,
                  icon: controller.statusUser.value == 'mahasiswa'
                      ? Icons.school_outlined
                      : Icons.work_outline,
                  kecil: true,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () async {
                  final ya = await konfirmasiDialog(
                    context,
                    judul: 'Ganti status?',
                    isi: 'Kuis diulang dari awal supaya soalnya sama dengan status barumu.',
                    labelAksi: 'Ganti Status',
                  );
                  if (ya) await controller.gantiStatusDanUlangKuis();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  child: Text(
                    'Ganti status',
                    style: teks.bodySmall?.copyWith(
                      fontSize: 12,
                      color: scheme.primary,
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
  }
}

/// Shortcut dompet: jumlah dompet + total saldo awal (rangkuman singkat).
class _KartuDompet extends StatelessWidget {
  const _KartuDompet({required this.controller});

  final ProfilController controller;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return AppCard(
      onTap: controller.keDompet,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDFA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.account_balance_wallet_outlined,
              size: 20,
              color: Color(0xFF14B8A6),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dompet',
                  style: teks.bodySmall?.copyWith(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Obx(
                  () => Text(
                    '${controller.jumlahDompet.value} dompet aktif',
                    style: teks.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Total saldo awal',
                style: teks.bodySmall?.copyWith(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Obx(
                () => Text(
                  formatRupiah(controller.totalDompet.value),
                  style: teks.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Baris list 56 (ikon 24 + label 14 + nilai/trailing) - DESIGN L13 butir 3/4.
class _Baris extends StatelessWidget {
  const _Baris({
    super.key,
    required this.ikon,
    required this.label,
    this.trailing,
    this.onTap,
    this.warnaTeks,
    this.warnaIkon,
    this.warnaLatarIkon,
  });

  final IconData ikon;
  final String label;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? warnaTeks;
  final Color? warnaIkon;
  final Color? warnaLatarIkon;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final isDanger = warnaTeks == AppColors.danger;
    final iconColor = warnaTeks ?? warnaIkon ?? AppColors.textSecondary;
    final bgColor = warnaLatarIkon ??
        (isDanger
            ? AppColors.danger.withValues(alpha: 0.12)
            : iconColor.withValues(alpha: 0.1));

    return SizedBox(
      height: 56,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  ikon,
                  size: 20,
                  color: iconColor,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: teks.bodyMedium?.copyWith(
                    color: warnaTeks,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              ?trailing,
              if (trailing == null)
                const Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Nilai extends StatelessWidget {
  const _Nilai(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          teks,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13),
        ),
        const SizedBox(width: 4),
        const Icon(
          Icons.chevron_right,
          size: 20,
          color: AppColors.textSecondary,
        ),
      ],
    );
  }
}

class _Pembatas extends StatelessWidget {
  const _Pembatas();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      indent: AppDimens.dividerIndent,
      height: 1,
      color: AppColors.border,
    );
  }
}
