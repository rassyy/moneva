import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/date/sekarang.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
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
import '../../core/widgets/status_pill.dart';
import 'donut_kategori.dart';
import 'home_controller.dart';
import 'ringkas_bulan.dart';

/// L08 Beranda (DESIGN.md bagian 6 L08) - urutan butir 1..9:
/// header + badge lonceng, strip offline, kartu saldo, strip alert, widget
/// top-3 kategori, kartu hutang, dua kartu sejajar (donut + Terakhir),
/// FAB (di ShellView, tab Beranda) dan bottom nav.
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
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppDimens.gutter, 16, AppDimens.gutter, 0),
            child: PageStateView(
              controller: controller,
              loading: (_) => const _SkeletonBeranda(),
              kosong: (_) => _Daftar(
                children: [
                  _KartuSaldo(ringkas: controller.ringkas),
                  const SizedBox(height: 12),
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
              error: (_) => ErrorStateView(onRetry: controller.muat),
              siap: (_) => _Isi(controller: controller),
            ),
          ),
        ),
      ],
    );
  }
}

/// Daftar isi Beranda - padding bawah 80 (ketentuan umum layar utama) biar
/// konten ga ketutup bottom nav + FAB.
class _Daftar extends StatelessWidget {
  const _Daftar({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 80),
      children: children,
    );
  }
}

/// State loading: skeleton kartu saldo + strip + widget + dua kartu (5.14).
class _SkeletonBeranda extends StatelessWidget {
  const _SkeletonBeranda();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: const [
        SkeletonKartu(tinggi: 96),
        SizedBox(height: 12),
        SkeletonKartu(tinggi: 48),
        SizedBox(height: 12),
        SkeletonKartu(tinggi: 116),
        SizedBox(height: 12),
        SkeletonKartu(tinggi: 48),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: SkeletonKartu(tinggi: 116)),
            SizedBox(width: 12),
            Expanded(child: SkeletonKartu(tinggi: 116)),
          ],
        ),
      ],
    );
  }
}

/// Header L08 butir 1: lonceng 24 + badge jumlah belum dibaca (DESIGN 5.11).
/// Sumber badge satu dengan L13 dan L15 ([BadgeBellController]).
class _Lonceng extends StatelessWidget {
  const _Lonceng({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return BellBadgeButton(onTap: controller.kePeringatan);
  }
}

/// Butir 3: kartu saldo (tinggi 96, card-tonal dengan gradien halus).
class _KartuSaldo extends StatelessWidget {
  const _KartuSaldo({required this.ringkas});

