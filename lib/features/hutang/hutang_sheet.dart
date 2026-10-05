import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatter.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/konfirmasi_dialog.dart';
import 'hutang_controller.dart';
import 'hutang_model.dart';

/// Sheet tambah / ubah hutang-piutang (DESIGN 5.12 + L16 butir 5):
/// handle 36x4, judul 16/600 + X 24, segmen Jenis (Piutang / Hutang),
/// field "Nama orang", field "Nominal", tombol "Simpan".
///
/// Field "Catatan" sengaja tidak ada: tabel t_hutang_piutang (PRD bagian 5)
/// tidak punya kolom catatan, dan DESIGN L16 butir 5 menyebutkannya sebagai
/// input opsional sementara butir 4 memakainya untuk baris daftar. Menambah
/// kolom berarti mengubah skema PRD, jadi teks baris daftar memakai tanggal
/// jatuh tempo sebagai subteks - yang memang data yang benar-benar ada.
class HutangSheet extends StatefulWidget {
  const HutangSheet({super.key, required this.controller});

  final HutangController controller;

  @override
  State<HutangSheet> createState() => _HutangSheetState();
}

class _HutangSheetState extends State<HutangSheet> {
  late final TextEditingController _nama = TextEditingController(
    text: widget.controller.baris?.namaPihak ?? '',
  );
  late final TextEditingController _nominal = TextEditingController(
    text: widget.controller.baris == null
        ? ''
        : formatRibuan(widget.controller.baris!.nominal),
  );

  /// Jenis aktif: default ikut tab L16 (buka dari tab Harus Terima -> Piutang).
  late String _arah = widget.controller.baris?.arah ?? widget.controller.arahAktif;

  /// Tanggal jatuh tempo. Default 14 hari dari sekarang supaya form cepat
  /// terisi tapi user tetap bisa diubah.
  late DateTime? _jatuhTempo = _jatuhTempoAwal();

  String? _error;

  /// true selama [HutangController.simpan] berjalan - tombol jadi spinner.
  bool _salin = false;

  DateTime? _jatuhTempoAwal() {
    final awal = widget.controller.baris?.tanggalJatuhTempo;
    if (awal != null && awal.isNotEmpty) {
      final t = DateTime.tryParse(awal);
      if (t != null) return t;
    }
    return DateTime.now().add(const Duration(days: 14));
  }

  @override
  void dispose() {
    _nama.dispose();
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

  Future<void> _pilihTanggal() async {
    final sekarang = DateTime.now();
    final awal = _jatuhTempo ?? sekarang.add(const Duration(days: 14));

    final pilih = await showDatePicker(
      context: context,
      initialDate: awal.isBefore(sekarang) ? sekarang : awal,
      firstDate: DateTime(sekarang.year - 1),
      lastDate: DateTime(sekarang.year + 5),
      helpText: 'Tanggal jatuh tempo',
    );
    if (pilih == null || !mounted) return;

    setState(() {
      _jatuhTempo = pilih;
      _error = null;
    });
  }

  Future<void> _simpan() async {
    if (_salin) return;

    setState(() => _salin = true);
    final ok = await widget.controller.simpan(
      id: widget.controller.baris?.id,
      arah: _arah,
      nama: _nama.text,
      nominal: bacaNominal(_nominal.text).toDouble(),
      jatuhTempo: _jatuhTempo,
    );
    if (!mounted) return;
    setState(() => _salin = false);
    if (!ok) {
      setState(() => _error = widget.controller.pesanValidasi);
      return;
    }

    Get.back();
    Get.snackbar(
      widget.controller.modeEdit ? 'Data diperbarui' : 'Tersimpan',
      widget.controller.modeEdit
          ? 'Perubahan sudah masuk daftar.'
          : 'Pengingat jatuh tempo sudah dibuat.',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(milliseconds: 2500),
    );
  }

  /// Dialog konfirmasi hapus (kartu task T15: hapus pakai dialog).
  Future<void> _konfirmasiHapus() async {
    final baris = widget.controller.baris;
    if (baris == null) return;

    final ya = await konfirmasiDialog(
      context,
      judul: 'Hapus catatan ini?',
      isi: '${baris.namaPihak} dihapus dari daftar. Kartu hutang di Beranda '
          'ikut diperbarui.',
      labelAksi: 'Hapus',
      bahaya: true,
    );
    if (!ya) return;

    final ok = await widget.controller.hapus(baris.id);
    if (!mounted || !ok) return;

    Get.back();
    Get.snackbar(
      'Dihapus',
      '${baris.namaPihak} tidak ada di daftar lagi.',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(milliseconds: 2500),
    );
  }

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final modeEdit = widget.controller.modeEdit;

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
                      modeEdit ? 'Ubah Catatan' : 'Tambah Hutang Piutang',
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

              // Segmen Jenis (butir 5).
              SegmentedButton<String>(
                key: const Key('segmen-jenis'),
                segments: const [
                  ButtonSegment(
                    value: arahPiutang,
                    label: Text('Piutang'),
                    icon: Icon(Icons.call_received, size: 16),
                  ),
                  ButtonSegment(
                    value: arahHutang,
                    label: Text('Hutang'),
                    icon: Icon(Icons.call_made, size: 16),
                  ),
                ],
                selected: {_arah},
                onSelectionChanged: (v) => setState(() {
                  _arah = v.first;
                  _error = null;
                }),
              ),
              const SizedBox(height: 12),

              AppTextField(
                key: const Key('field-nama-pihak'),
                label: 'Nama orang',
                hint: _arah == arahPiutang ? 'Misal: Rani' : 'Misal: Bram',
                controller: _nama,
                maxLenght: 40,
                onChanged: (_) => setState(() => _error = null),
                errorText: _error,
              ),
              AppTextField(
                key: const Key('field-nominal-hutang'),
                label: 'Nominal',
                // Hint bukan "500.000": kalau hint sama persis dengan nilai
                // yang diketik, teks-nya dobel di tree dan ambigu di test.
                hint: '0',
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
              ),

              // Tanggal jatuh tempo - wajib (kartu task T15).
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tanggal jatuh tempo',
                    style: teks.labelSmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  InkWell(
                    key: const Key('field-jatuh-tempo'),
                    onTap: _pilihTanggal,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 56,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _error != null
                              ? AppColors.danger
                              : AppColors.border,
                          width: _error != null ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _jatuhTempo == null
                                  ? 'Pilih tanggal'
                                  : tanggalPanjang(
                                      _jatuhTempo!.toIso8601String(),
                                    ),
                              style: teks.bodyMedium,
                            ),
                          ),
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
              ),

              const SizedBox(height: 16),
              AppButton(
                key: const Key('tombol-simpan-hutang'),
                label: 'Simpan',
                loading: _salin,
                onPressed: _simpan,
              ),
              if (modeEdit) ...[
                const SizedBox(height: 8),
                AppButton(
                  label: 'Hapus Catatan',
                  variant: AppButtonVariant.danger,
                  onPressed: _konfirmasiHapus,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
