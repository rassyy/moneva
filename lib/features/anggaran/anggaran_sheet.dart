import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatter.dart';
import '../../core/utils/validasi.dart';
import '../../core/utils/ikon_kategori.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_chip.dart';
import '../../core/widgets/app_text_field.dart';
import '../home/ringkas_bulan.dart';
import 'anggaran_controller.dart';

/// Sheet "Ubah batas" / "Tambah batas" (DESIGN 5.12 + L12 butir 6):
/// handle 36x4, judul 16/600 + X 24, nominal dengan stepper cepat
/// (+10.000 / -10.000), tombol "Simpan".
/// Mode tambah: pilih kategori dulu (chip). Mode edit: kategori terkunci.
class AnggaranSheet extends StatefulWidget {
  const AnggaranSheet({super.key, required this.controller});

  final AnggaranController controller;

  @override
  State<AnggaranSheet> createState() => _AnggaranSheetState();
}

class _AnggaranSheetState extends State<AnggaranSheet> {
  late final TextEditingController _nominal = TextEditingController(
    text: widget.controller.baris == null
        ? ''
        : formatRibuan(widget.controller.baris!.batas),
  );
  late int? _kategoriId = widget.controller.kategoriTerpilih;
  bool _salin = false;

  /// Kategori yang belum punya batas di periode ini (buat mode tambah).
  late final List<Map<String, Object?>> _pilihan =
      widget.controller.kategoriOpsi.where((k) {
    final id = (k['id'] as num?)?.toInt() ?? -1;
    if (id == _kategoriId) return true;
    for (final b in widget.controller.ringkas.baris) {
      if (b.kategoriId == id) return false;
    }
    return true;
  }).toList();

  String? _error;

  @override
  void dispose() {
    _nominal.dispose();
    super.dispose();
  }

  void _ubahNominal(String teks) {
    final angka = bacaNominal(teks);
    _nominal.text = formatRibuan(angka);
    _nominal.selection = TextSelection.collapsed(
      offset: _nominal.text.length,
    );
    setState(() => _error = null);
  }

  /// Stepper +/-10.000 tidak boleh melewati batas 2 miliar (T19) - jadi
  /// tombol + diam sendiri di batas, bukan memaksa user salah ketik.
  void _step(int delta) {
    final angka = (bacaNominal(_nominal.text) + delta)
        .clamp(0, kMaksNominal.round())
        .toInt();
    _nominal.text = formatRibuan(angka);
    setState(() => _error = null);
  }

  Future<void> _simpan() async {
    if (_salin) return;
    final kategori = _kategoriId;
    final batas = bacaNominal(_nominal.text).toDouble();

    // Validasi (T19): kategori wajib + batas > 0, maks 2 miliar.
    // Pesan inline di bawah field, bukan snackbar (DESIGN 5.2).
    if (kategori == null || kategori <= 0) {
      setState(() => _error = 'Kategori wajib dipilih');
      return;
    }
    final eBatas = validasiNominal(batas, label: 'Batas');
    if (eBatas != null) {
      setState(() => _error = eBatas);
      return;
    }

    setState(() => _salin = true);
    final ok = await widget.controller.simpanBatas(
      kategoriId: kategori,
      batas: batas,
    );
    if (!mounted) return;
    setState(() => _salin = false);
    if (!ok) return;

    Get.back();
    Get.snackbar(
      'Batas tersimpan',
      'Anggaran ${widget.controller.labelPeriode} udah diperbarui.',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(milliseconds: 2500),
    );
  }

  Future<void> _hapus() async {
    final baris = widget.controller.baris;
    if (baris == null) return;
    final ok = await widget.controller.hapusBatas(baris.anggaranId);
    if (!mounted) return;
    if (!ok) return;

    Get.back();
    Get.snackbar(
      'Batas dihapus',
      '${baris.nama} ga dibatasi bulan ini.',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(milliseconds: 2500),
    );
  }

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final modeEdit = widget.controller.baris != null;

    final saran = widget.controller.saranUntuk(_kategoriId);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle 36x4 (DESIGN 5.12).
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      modeEdit ? 'Ubah Batas Anggaran' : 'Tambah Batas Anggaran',
                      style: teks.titleMedium,
                    ),
                  ),
                  IconButton(
                    onPressed: Get.back,
                    icon: const Icon(Icons.close, size: 24),
                    tooltip: 'Tutup',
                  ),
                ],
              ),
              Text(
                'Periode ${widget.controller.labelPeriode}',
                style: teks.bodySmall?.copyWith(fontSize: 12),
              ),
              const SizedBox(height: 16),

              if (!modeEdit) ...[
                Text('Kategori', style: teks.labelSmall),
                const SizedBox(height: 8),
                AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final k in _pilihan)
                        AppChip(
                          label: k['nama']! as String,
                          icon: ikonDariKey((k['icon_key'] as String?) ?? ''),
                          warna: warnaDariHex(k['warna'] as String?),
                          variant: _kategoriId == (k['id'] as num?)?.toInt()
                              ? AppChipVariant.selected
                              : AppChipVariant.category,
                          onTap: () => setState(() {
                            _kategoriId = (k['id'] as num?)?.toInt();
                            _error = null;
                          }),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ] else
                AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(
                        ikonDariKey(widget.controller.baris!.iconKey),
                        size: 24,
                        color: warnaDariHex(widget.controller.baris!.warna),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        widget.controller.baris!.nama,
                        style: teks.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

              AppTextField(
                key: const Key('field-batas'),
                label: 'Batas per bulan',
                hint: '450.000',
                controller: _nominal,
                keyboardType: TextInputType.number,
                prefix: const Padding(
                  padding: EdgeInsets.only(right: 4),
                  child: Text(
                    'Rp',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                onChanged: _ubahNominal,
                errorText: _error,
                helperText: 'Pemakaian kategori ini dihitung dari transaksi keluar.',
              ),
              if (saran > 0) ...[
                const SizedBox(height: 8),
                // Pill saran kuis (T22): latar tema 15%, radius penuh,
                // tinggi 24. "Pakai" cuma salin ke field - simpan tetap
                // baca nilai yang sudah dikonfirmasi user.
                Container(
                  height: 24,
                  padding: const EdgeInsets.only(left: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          'Saran kuis: ${formatRupiah(saran)} / bulan',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _ubahNominal(formatRupiah(saran)),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.fromLTRB(6, 0, 6, 0),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: const Text('Pakai'),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  AppButton(
                    label: '-10.000',
                    variant: AppButtonVariant.outline,
                    expand: false,
                    onPressed: () => _step(-10000),
                  ),
                  const SizedBox(width: 8),
                  AppButton(
                    label: '+10.000',
                    variant: AppButtonVariant.outline,
                    expand: false,
                    onPressed: () => _step(10000),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              AppButton(
                label: 'Simpan',
                loading: _salin,
                onPressed: _simpan,
              ),
              if (modeEdit) ...[
                const SizedBox(height: 8),
                AppButton(
                  label: 'Hapus Batas',
                  variant: AppButtonVariant.text,
                  onPressed: _hapus,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}