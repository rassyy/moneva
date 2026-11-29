import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/date/sekarang.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/utils/formatter.dart';
import '../../core/utils/ikon_kategori.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/bell_badge_button.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_state_view.dart';
import '../../core/widgets/offline_strip.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/page_state_view.dart';
import '../../core/widgets/pastel_icon.dart';
import '../../core/widgets/skeleton.dart';
import 'donut_kategori.dart';
import 'home_controller.dart';
import 'ringkas_bulan.dart';

/// L08 Beranda - layout Bibit-style: hero portfolio card (saldo sinkron dompet
/// + status profil dinamis + pemasukan/pengeluaran), 4 aksi cepat, strip
/// peringatan, kartu alokasi bar horizontal full-width, kartu hutang, dan
/// daftar transaksi terakhir.
class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final connectivity = Get.find<ConnectivityController>();

    return Column(
      children: [
        Obx(
          () => PageHeader(
            judul: '${controller.sapaan.value}, ${controller.namaUser.value}',
            sub: controller.tanggal.value,
            trailing: _Lonceng(controller: controller),
          ),
        ),
        Obx(
          () => connectivity.offline.value
              ? const OfflineStrip()
              : const SizedBox.shrink(),
        ),
        Expanded(
          child: PageStateView(
            controller: controller,
            loading: (_) => const _SkeletonBeranda(),
            kosong: (_) => _Daftar(
              children: [
                _KartuSaldo(
                  ringkas: controller.ringkas,
                  status: controller.statusProfil,
                ),
                const SizedBox(height: AppDimens.gapBlock),
                AppCard(
                  child: EmptyStateView(
                    icon: Icons.receipt_long_outlined,
                    pesan: 'Belum ada transaksi. Mulai catat yang pertama.',
                    sub: 'Catat pengeluaran pertama biar sisa saldo kelihatan.',
                    aksiLabel: 'Catat transaksi pertama',
                    onAksi: controller.tambahTransaksi,
                  ),
                ),
              ],
            ),
            error: (_) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppDimens.gutter),
              child: ErrorStateView(onRetry: controller.muat),
            ),
            siap: (_) => _Isi(controller: controller),
          ),
        ),
      ],
    );
  }
}

/// Daftar isi Beranda - padding di dalam SingleChildScrollView agar kartu
/// scroll mulus sampai batas header dan konten bawah bebas dari FAB.
class _Daftar extends StatelessWidget {
  const _Daftar({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppDimens.gutter,
        14,
        AppDimens.gutter,
        96,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _SkeletonBeranda extends StatelessWidget {
  const _SkeletonBeranda();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppDimens.gutter,
        14,
        AppDimens.gutter,
        24,
      ),
      children: const [
        SkeletonKartu(tinggi: 152),
        SizedBox(height: 14),
        SkeletonKartu(tinggi: 72),
        SizedBox(height: 14),
        SkeletonKartu(tinggi: 136),
        SizedBox(height: 14),
        SkeletonKartu(tinggi: 58),
        SizedBox(height: 14),
        SkeletonKartu(tinggi: 168),
      ],
    );
  }
}

class _Lonceng extends StatelessWidget {
  const _Lonceng({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return BellBadgeButton(onTap: controller.kePeringatan);
  }
}

/// Hero Portfolio Card ala Bibit: gradien primer kaya, saldo besar putih
/// dengan format minus yang rapi (-Rp 210.000), pill status/profil dinamis,
/// dan ringkasan Dana/Pemasukan vs Pengeluaran.
class _KartuSaldo extends StatelessWidget {
  const _KartuSaldo({required this.ringkas, required this.status});

