import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Dialog konfirmasi (DESIGN.md 5.13): lebar max 320, radius 16, padding 24,
/// judul 16/600, isi 14 `text-secondary`, tombol horizontal (Batal + aksi).
/// Dipakai L11 hapus transaksi, L13 ganti status / ulang kuis / keluar.
/// [bahaya] bikin tombol aksi merah (`danger`), default `primary`.
Future<bool> konfirmasiDialog(
  BuildContext context, {
  required String judul,
  required String isi,
  required String labelAksi,
  String labelBatal = 'Batal',
  bool bahaya = false,
}) async {
  final hasil = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final teks = Theme.of(ctx).textTheme;

      return Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(judul, style: teks.titleMedium),
                const SizedBox(height: 8),
                Text(
                  isi,
                  style: teks.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: Text(labelBatal),
                    ),
                    const SizedBox(width: 8),
                    // Flexible biar label panjang ("Ganti Status") tidak
                    // bikin dialog overflow di layar sempit / font besar.
                    Flexible(
                      child: TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: bahaya
                              ? AppColors.danger
                              : teks.labelLarge?.color,
                        ),
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: Text(
                          labelAksi,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  return hasil == true;
}