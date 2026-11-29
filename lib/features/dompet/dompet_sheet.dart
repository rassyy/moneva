import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatter.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/konfirmasi_dialog.dart';
import 'dompet_controller.dart';
import 'dompet_model.dart';

/// Sheet tambah / edit dompet (DESIGN 5.12 + L14 butir 3-5):
/// handle 36x4, judul 16/600 + X 24, field "Nama dompet" (placeholder
/// "Misal: BCA", maks 20) + field "Saldo awal" (opsional), Primary
/// "Tambah Dompet" / "Simpan".
///
/// Mode edit nambahin dua kontrol L14 butir 3: switch "Jadikan default" dan
/// tombol "Hapus" (`danger`). Kalau cuma ada satu dompet, tombol hapus
/// nonaktif + teks "Dompet utama tidak bisa dihapus".
class DompetSheet extends StatefulWidget {
  const DompetSheet({super.key, required this.controller});

  final DompetController controller;

  @override
  State<DompetSheet> createState() => _DompetSheetState();
}

class _DompetSheetState extends State<DompetSheet> {
  late final TextEditingController _nama = TextEditingController(
    text: widget.controller.baris?.nama ?? '',
  );
  late final TextEditingController _saldo = TextEditingController(
    text: widget.controller.baris == null
        ? ''
        : formatRibuan(widget.controller.baris!.saldoAwal),
  );

  /// true kalau dompet ini(default) sudah jadi default - switch terkunci.
  late bool _default = widget.controller.baris?.isDefault ?? false;

  String? _error;
  bool _salin = false;

  @override
  void dispose() {
    _nama.dispose();
    _saldo.dispose();
    super.dispose();
  }

  void _ubahSaldo(String teks) {
    final angka = bacaNominal(teks);
    _saldo.text = formatRibuan(angka);
    _saldo.selection = TextSelection.collapsed(
      offset: _saldo.text.length,
    );
    setState(() => _error = null);
  }

  Future<void> _simpan() async {
    if (_salin) return;
    final nama = _nama.text;
    // Saldo opsional di sheet tambah: kosong = 0 (DESIGN L14 butir 4).
    final saldo = _saldo.text.trim().isEmpty ? 0.0 : bacaNominal(_saldo.text).toDouble();

    final errorNama = validasiNamaDompet(nama);
    if (errorNama != null) {
      setState(() => _error = errorNama);
      return;
    }
    final errorSaldo = validasiSaldoAwal(saldo);
    if (errorSaldo != null) {
      setState(() => _error = errorSaldo);
      return;
    }

    setState(() => _salin = true);
    final ok = await widget.controller.simpan(
      id: widget.controller.baris?.id,
      nama: nama,
      saldoAwal: saldo,
      jadikanDefault: _default,
    );
    if (!mounted) return;
    setState(() => _salin = false);
    if (!ok) {
      setState(() => _error = widget.controller.pesanValidasi);
      return;
    }

    Get.back();
    Get.snackbar(
      'Dompet tersimpan',
      'Saldo & daftar dompet udah diperbarui.',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(milliseconds: 2500),
    );
  }

  Future<void> _hapus() async {
    final baris = widget.controller.baris;
    if (baris == null) return;

    // DESIGN L14 butir 5: dompet berisi transaksi -> dialog jelas, transaksi
    // dipindah ke dompet default, bukan dihapus.
    final punyaTransaksi = baris.jumlahTransaksi > 0;
    final tujuan = widget.controller.defaultDompet?.nama ?? 'Dompet Utama';

    final isi = punyaTransaksi
        ? 'Dompet ini punya ${baris.jumlahTransaksi} transaksi. '
            'Transaksinya dipindah ke $tujuan sebelum dihapus?'
        : 'Dompet ${baris.nama} akan dihapus. Transaksi kamu tetap aman.';

    final ya = await konfirmasiDialog(
      context,
      judul: punyaTransaksi ? 'Dompet masih dipakai?' : 'Hapus dompet?',
      isi: isi,
      labelAksi: 'Hapus',
      bahaya: true,
    );
    if (!ya) return;

    final ok = await widget.controller.hapus(baris.id);
    if (!mounted || !ok) return;

    Get.back();
    Get.snackbar(
      'Dompet dihapus',
      punyaTransaksi ? 'Transaksi dipindah ke $tujuan.' : baris.nama,
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(milliseconds: 2500),
      mainButton: TextButton(
        onPressed: () async {
          await widget.controller.undoHapus();
          Get.closeCurrentSnackbar();
          Get.snackbar(
            'Hapus dibatalkan',
            'Dompet ${baris.nama} dikembalikan.',
            snackPosition: SnackPosition.BOTTOM,
            duration: const Duration(milliseconds: 2000),
          );
        },
        child: const Text(
          'Urungkan',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final modeEdit = widget.controller.modeEdit;
    final barisEdit = widget.controller.baris;
    final bolehHapus = bolehHapusDompet(
      jumlahDompet: widget.controller.ringkas.jumlah,
      isDefault: barisEdit?.isDefault ?? false,
    );

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          10,
          20,
          24 + MediaQuery.of(context).viewInsets.bottom,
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
                      modeEdit ? 'Ubah Dompet' : 'Tambah Dompet',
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
              const SizedBox(height: 8),

              AppTextField(
                key: const Key('field-nama-dompet'),
                label: 'Nama dompet',
                hint: 'Misal: BCA',
                controller: _nama,
                maxLenght: maksPanjangNamaDompet,
                onChanged: (_) => setState(() => _error = null),
                errorText: _error,
              ),
              AppTextField(
                key: const Key('field-saldo-awal'),
                label: 'Saldo awal',
                hint: modeEdit ? '500.000' : '0 (opsional)',
                controller: _saldo,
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
                onChanged: _ubahSaldo,
              ),

              if (barisEdit != null) _barisDefault(context, barisEdit),
              const SizedBox(height: 8),
              AppButton(
                key: const Key('tombol-simpan-dompet'),
                label: modeEdit ? 'Simpan' : 'Tambah Dompet',
                loading: _salin,
                onPressed: _simpan,
              ),

              if (barisEdit != null) ...[
                const SizedBox(height: 8),
                AppButton(
                  label: 'Hapus Dompet',
                  variant: AppButtonVariant.danger,
                  onPressed: bolehHapus ? _hapus : null,
                ),
                const SizedBox(height: 4),
                Center(
                  child: Text(
                    bolehHapus
                        ? 'Dompet ini bisa dihapus'
                        : alasanTidakBisaHapus(
                            jumlahDompet: widget.controller.ringkas.jumlah,
                          ),
                    style: teks.bodySmall?.copyWith(
                      fontSize: 12,
                      color: bolehHapus
                          ? AppColors.textSecondary
                          : AppColors.textDisabled,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Switch "Jadikan default" (L14 butir 3). Default yang sekarang aktif
  /// terkunci - ganti default lewat dompet lain, jadi tidak ada dua default.
  Widget _barisDefault(BuildContext context, BarisDompet baris) {
    final teks = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Jadikan default',
                style: teks.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Switch(
              key: const Key('switch-default'),
              value: _default,
              onChanged:
                  baris.isDefault ? null : (v) => setState(() => _default = v),
            ),
          ],
        ),
        if (baris.isDefault)
          Text(
            'Dompet ini jadi tujuan transaksi yang dipindah. '
            'Pilih dompet lain untuk ganti.',
            style: teks.bodySmall?.copyWith(fontSize: 12),
          ),
      ],
    );
  }
}