  final RingkasBulan ringkas;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return AppCard(
      tonal: true,
      gradient: LinearGradient(
        colors: [
          scheme.primaryContainer,
          scheme.primaryContainer.withValues(alpha: 0.65),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sisa saldo',
                  style: teks.bodySmall?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatRibuan(ringkas.sisa),
                    maxLines: 1,
                    style: teks.displaySmall?.copyWith(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'dari ${formatRupiah(ringkas.pemasukan)}',
                  style: teks.bodySmall?.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusPill(
            label: 'Profil: ${HomeController.profil}',
            icon: Icons.check_circle_outline_rounded,
          ),
        ],
      ),
    );
  }
}

/// Butir 4: strip alert (5.10) - cuma 1 strip, kategori paling mendesak.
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
        color: warna.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: warna.withValues(alpha: bahaya ? 0.6 : 0.3)),
        boxShadow: [
          BoxShadow(
            color: warna.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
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
              bahaya ? Icons.error_outline_rounded : Icons.warning_amber_rounded,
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

  /// Teks strip: "{kategori} udah {persen}% nih, sisa {nilai}" (DESIGN 5.10
  /// + key alert_75/alert_90/alert_100 di DESIGN 8.2).
  String _pesan() {
    final peringatan = controller.peringatan!;
    final nama = controller.namaKategoriPeringatan;
    final persen = ((peringatan['persen_pemakaian'] as num?) ?? 0).round();
    final sisa = controller.sisaAnggaranPeringatan;
    final sisaTeks = sisa == null ? '' : ', sisa ${formatRupiah(sisa)}';

    return switch (peringatan['level'] as String?) {
      'lewat' => '$nama udah lewat budget!',
      'bahaya' => sisa == null ? '$nama mau habis' : '$nama mau habis, sisa ${formatRupiah(sisa)}',
      _ => '$nama udah $persen% nih$sisaTeks',
    };
  }
}

/// Butir 5: widget "Paling banyak menghabiskan" - 3 bar (5.7).
class _WidgetTopKategori extends StatelessWidget {
  const _WidgetTopKategori({required this.ringkas});

  final RingkasBulan ringkas;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final top3 = ringkas.top3;
    final terbesar = top3.isEmpty ? 0.0 : top3.first.nilai;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Paling banyak menghabiskan', style: teks.titleMedium),
          const SizedBox(height: 8),
          if (top3.isEmpty)
            Text(
              'Belum ada pengeluaran bulan ini.',
              style: teks.bodySmall?.copyWith(fontSize: 12),
            )
          else
            for (var i = 0; i < top3.length; i++) ...[
              _BarisLabel(
                nama: top3[i].nama,
                persen: top3[i].porsi(ringkas.pengeluaran),
                tebal: i == 0,
              ),
              const SizedBox(height: 4),
              _BarIsi(
                rasio: terbesar <= 0 ? 0 : top3[i].nilai / terbesar,
                warna: top3[i].warna,
              ),
              if (i < top3.length - 1) const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

class _BarisLabel extends StatelessWidget {
  const _BarisLabel({
    required this.nama,
    required this.persen,
    required this.tebal,
  });

  final String nama;
  final double persen;
  final bool tebal;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(
          child: Text(
            nama,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: teks.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '${persen.round()}%',
          style: teks.bodySmall?.copyWith(
            fontSize: 12,
            fontWeight: tebal ? FontWeight.w700 : FontWeight.w400,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

/// Bar 5.7: tinggi 8, radius 4, latar abu-abu lembut, isi warna kategori.
class _BarIsi extends StatelessWidget {
  const _BarIsi({required this.rasio, required this.warna});

  final double rasio;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 8,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        color: Color(0xFFF1F5F9),
        borderRadius: BorderRadius.all(Radius.circular(4)),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: rasio.clamp(0.0, 1.0),
        child: Container(
          decoration: BoxDecoration(
            color: warna,
            borderRadius: const BorderRadius.all(Radius.circular(4)),
          ),
        ),
      ),
    );
  }
}

/// Butir 6: kartu hutang (tinggi 48) - nilai 0 tetap tampil, tap -> L16.
class _KartuHutang extends StatelessWidget {
  const _KartuHutang({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      onTap: controller.keHutang,
      child: Row(
        children: [
          PastelIcon(
            icon: Icons.account_balance_wallet_outlined,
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
            height: 24,
            color: AppColors.border.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 10),
          _NilaiHutang(
            label: 'Harus bayar',
            nilai: formatRupiah(controller.harusBayar),
            teks: teks,
            rataKanan: true,
            warnaNilai: controller.harusBayar > 0 ? AppColors.danger : AppColors.textPrimary,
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
          style: teks.bodySmall?.copyWith(fontSize: 11, color: AppColors.textSecondary),
        ),
        Text(
          nilai,
          style: teks.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: warnaNilai ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

/// Butir 7: dua kartu sejajar - kiri donut + legend 3 baris, kanan Terakhir.
class _DuaKartu extends StatelessWidget {
  const _DuaKartu({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    final ringkas = controller.ringkas;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _KartuDonut(ringkas: ringkas)),
        const SizedBox(width: 12),
        Expanded(child: _KartuTerakhir(controller: controller)),
      ],
    );
  }
}

class _KartuDonut extends StatelessWidget {
  const _KartuDonut({required this.ringkas});

  final RingkasBulan ringkas;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final top3 = ringkas.top3;

    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sisa anggaran',
            style: teks.bodySmall?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: DonutKategori(
              bagian: ringkas.perKategori,
              dasar: ringkas.dasarDonut,
              persenSisa: ringkas.persenSisa,
            ),
          ),
          const SizedBox(height: 8),
          if (top3.isEmpty)
            Text(
              'Belum ada pengeluaran',
              style: teks.bodySmall?.copyWith(fontSize: 12),
            )
          else
            for (var i = 0; i < top3.length; i++)
              SizedBox(
                height: 16,
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: top3[i].warna,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        top3[i].nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: teks.bodySmall?.copyWith(
                          fontSize: 12,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${top3[i].porsi(ringkas.pengeluaran).round()}%',
                      style: teks.bodySmall?.copyWith(
                        fontSize: 12,
                        color: AppColors.textPrimary,
                        fontWeight: i == 0
                            ? FontWeight.w700
                            : FontWeight.w400,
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

class _KartuTerakhir extends StatelessWidget {
  const _KartuTerakhir({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final transaksi = controller.terakhir.take(3).toList();

    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Terakhir',
            style: teks.bodySmall?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (transaksi.isEmpty)
            Text(
              'Belum ada transaksi bulan ini',
              style: teks.bodySmall?.copyWith(fontSize: 12),
            )
          else
            for (var i = 0; i < transaksi.length; i++) ...[
              _BarisTerakhir(
                transaksi: transaksi[i],
                ringkas: controller.ringkas,
              ),
              if (i < transaksi.length - 1) const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

/// Baris ringkas (ikon 18 + nama 9 + hari 7 | nominal 9/700 tanpa Rp).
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
    // Masuk: latar success (DESIGN 3.3), keluar: warna kategori.
    final warna = masuk
        ? AppColors.success
        : (kategori?.warna ?? AppColors.lainnya);

    return Row(
      children: [
        Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: warna.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            masuk
                ? Icons.payments_outlined
                : ikonDariKey(kategori?.iconKey ?? ''),
            size: 12,
            color: warna,
          ),
        ),
        const SizedBox(width: 6),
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
                style: teks.bodySmall?.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                labelHari(transaksi['tanggal'] as String? ?? ''),
                maxLines: 1,
                style: teks.bodySmall?.copyWith(fontSize: 8),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        Text(
          masuk ? '+${formatRibuan(nominal)}' : '-${formatRibuan(nominal)}',
          style: teks.bodySmall?.copyWith(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: masuk ? AppColors.success : AppColors.textPrimary,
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
        _KartuSaldo(ringkas: ringkas),
        if (peringatan != null) ...[
          const SizedBox(height: AppDimens.gapBlock),
          _StripPeringatan(controller: controller),
        ],
        const SizedBox(height: AppDimens.gapSection),
        _WidgetTopKategori(ringkas: ringkas),
        const SizedBox(height: AppDimens.gapSection),
        _KartuHutang(controller: controller),
        const SizedBox(height: AppDimens.gapSection),
        _DuaKartu(controller: controller),
      ],
    );
  }
}
