import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:moneva/core/theme/app_theme.dart';
import 'package:moneva/core/widgets/app_button.dart';
import 'package:moneva/core/widgets/empty_state_view.dart';
import 'package:moneva/core/widgets/error_state_view.dart';
import 'package:moneva/core/widgets/offline_strip.dart';
import 'package:moneva/core/widgets/skeleton.dart';

Widget _bungkus(Widget child) {
  return MaterialApp(
    theme: AppTheme.build('teal'),
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('state loading: skeleton kotak shimmer tampil', (tester) async {
    await tester.pumpWidget(_bungkus(const SkeletonBox(tinggi: 88)));

    expect(find.byType(SkeletonBox), findsOneWidget);
    expect(tester.getSize(find.byType(SkeletonBox)).height, 88);
  });

  testWidgets('state kosong: ilustrasi, teks, tombol aksi jalan',
      (tester) async {
    var dipencet = false;
    await tester.pumpWidget(
      _bungkus(
        EmptyStateView(
          icon: Icons.receipt_long_outlined,
          pesan: 'Belum ada transaksi',
          sub: 'Catat yang pertama',
          aksiLabel: 'Tambah',
          onAksi: () => dipencet = true,
        ),
      ),
    );

    expect(find.byIcon(Icons.receipt_long_outlined), findsOneWidget);
    expect(find.text('Belum ada transaksi'), findsOneWidget);
    expect(find.text('Catat yang pertama'), findsOneWidget);

    await tester.tap(find.text('Tambah'));
    await tester.pump(const Duration(milliseconds: 150));

    expect(dipencet, isTrue);
  });

  testWidgets('state error: pesan + tombol Coba lagi memanggil retry',
      (tester) async {
    var cobaLagi = false;
    await tester.pumpWidget(
      _bungkus(
        ErrorStateView(onRetry: () => cobaLagi = true),
      ),
    );

    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.text('Data belum bisa dimuat'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pump(const Duration(milliseconds: 150));

    expect(cobaLagi, isTrue);
  });

  testWidgets('state offline: strip setinggi 24 dengan teksnya',
      (tester) async {
    await tester.pumpWidget(_bungkus(const OfflineStrip()));

    expect(find.text('Lagi offline, data nyusul.'), findsOneWidget);
    expect(tester.getSize(find.byType(OfflineStrip)).height, 24);
  });

  // T20: state offline wajib menjelaskan bahwa data bisa belum terbaru,
  // di samping naskah DESIGN 8.2 yang tetap dipertahankan.
  testWidgets('state offline: penjelasan data mungkin belum terbaru',
      (tester) async {
    await tester.pumpWidget(_bungkus(const OfflineStrip()));

    expect(find.text(OfflineStrip.catatanTambahan), findsOneWidget);
    expect(find.text('Data mungkin belum terbaru.'), findsOneWidget);
    expect(tester.getSize(find.byType(OfflineStrip)).height, 24);
  });

  testWidgets('tombol disabled pakai gaya nonaktif', (tester) async {
    await tester.pumpWidget(
      _bungkus(
        AppButton(label: 'Masuk', onPressed: null),
      ),
    );

    final tombol = tester.widget<Container>(
      find.descendant(
        of: find.byType(AppButton),
        matching: find.byType(Container),
      ),
    );
    final dekor = tombol.decoration! as BoxDecoration;
    expect(dekor.color, const Color(0xFFE2E8F0));
  });
}
