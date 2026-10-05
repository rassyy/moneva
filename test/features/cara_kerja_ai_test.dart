// T17 - L17 Cara Kerja AI:
// - 7 blok naskah final dari docs/content/l17_teks_ai.md tampil apa adanya
//   (angka 1.360 / 95,2 persen / 60 persen / 42 transaksi dikunci)
// - blok "Catatan internal" tidak tampil di layar
// - label kerangka ikut Bahasa Tampilan aktif (kamus minimal)
// - stack screen tanpa bottom nav, styling DESIGN L17 (card-tonal, ikon 32,
//   judul 16/600, isi 14, keterangan 12)
// - akses: L13 menu "Cara Kerja AI" dan info kecil di bawah label
//   "AI: {kategori}" di L09

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:moneva/ai/ai_service.dart';
import 'package:moneva/core/bindings/app_binding.dart';
import 'package:moneva/core/locale/locale_controller.dart';
import 'package:moneva/core/routes/app_pages.dart';
import 'package:moneva/core/routes/app_routes.dart';
import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/widgets/app_card.dart';
import 'package:moneva/core/widgets/main_bottom_nav.dart';
import 'package:moneva/data/database/db_helper.dart';
import 'package:moneva/features/ai_ui/cara_kerja_ai_teks.dart';
import 'package:moneva/features/ai_ui/cara_kerja_ai_view.dart';
import 'package:moneva/features/kategori/kategori_view.dart';
import 'package:moneva/features/profil/profil_view.dart';
import 'package:moneva/features/transaksi/tambah_transaksi_controller.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late DbHelper helper;

/// Layar tinggi (500x2600) supaya seluruh isi L17 (7 blok) sekaligus terbuild
/// tanpa scroll - naskah final harus bisa dicek utuh dalam satu frame.
Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(500, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    GetMaterialApp(
      theme: AppTheme.build('teal'),
      initialRoute: AppRoutes.shell,
      getPages: appPages,
      initialBinding: AppBinding(),
      defaultTransition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 250),
    ),
  );
}

Future<void> _tungguMuat(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump();
}

Future<void> _bukaL17(WidgetTester tester) async {
  Get.toNamed<void>(AppRoutes.caraKerjaAi);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pump();
}

