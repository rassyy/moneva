import 'package:flutter/material.dart';

import '../../core/widgets/empty_state_view.dart';

/// L07 Hasil Rencana Keuangan - placeholder di T06 (biar alur
/// L05 -> L06 -> L07 nyambung). Isi penuh: kalkulasi alokasi 6 bulan (T07).
class HasilRencanaView extends StatelessWidget {
  const HasilRencanaView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hasil Rencana Keuangan')),
      body: const EmptyStateView(
        icon: Icons.savings_outlined,
        pesan: 'Hasil rencana keuangan nyusul di T07.',
        sub: 'Alokasi per kategori muncul di sini.',
      ),
    );
  }
}