  final RingkasBulan ringkas;
  final StatusProfilBeranda status;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final primaryDark =
        Color.lerp(scheme.primary, const Color(0xFF0B1220), 0.24) ??
            scheme.primary;
    final negatif = ringkas.sisa < 0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [scheme.primary, primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Sisa saldo',
                style: teks.bodySmall?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
              const Spacer(),
              _PillStatusHero(status: status),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  negatif ? '-Rp ' : 'Rp ',
                  style: teks.titleMedium?.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: negatif
                        ? const Color(0xFFFCA5A5)
                        : Colors.white.withValues(alpha: 0.78),
                  ),
                ),
                Text(
                  formatRibuan(ringkas.sisa.abs()),
                  maxLines: 1,
                  style: teks.displaySmall?.copyWith(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.8,
                    color: Colors.white,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.15),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _RingkasArus(
                  ikon: Icons.south_west_rounded,
                  label: ringkas.saldoAwal > 0 ? 'Total dana' : 'Pemasukan',
                  nilai: 'dari ${formatRupiah(ringkas.totalDana)}',
                  warnaIkon: const Color(0xFF86EFAC),
                ),
              ),
              Container(
                width: 1,
                height: 28,
                color: Colors.white.withValues(alpha: 0.16),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _RingkasArus(
                  ikon: Icons.north_east_rounded,
                  label: 'Pengeluaran',
                  nilai: formatRupiah(ringkas.pengeluaran),
                  warnaIkon: const Color(0xFFFCA5A5),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pill status/profil dinamis pada Hero Card yang warnanya berubah sesuai
/// kondisi keuangan & peringatan anggaran user.
class _PillStatusHero extends StatelessWidget {
  const _PillStatusHero({required this.status});

  final StatusProfilBeranda status;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    final (bg, border, iconColor, ikon) = switch (status.tingkat) {
      TingkatProfil.bahaya => (
          AppColors.danger.withValues(alpha: 0.28),
          const Color(0xFFFCA5A5).withValues(alpha: 0.65),
          const Color(0xFFFECACA),
          Icons.warning_amber_rounded,
        ),
      TingkatProfil.waspada => (
          AppColors.warning.withValues(alpha: 0.26),
          const Color(0xFFFDE68A).withValues(alpha: 0.55),
          const Color(0xFFFEF08A),
          Icons.info_outline_rounded,
        ),
      TingkatProfil.aman => (
          AppColors.success.withValues(alpha: 0.24),
          const Color(0xFF86EFAC).withValues(alpha: 0.5),
          const Color(0xFFBBF7D0),
          Icons.verified_outlined,
        ),
      TingkatProfil.normal => (
          Colors.white.withValues(alpha: 0.16),
          Colors.white.withValues(alpha: 0.2),
          Colors.white.withValues(alpha: 0.92),
          Icons.verified_outlined,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikon, size: 13, color: iconColor),
          const SizedBox(width: 5),
          Text(
            status.label,
            style: teks.labelSmall?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _RingkasArus extends StatelessWidget {
  const _RingkasArus({
    required this.ikon,
    required this.label,
    required this.nilai,
    required this.warnaIkon,
  });

  final IconData ikon;
  final String label;
  final String nilai;
  final Color warnaIkon;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(ikon, size: 15, color: warnaIkon),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: teks.bodySmall?.copyWith(
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: 1),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  nilai,
                  maxLines: 1,
                  style: teks.bodyMedium?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Baris 4 aksi cepat ala Bibit: Catat, Dompet, Anggaran, Hutang.
class _AksiCepat extends StatelessWidget {
  const _AksiCepat({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      child: Row(
        children: [
          _TombolAksi(
            ikon: Icons.add_rounded,
            label: 'Catat',
            warna: scheme.primary,
            onTap: controller.tambahTransaksi,
          ),
          _TombolAksi(
            ikon: Icons.account_balance_wallet_outlined,
            label: 'Dompet',
            warna: const Color(0xFF0EA5E9),
            onTap: controller.keDompet,
          ),
          _TombolAksi(
            ikon: Icons.pie_chart_outline_rounded,
            label: 'Anggaran',
            warna: const Color(0xFF8B5CF6),
            onTap: controller.keAnggaran,
          ),
          _TombolAksi(
            ikon: Icons.swap_horiz_rounded,
            label: 'Hutang',
            warna: const Color(0xFFF59E0B),
            onTap: controller.keHutang,
          ),
        ],
      ),
    );
  }
}

class _TombolAksi extends StatelessWidget {
  const _TombolAksi({
    required this.ikon,
    required this.label,
    required this.warna,
    required this.onTap,
  });

  final IconData ikon;
  final String label;
  final Color warna;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: warna.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(ikon, size: 19, color: warna),
              ),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: teks.bodySmall?.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Strip alert (5.10) - cuma 1 strip, kategori paling mendesak.
class _StripPeringatan extends StatelessWidget {
  const _StripPeringatan({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    final peringatan = controller.peringatan;
    if (peringatan == null) return const SizedBox.shrink();

    final teks = Theme.of(context).textTheme;
    final level = peringatan['level'] as String?;
    final bahaya = level == 'bahaya' || level == 'lewat';
    final warna = bahaya ? AppColors.danger : AppColors.warning;

    return Container(
      height: 48,
      padding: const EdgeInsets.only(left: 14, right: 4),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: warna.withValues(alpha: bahaya ? 0.5 : 0.28)),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: warna.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(
              bahaya
                  ? Icons.error_outline_rounded
                  : Icons.warning_amber_rounded,
              size: 16,
              color: warna,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _pesan(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: teks.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          TextButton(
            onPressed: controller.keAnggaran,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              minimumSize: const Size(48, 40),
              visualDensity: VisualDensity.compact,
            ),
            child: Text(
              'Lihat',
              style: teks.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: warna,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _pesan() {
    final peringatan = controller.peringatan!;
    final nama = controller.namaKategoriPeringatan;
    final persen = ((peringatan['persen_pemakaian'] as num?) ?? 0).round();
    final sisa = controller.sisaAnggaranPeringatan;
    final sisaTeks = sisa == null ? '' : ', sisa ${formatRupiah(sisa)}';

    return switch (peringatan['level'] as String?) {
      'lewat' => '$nama udah lewat budget!',
      'bahaya' => sisa == null
          ? '$nama mau habis'
          : '$nama mau habis, sisa ${formatRupiah(sisa)}',
      _ => '$nama udah $persen% nih$sisaTeks',
    };
  }
}

/// Kartu Sisa Anggaran ala Bibit Portofolio (Opsi A):
/// 1 bar progres tunggal yang mulus + info % terpakai/total dana, dipisah
/// hairline divider ke daftar top-3 kategori ber-ikon pastel (tanpa sliver).
class _KartuAnalisis extends StatelessWidget {
  const _KartuAnalisis({required this.ringkas, required this.onTapAnggaran});

  final RingkasBulan ringkas;
  final VoidCallback onTapAnggaran;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final top3 = ringkas.top3;
    final persenSisaBulat = ringkas.persenSisa.round();
    final persenTerpakai = (100 - persenSisaBulat).clamp(0, 100);
    final warnaSisa = persenSisaBulat <= 15
        ? AppColors.danger
        : persenSisaBulat <= 35
            ? AppColors.warning
            : scheme.primary;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onTapAnggaran,
            borderRadius: BorderRadius.circular(8),
            child: Row(
              children: [
                Text(
                  'Sisa anggaran',
                  style: teks.titleMedium?.copyWith(fontSize: 15),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: warnaSisa.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$persenSisaBulat% sisa',
                    style: teks.labelSmall?.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                      color: warnaSisa,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          DonutKategori(
            bagian: ringkas.perKategori,
            dasar: ringkas.dasarDonut,
            persenSisa: ringkas.persenSisa,
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Text(
                '$persenTerpakai% terpakai',
                style: teks.bodySmall?.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const Spacer(),
              Text(
                '${formatRupiah(ringkas.pengeluaran)} / ${formatRupiah(ringkas.totalDana)}',
                style: teks.bodySmall?.copyWith(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Divider(
              height: 1,
              color: AppColors.border.withValues(alpha: 0.6),
            ),
          ),
          Text(
            'Paling banyak menghabiskan',
            style: teks.labelSmall?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          if (top3.isEmpty)
            Text(
              'Belum ada pengeluaran bulan ini.',
              style: teks.bodySmall?.copyWith(fontSize: 12),
            )
          else
            Column(
              children: [
                for (var i = 0; i < top3.length; i++) ...[
                  _BarisKategoriAlokasi(
                    nama: top3[i].nama,
                    iconKey: top3[i].iconKey,
                    nilai: top3[i].nilai,
                    persen: top3[i].porsi(ringkas.pengeluaran),
                    warna: top3[i].warna,
                    tebal: i == 0,
                  ),
                  if (i < top3.length - 1) const SizedBox(height: 10),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _BarisKategoriAlokasi extends StatelessWidget {
  const _BarisKategoriAlokasi({
    required this.nama,
    required this.iconKey,
    required this.nilai,
    required this.persen,
    required this.warna,
    required this.tebal,
  });

  final String nama;
  final String iconKey;
  final double nilai;
  final double persen;
  final Color warna;
  final bool tebal;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final labelPersen = (nilai > 0 && persen < 0.5)
        ? '<1%'
        : '${persen.round()}%';

    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: warna.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(
            ikonDariKey(iconKey),
            size: 15,
            color: warna,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            nama,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: teks.bodySmall?.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          formatRupiah(nilai),
          style: teks.bodySmall?.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 6),
        Container(
          constraints: const BoxConstraints(minWidth: 36),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            labelPersen,
            style: teks.bodySmall?.copyWith(
              fontSize: 11,
              fontWeight: tebal ? FontWeight.w700 : FontWeight.w600,
              color: AppColors.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

/// Kartu hutang - nilai 0 tetap tampil, tap -> L16.
class _KartuHutang extends StatelessWidget {
  const _KartuHutang({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      onTap: controller.keHutang,
      child: Row(
        children: [
          PastelIcon(
            icon: Icons.swap_horiz_rounded,
            color: scheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _NilaiHutang(
              label: 'Harus terima',
              nilai: formatRupiah(controller.harusTerima),
              teks: teks,
              warnaNilai: AppColors.success,
            ),
          ),
          Container(
            width: 1,
            height: 26,
            color: AppColors.border.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _NilaiHutang(
              label: 'Harus bayar',
              nilai: formatRupiah(controller.harusBayar),
              teks: teks,
              rataKanan: true,
              warnaNilai: controller.harusBayar > 0
                  ? AppColors.danger
                  : AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right,
            size: 20,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

class _NilaiHutang extends StatelessWidget {
  const _NilaiHutang({
    required this.label,
    required this.nilai,
    required this.teks,
    this.rataKanan = false,
    this.warnaNilai,
  });

  final String label;
  final String nilai;
  final TextTheme teks;
  final bool rataKanan;
  final Color? warnaNilai;

  @override
  Widget build(BuildContext context) {
    final rata = rataKanan ? CrossAxisAlignment.end : CrossAxisAlignment.start;

    return Column(
      crossAxisAlignment: rata,
      children: [
        Text(
          label,
          style: teks.bodySmall?.copyWith(
            fontSize: 11,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          nilai,
          style: teks.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: warnaNilai ?? AppColors.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

/// Section Transaksi Terakhir ala Bibit: judul section di luar kartu + tombol
/// "Lihat semua", isi transaksi di dalam 1 kartu putih dengan divider halus.
class _KartuTerakhir extends StatelessWidget {
  const _KartuTerakhir({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final transaksi = controller.terakhir.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, right: 2, bottom: 8),
          child: Row(
            children: [
              Text(
                'Terakhir',
                style: teks.titleMedium?.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: controller.keRiwayat,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Lihat semua',
                        style: teks.bodySmall?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: scheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
            boxShadow: AppShadows.ambientSm,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: transaksi.isEmpty
              ? Text(
                  'Belum ada transaksi bulan ini',
                  style: teks.bodySmall?.copyWith(fontSize: 13),
                )
              : Column(
                  children: [
                    for (var i = 0; i < transaksi.length; i++) ...[
                      _BarisTerakhir(
                        transaksi: transaksi[i],
                        ringkas: controller.ringkas,
                      ),
                      if (i < transaksi.length - 1)
                        Divider(
                          height: 20,
                          indent: 48,
                          color: AppColors.border.withValues(alpha: 0.55),
                        ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _BarisTerakhir extends StatelessWidget {
  const _BarisTerakhir({required this.transaksi, required this.ringkas});

  final Map<String, Object?> transaksi;
  final RingkasBulan ringkas;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final masuk = transaksi['jenis'] == 'masuk';
    final nominal = ((transaksi['nominal'] as num?) ?? 0).toInt();

    BagianKategori? kategori;
    for (final b in ringkas.perKategori) {
      if (b.kategoriId == (transaksi['kategori_id'] as num?)?.toInt()) {
        kategori = b;
        break;
      }
    }
    final warna = masuk
        ? AppColors.success
        : (kategori?.warna ?? AppColors.lainnya);

    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: warna.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            masuk
                ? Icons.payments_outlined
                : ikonDariKey(kategori?.iconKey ?? ''),
            size: 18,
            color: warna,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                (transaksi['deskripsi'] as String?)?.isEmpty ?? true
                    ? 'Tanpa keterangan'
                    : transaksi['deskripsi']! as String,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: teks.bodyMedium?.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                labelHari(transaksi['tanggal'] as String? ?? ''),
                maxLines: 1,
                style: teks.bodySmall?.copyWith(fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          masuk ? '+${formatRibuan(nominal)}' : '-${formatRibuan(nominal)}',
          style: teks.bodyMedium?.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: masuk ? AppColors.success : AppColors.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

/// Label hari baris Terakhir: 'Hari ini' / 'Kemarin' / '3 Okt'.
String labelHari(String tanggalIso) {
  final t = DateTime.tryParse(tanggalIso);
  if (t == null) return '';
  final now = sekarang();
  final hariIni = DateTime(now.year, now.month, now.day);
  final beda = hariIni.difference(DateTime(t.year, t.month, t.day)).inDays;
  if (beda <= 0) return 'Hari ini';
  if (beda == 1) return 'Kemarin';
  return DateFormat('d MMM').format(t);
}

class _Isi extends StatelessWidget {
  const _Isi({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    final ringkas = controller.ringkas;
    final peringatan = controller.peringatan;

    return _Daftar(
      children: [
        _KartuSaldo(ringkas: ringkas, status: controller.statusProfil),
        const SizedBox(height: 12),
        _AksiCepat(controller: controller),
        if (peringatan != null) ...[
          const SizedBox(height: 12),
          _StripPeringatan(controller: controller),
        ],
        const SizedBox(height: 14),
        _KartuAnalisis(
          ringkas: ringkas,
          onTapAnggaran: controller.keAnggaran,
        ),
        const SizedBox(height: 12),
        _KartuHutang(controller: controller),
        const SizedBox(height: 18),
        _KartuTerakhir(controller: controller),
      ],
    );
  }
}
