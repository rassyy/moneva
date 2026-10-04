import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/widgets/empty_state_view.dart';

/// L09 Tambah Transaksi - PLACEHOLDER (T08).
/// Cuma biar FAB Beranda (DESIGN L08 butir 8) sudah bisa dibuka dari sekarang;
/// isi form (segmented Keluar/Masuk, nominal, chip prediksi kategori AI,
/// tanggal + dompet) dikerjakan T09 - ganti isi widget ini.
class TambahTransaksiView extends StatelessWidget {
  const TambahTransaksiView({super.key});

  @override
  Widget build(BuildContext context) {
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
      body: const EmptyStateView(
        icon: Icons.edit_outlined,
        pesan: 'Form tambah transaksi lagi disiapkan.',
        sub: 'Menyusul di T09.',
      ),
    );
  }
}
