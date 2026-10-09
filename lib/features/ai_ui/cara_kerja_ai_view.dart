import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/locale/locale_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/pastel_icon.dart';
import '../../core/widgets/status_pill.dart';
import 'cara_kerja_ai_teks.dart';

/// L17 Cara Kerja AI (DESIGN.md bagian 6 L17). Stack screen tanpa bottom nav.
///
/// Isi 7 blok diambil apa adanya dari naskah final
/// `docs/content/l17_teks_ai.md` (lihat [cara_kerja_ai_teks.dart]) - angka 1.360
/// / 95,2 persen / 60 persen / 42 transaksi sudah dikunci dan tidak boleh
/// diubah. Blok "Catatan internal" di file naskah tidak ditampilkan di layar.
///
/// Bahasa: label kerangka (judul blok, judul layar, link bawah) ikut Bahasa
/// Tampilan aktif lewat [LocaleController.tr]; isi blok tetap naskah aslinya.
///
/// Styling (DESIGN L17 butir 2..6):
/// 1. top bar "<- Cara kerja MONEVA"
/// 2. intro 14 `text-secondary`
/// 3. kartu `card-tonal` radius 16 padding 16: ikon 32 + judul 16/600 + isi 14
/// 4. panel privasi `card-tonal` + ikon perisai 24
/// 5. keterangan 12 `text-secondary`
/// 6. text `primary` "Lihat kelola kategori" -> L18
class CaraKerjaAiView extends StatelessWidget {
  const CaraKerjaAiView({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = Get.find<LocaleController>();
    final scheme = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Obx(() => Text(locale.tr('ai_title'))),
      ),
      body: ListView(
        key: const Key('daftar-cara-kerja-ai'),
        padding: const EdgeInsets.fromLTRB(
          AppDimens.gutter,
          16,
          AppDimens.gutter,
          32,
        ),
        children: [
          // Header intro
          const Align(
            alignment: Alignment.centerLeft,
            child: StatusPill(
              label: 'Transparansi & Privasi Lokal',
              icon: Icons.verified_user_outlined,
              color: Color(0xFF0D9488),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Kecerdasan Buatan Tanpa Mengorbankan Privasi',
            style: teks.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 6),
          // Blok 1 - kalimat pembuka.
          Text(
            blokPembuka,
            style: teks.bodyMedium?.copyWith(
              fontSize: 13,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),

          // Blok 2 - 3 langkah, masing-masing kartu card-tonal.
          Obx(() => _Label(locale.tr('ai_step_label'))),
          const SizedBox(height: 12),
          for (var i = 0; i < blokLangkah.length; i++) ...[
            _KartuLangkah(
              langkah: i + 1,
              judul: blokLangkah[i].$1,
              isi: blokLangkah[i].$2,
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),

          // Blok 3 - kategori custom dicek sebelum model.
          Obx(() => _Label(locale.tr('ai_custom_label'))),
          const SizedBox(height: 12),
          _KartuTeks(isi: blokKategoriCustom),
          const SizedBox(height: 8),

          // Blok 4 - angka resmi.
          Obx(() => _Label(locale.tr('ai_number_label'))),
          const SizedBox(height: 12),
          _KartuDaftar(items: blokAngkaResmi),
          const SizedBox(height: 8),

          // Blok 5 - fitur yang jalan di HP.
          Obx(() => _Label(locale.tr('ai_feature_label'))),
          const SizedBox(height: 12),
          _KartuDaftar(items: blokFiturOnDevice),
          const SizedBox(height: 8),

          // Blok 6 - batas kejujuran, dua paragraf.
          Obx(() => _Label(locale.tr('ai_limit_label'))),
          const SizedBox(height: 12),
          for (final paragraf in blokBatasKejujuran) ...[
            _KartuTeks(isi: paragraf),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),

          // Blok 7 - privasi (DESIGN L17 butir 4: card-tonal + perisai 24).
          Obx(() => _Label(locale.tr('ai_privacy_label'))),
          const SizedBox(height: 12),
          AppCard(
            key: const Key('kartu-privasi'),
            tonal: true,
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PastelIcon(
                  icon: Icons.shield_outlined,
                  color: AppColors.success,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Privasi Tanpa Kompromi',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        blokPrivasi,
                        style: teks.bodyMedium?.copyWith(
                          fontSize: 13,
                          height: 1.4,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // DESIGN L17 butir 6: text "Lihat kelola kategori" -> L18.
          InkWell(
            key: const Key('link-kelola-kategori'),
            onTap: () => Get.toNamed<dynamic>(AppRoutes.kelolaKategori),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
                color: AppColors.surface,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Obx(
                    () => Text(
                      locale.tr('ai_manage_category'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: scheme.primary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Judul blok: overline 11/700 letterSpacing 0.8.
class _Label extends StatelessWidget {
  const _Label(this.isi);

  final String isi;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 4),
        child: Text(
          isi,
          style: const TextStyle(
            fontSize: 11,
            letterSpacing: 0.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
      );
}

/// Kartu langkah (DESIGN L17 butir 3): `card-tonal`, pastel icon 40x40 + judul 16/600 +
/// isi 14. Ikon per langkah: baca / tebak / tanya.
class _KartuLangkah extends StatelessWidget {
  const _KartuLangkah({
    required this.langkah,
    required this.judul,
    required this.isi,
  });

  final int langkah;
  final String judul;
  final String isi;

  static const _ikon = <IconData>[
    Icons.psychology_outlined,
    Icons.auto_awesome_outlined,
    Icons.tune_outlined,
  ];

  static const _warna = <Color>[
    Color(0xFF3B82F6),
    Color(0xFF8B5CF6),
    Color(0xFFF59E0B),
  ];

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final idx = (langkah - 1).clamp(0, _ikon.length - 1);

    return AppCard(
      tonal: true,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PastelIcon(
            icon: _ikon[idx],
            color: _warna[idx],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  judul,
                  style: teks.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isi,
                  style: teks.bodyMedium?.copyWith(
                    height: 1.4,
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

/// Kartu teks polos: satu blok paragraf naskah.
class _KartuTeks extends StatelessWidget {
  const _KartuTeks({required this.isi});

  final String isi;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.all(16),
        child: Text(
          isi,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                height: 1.4,
              ),
        ),
      );
}

/// Kartu daftar bullet (blok angka resmi + fitur on-device).
class _KartuDaftar extends StatelessWidget {
  const _KartuDaftar({required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    items[i],
                    style: teks.bodyMedium?.copyWith(height: 1.35),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}