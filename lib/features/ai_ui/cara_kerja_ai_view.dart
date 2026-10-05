import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/locale/locale_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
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
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          // Blok 1 - kalimat pembuka.
          Text(
            blokPembuka,
            style: teks.bodyMedium?.copyWith(
              fontSize: 14,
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
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.shield_outlined, size: 24, color: scheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(blokPrivasi, style: teks.bodyMedium),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // DESIGN L17 butir 6: text "Lihat kelola kategori" -> L18.
          GestureDetector(
            key: const Key('link-kelola-kategori'),
            onTap: () => Get.toNamed<dynamic>(AppRoutes.kelolaKategori),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Obx(() => Text(
                      locale.tr('ai_manage_category'),
                      style: teks.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: scheme.primary,
                      ),
                    )),
                Icon(
                  Icons.chevron_right,
                  size: 16,
                  color: scheme.primary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Judul blok: overline 10/600 tracking +0.5 (DESIGN 3.5).
class _Label extends StatelessWidget {
  const _Label(this.isi);

  final String isi;

  @override
  Widget build(BuildContext context) => Text(
        isi,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 10,
              letterSpacing: 0.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
      );
}

/// Kartu langkah (DESIGN L17 butir 3): `card-tonal`, ikon 32 + judul 16/600 +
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
    Icons.manage_search_outlined,
    Icons.auto_awesome_outlined,
    Icons.pan_tool_alt_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;

    return AppCard(
      tonal: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _ikon[(langkah - 1).clamp(0, _ikon.length - 1)],
            size: 32,
            color: scheme.primary,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(judul, style: teks.titleMedium),
                const SizedBox(height: 4),
                Text(isi, style: teks.bodyMedium),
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
        child: Text(isi, style: Theme.of(context).textTheme.bodyMedium),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(items[i], style: teks.bodyMedium)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}