Future<void> _bukaTabProfil(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(MonevaBottomNav),
      matching: find.byIcon(Icons.person_outline),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    helper = await DbHelper.open(path: inMemoryDatabasePath);
    Get.put<DbHelper>(helper);
    await helper.userDao.tamu();
  });

  tearDown(() async {
    await helper.close();
    Get.reset();
  });

  group('naskah L17', () {
    test('7 blok isi ada dan tidak kosong', () {
      expect(blokPembuka, isNotEmpty);
      expect(blokLangkah, hasLength(3));
      expect(blokKategoriCustom, isNotEmpty);
      expect(blokAngkaResmi, hasLength(4));
      expect(blokFiturOnDevice, hasLength(4));
      expect(blokBatasKejujuran, hasLength(2));
      expect(blokPrivasi, isNotEmpty);
    });

    test('angka resmi terkunci di naskah (1.360 / 95,2 / 60 / 42)', () {
      final semua = [
        blokPembuka,
        ...blokLangkah.map((l) => '${l.$1} ${l.$2}'),
        blokKategoriCustom,
        ...blokAngkaResmi,
        ...blokFiturOnDevice,
        ...blokBatasKejujuran,
        blokPrivasi,
      ].join(' ');

      expect(semua, contains('1.360'));
      expect(semua, contains('95,2 persen'));
      expect(semua, contains('60 persen'));
      expect(semua, contains('42 transaksi'));
    });

    test('blok "Catatan internal" tidak ikut ke naskah layar', () {
      final semua = [
        blokPembuka,
        ...blokLangkah.map((l) => '${l.$1} ${l.$2}'),
        blokKategoriCustom,
        ...blokAngkaResmi,
        ...blokFiturOnDevice,
        ...blokBatasKejujuran,
        blokPrivasi,
      ].join(' ');

      expect(semua.toLowerCase(), isNot(contains('catatan internal')));
      expect(semua.toLowerCase(), isNot(contains('held out')));
      expect(
        semua,
        isNot(contains('42 transaksi yang tidak dipakai untuk melatih model')),
      );
    });
  });

  group('tampilan L17', () {
    testWidgets('7 blok tampil, angka resmi utuh', (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaL17(tester);

      expect(find.byType(CaraKerjaAiView), findsOneWidget);
      expect(find.byKey(const Key('daftar-cara-kerja-ai')), findsOneWidget);

      // Blok 1 - pembuka.
      expect(
        find.text(blokPembuka),
        findsOneWidget,
        reason: 'naskah pembuka apa adanya',
      );

      // Blok 2 - 3 langkah: judul + isi tiap langkah.
      for (final langkah in blokLangkah) {
        expect(find.text(langkah.$1), findsOneWidget);
        expect(find.text(langkah.$2), findsOneWidget);
      }

      // Blok 3 - kategori custom.
      expect(find.text(blokKategoriCustom), findsOneWidget);

      // Blok 4 - angka resmi.
      for (final angka in blokAngkaResmi) {
        expect(find.text(angka), findsOneWidget);
      }

      // Blok 5 - fitur on-device.
      for (final fitur in blokFiturOnDevice) {
        expect(find.text(fitur), findsOneWidget);
      }

      // Blok 6 - batas kejujuran.
      for (final paragraf in blokBatasKejujuran) {
        expect(find.text(paragraf), findsOneWidget);
      }

      // Blok 7 - privasi.
      expect(find.byKey(const Key('kartu-privasi')), findsOneWidget);
      expect(find.text(blokPrivasi), findsOneWidget);
      expect(find.byIcon(Icons.shield_outlined), findsOneWidget);
    });

    testWidgets('styling DESIGN L17: top bar, card-tonal, tanpa bottom nav',
        (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaL17(tester);

      expect(find.text('Cara kerja MONEVA'), findsWidgets);
      expect(find.byType(BackButton), findsOneWidget);
      expect(find.byType(MonevaBottomNav), findsNothing);

      // Kartu langkah: 3 kartu tonal + kartu custom + kartu angka + fitur
      // + 2 paragraf kejujuran + privasi = 9 kartu tonal/tebal.
      expect(find.byType(AppCard), findsWidgets);
      final tonal = tester
          .widgetList<AppCard>(find.byType(AppCard))
          .where((c) => c.tonal)
          .length;
      expect(tonal, greaterThanOrEqualTo(4), reason: 'card-tonal dipakai');
    });

    testWidgets('link bawah "Lihat kelola kategori" -> L18', (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaL17(tester);

      expect(find.text('Lihat kelola kategori'), findsOneWidget);

      await tester.tap(find.byKey(const Key('link-kelola-kategori')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(find.byType(KategoriView), findsOneWidget);
    });

    testWidgets('scroll sampai bawah: blok terakhir bisa dibaca', (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaL17(tester);

      await tester.scrollUntilVisible(
        find.byKey(const Key('kartu-privasi')),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(blokPrivasi), findsOneWidget);
    });
  });

  group('bahasa L17', () {
    testWidgets('label kerangka ikut Bahasa Tampilan aktif', (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaL17(tester);

      final locale = Get.find<LocaleController>();
      expect(locale.bahasa.value, 'id-santai');
      expect(find.text('Cara kerja MONEVA'), findsWidgets);
      expect(find.text('Cara kerjanya, 3 langkah'), findsOneWidget);
      expect(find.text('Angka resmi'), findsOneWidget);
      expect(find.text('Privasi'), findsOneWidget);
      expect(find.text('Fitur yang jalan di HP'), findsOneWidget);

      // Ganti ke English -> judul layar ikut berubah, isi naskah tetap.
      locale.pilih('en');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('How MONEVA Works'), findsWidgets);
      expect(find.text('How it works, 3 steps'), findsOneWidget);
      expect(
        find.text(blokPembuka),
        findsOneWidget,
        reason: 'isi naskah tidak diterjemahkan',
      );
    });

    test('kamus L17 lengkap di 3 bahasa', () {
      const kunci = [
        'ai_title',
        'ai_step_label',
        'ai_custom_label',
        'ai_number_label',
        'ai_feature_label',
        'ai_limit_label',
        'ai_privacy_label',
        'ai_manage_category',
        'ai_why_link',
      ];
      for (final kode in ['id-santai', 'id-formal', 'en']) {
        expect(
          LocaleController.daftar.map((d) => d.$1),
          contains(kode),
          reason: 'kode bahasa $kode harus terdaftar',
        );
        for (final key in kunci) {
          expect(
            LocaleController.punyaKey(kode, key),
            isTrue,
            reason: 'key "$key" wajib ada di "$kode" (DESIGN 8.2)',
          );
        }
      }
    });
  });

  group('akses L17', () {
    testWidgets('dari L13 menu "Cara Kerja AI"', (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabProfil(tester);

      expect(find.byType(ProfilView), findsOneWidget);
      await tester.tap(find.text('Cara Kerja AI'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(find.byType(CaraKerjaAiView), findsOneWidget);
      expect(find.text('Cara kerja MONEVA'), findsWidgets);
    });

    testWidgets('dari L09: info kecil di bawah label AI', (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);

      // Buka L09 dan paksa label prediksi AI muncul (model tidak dimuat di
      // test host, jadi state-nya diisi manual lewat controller).
      Get.toNamed<void>(AppRoutes.tambahTransaksi);
      await tester.pump();
      await _tungguMuat(tester);
      final c = Get.find<TambahTransaksiController>();
      c.labelAi.value = 'AI: Makanan & Minuman (92%)';
      await tester.pump();

      expect(find.text('AI: Makanan & Minuman (92%)'), findsOneWidget);
      expect(find.byKey(const Key('link-cara-kerja-ai')), findsOneWidget);

      await tester.tap(find.byKey(const Key('link-cara-kerja-ai')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();

      expect(find.byType(CaraKerjaAiView), findsOneWidget);
    });

    testWidgets('L09: link info kecil ikut Bahasa Tampilan', (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);

      Get.find<LocaleController>().pilih('en');
      Get.toNamed<void>(AppRoutes.tambahTransaksi);
      await tester.pump();
      await _tungguMuat(tester);
      final c = Get.find<TambahTransaksiController>();
      c.labelAi.value = 'AI: Makanan & Minuman (92%)';
      await tester.pump();

      expect(
        find.text('Why is it like this? See how MONEVA works'),
        findsOneWidget,
      );
    });

    testWidgets('back dari L17 kembali ke layar asal', (tester) async {
      await _pumpApp(tester);
      await _tungguMuat(tester);
      await _bukaTabProfil(tester);

      await tester.tap(find.text('Cara Kerja AI'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump();
      expect(find.byType(CaraKerjaAiView), findsOneWidget);

      final kembali = await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(kembali, isTrue);
      expect(find.byType(CaraKerjaAiView), findsNothing);
      expect(find.byType(ProfilView), findsOneWidget);
    });
  });

  group('kontrak AI', () {
    test('label klaster tidak pernah muncul di naskah L17', () {
      final semua = [
        blokPembuka,
        ...blokLangkah.map((l) => '${l.$1} ${l.$2}'),
        blokKategoriCustom,
        ...blokAngkaResmi,
        ...blokFiturOnDevice,
        ...blokBatasKejujuran,
        blokPrivasi,
      ].join(' ').toLowerCase();

      for (final klaster in ['cluster', 'klaster', 'kmeans', 'k-means']) {
        expect(semua, isNot(contains(klaster)), reason: 'PRD bagian 8');
      }
    });

    test('batas keyakinan 60 persen konsisten dengan kontrak AiService', () {
      // Nilai threshold AiService 0.60 = 60 persen yang tertulis di naskah.
      expect(kConfidenceMin, 0.60);
      expect('${(kConfidenceMin * 100).round()} persen', '60 persen');
      expect(blokLangkah[2].$2, contains('60 persen'));
    });
  });
}