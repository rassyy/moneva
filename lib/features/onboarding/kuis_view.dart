import 'package:flutter/material.dart';

import '../../core/widgets/empty_state_view.dart';

/// L04 Kuis Onboarding - placeholder di T04 (biar alur L03 -> L04 nyambung).
/// Isi penuh: template 12 soal, progres, simpan bertahap (task T05).
class KuisView extends StatelessWidget {
  const KuisView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kuis Keuangan')),
      body: const EmptyStateView(
        icon: Icons.quiz_outlined,
        pesan: 'Kuis 12 soal nyusul di T05.',
        sub: 'Pertanyaan pertama muncul di sini.',
      ),
    );
  }
}
