import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/ikon_kategori.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_chip.dart';
import '../../core/widgets/app_text_field.dart';
import '../home/ringkas_bulan.dart' show warnaDariHex;
import 'kategori_controller.dart';
import 'kategori_model.dart';

/// Sheet tambah / edit kategori custom (DESIGN 5.12 + L18 butir 4):
/// handle 36x4, judul 16/600 + X 24, field "Nama kategori" (placeholder
/// "Misal: Kopi", maks 20), "Pilih ikon" grid 8 kolom (item 36, terpilih
/// latar `primary-container` + border 2 `primary`), "Kata kunci" (input +
/// Enter/tambah, chip dismissible, maks 20 kata), helper 12, Primary
/// "Simpan Kategori" (nonaktif selama nama kosong atau 0 kata kunci).
///
/// Mode edit memuat nilai lama (nama, ikon, warna, kata kunci).
class KategoriSheet extends StatefulWidget {
  const KategoriSheet({super.key, required this.controller});

  final KategoriController controller;

  @override
  State<KategoriSheet> createState() => _KategoriSheetState();
}

class _KategoriSheetState extends State<KategoriSheet> {
  late final TextEditingController _nama = TextEditingController(
    text: widget.controller.baris?.nama ?? '',
  );

  /// Input kata kunci yang lagi diketik (belum jadi chip).
  final TextEditingController _kata = TextEditingController();

  /// Kata kunci kategori ini (chip yang sudah jadi).
  late final List<String> _daftarKata = [
    ...?widget.controller.baris?.kataKunci,
  ];

  late String _ikon = widget.controller.baris?.iconKey.isNotEmpty == true
      ? widget.controller.baris!.iconKey
      : poolIkonCustom.first;

  late String _warna = widget.controller.baris?.warna.isNotEmpty == true
      ? widget.controller.baris!.warna.toUpperCase()
      : poolWarna.first;

  String? _error;
  bool _salin = false;

  @override
  void dispose() {
    _nama.dispose();
    _kata.dispose();
    super.dispose();
  }

  bool get _bisaSimpan =>
      _nama.text.trim().isNotEmpty &&
      _daftarKata.isNotEmpty &&
      _daftarKata.length <= maksKataKunci;

  /// Tambah kata dari input: Enter, koma, atau tombol "+". Kata di-rapikan
  /// (lowercase, spasi beruntun jadi satu, maks 20 karakter, tanpa duplikat).
  void _tambahKata([String? sumber]) {
    final mentah = sumber ?? _kata.text;
    final kata = rapikanKataKunci(mentah);
    _kata.clear();
    if (kata == null) {
      setState(() => _error = null);
      return;
    }
    if (_daftarKata.contains(kata)) {
      setState(() => _error = 'Kata itu sudah ada');
      return;
    }
    if (_daftarKata.length >= maksKataKunci) {
      setState(() => _error = 'Maksimal $maksKataKunci kata kunci');
      return;
    }
    setState(() {
      _daftarKata.add(kata);
      _error = null;
    });
  }

  void _hapusKata(String kata) => setState(() {
        _daftarKata.remove(kata);
        _error = null;
      });

  Future<void> _simpan() async {
    if (_salin || !_bisaSimpan) return;
    // Teks sisa di input keyword dihitung sebagai satu kata lagi.
    if (_kata.text.trim().isNotEmpty) _tambahKata();
    if (!_bisaSimpan) {
      setState(() => _error = _nama.text.trim().isEmpty
          ? 'Nama kategori wajib diisi'
          : 'Minimal 1 kata kunci');
      return;
    }

    setState(() => _salin = true);
    final ok = await widget.controller.simpan(
      id: widget.controller.baris?.id,
      nama: _nama.text,
      warna: _warna,
      iconKey: _ikon,
      kataKunci: List<String>.unmodifiable(_daftarKata),
    );
    if (!mounted) return;
    setState(() => _salin = false);
    if (!ok) {
      setState(() => _error = widget.controller.pesanValidasi);
      return;
    }

    Get.back();
    Get.snackbar(
      widget.controller.modeEdit ? 'Kategori diperbarui' : 'Kategori tersimpan',
      'MONEVA cek kata kunci ini dulu sebelum nebak sendiri.',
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
                      modeEdit ? 'Ubah Kategori' : 'Tambah Kategori',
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
                key: const Key('field-nama-kategori'),
                label: 'Nama kategori',
                hint: 'Misal: Kopi',
                controller: _nama,
                // Batas 20 karakter ditegakkan lewat validasi + pesan inline,
                // bukan maxLength - maxLength memotong diam-diam sehingga user
                // tidak pernah tahu kenapa namanya kepotong (T19).
                onChanged: (_) => setState(() => _error = null),
              ),
              const SizedBox(height: 8),

              _label('Pilih ikon', teks),
              const SizedBox(height: 8),
              _GridIkon(
                terpilih: _ikon,
                onPilih: (key) => setState(() => _ikon = key),
              ),
              const SizedBox(height: 16),

              _label('Warna kategori', teks),
              const SizedBox(height: 8),
              _GridWarna(
                terpilih: _warna,
                onPilih: (hex) => setState(() => _warna = hex),
              ),
              const SizedBox(height: 16),

              _label('Kata kunci', teks),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      key: const Key('field-kata-kunci'),
                      hint: 'kopi, Kopi Kenangan',
                      controller: _kata,
                      maxLenght: maksPanjangKataKunci,
                      onChanged: (_) => setState(() => _error = null),
                      // Enter di field = tambah kata kunci (setara tombol "+").
                      onSubmitted: (_) => _tambahKata(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Tombol tambah: Enter di field juga menambah kata.
                  GestureDetector(
                    key: const Key('tombol-tambah-kata'),
                    onTap: _tambahKata,
                    child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.add,
                        size: 24,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_daftarKata.isEmpty)
                Text(
                  'Belum ada kata kunci',
                  style: teks.bodySmall?.copyWith(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final k in _daftarKata)
                      AppChip(
                        key: Key('chip-kata-$k'),
                        label: k,
                        kecil: true,
                        variant: AppChipVariant.selected,
                        onDismiss: () => _hapusKata(k),
                      ),
                  ],
                ),
              const SizedBox(height: 8),
              SizedBox(
                height: 16,
                child: _error != null
                    ? Text(
                        _error!,
                        style: teks.bodySmall?.copyWith(
                          fontSize: 12,
                          color: AppColors.danger,
                        ),
                      )
                    : Text(
                        '${_daftarKata.length} dari $maksKataKunci kata kunci. '
                        'MONEVA cek kata kunci ini dulu sebelum nebak sendiri.',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: teks.bodySmall?.copyWith(fontSize: 12),
                      ),
              ),
              const SizedBox(height: 8),

              AppButton(
                key: const Key('tombol-simpan-kategori'),
                label: modeEdit ? 'Simpan Perubahan' : 'Simpan Kategori',
                loading: _salin,
                onPressed: _bisaSimpan ? _simpan : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Label field gaya overline 10/600 (DESIGN 3.5).
  Widget _label(String teks, TextTheme style) => Text(
        teks,
        style: style.labelSmall?.copyWith(
          fontSize: 10,
          letterSpacing: 0.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      );
}

/// Grid ikon L18 butir 4: 8 kolom, item 36, terpilih = latar
/// `primary-container` + border 2 `primary`. Ikon bawaan tidak ikut
/// (DESIGN bagian 9: tidak boleh dipakai ulang untuk kategori custom).
class _GridIkon extends StatelessWidget {
  const _GridIkon({required this.terpilih, required this.onPilih});

  final String terpilih;
  final ValueChanged<String> onPilih;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 36 * 5 + 8 * 4,
      child: GridView.builder(
        key: const Key('grid-ikon-kategori'),
        scrollDirection: Axis.vertical,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 8,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
        ),
        itemCount: poolIkonCustom.length,
        itemBuilder: (context, i) {
          final key = poolIkonCustom[i];
          final aktif = key == terpilih;
          return GestureDetector(
            key: Key('ikon-$key'),
            onTap: () => onPilih(key),
            child: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: aktif ? scheme.primaryContainer : AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: aktif ? scheme.primary : AppColors.border,
                  width: aktif ? 2 : 1,
                ),
              ),
              child: Icon(
                ikonDariKey(key),
                size: 20,
                color: aktif ? scheme.primary : AppColors.textSecondary,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Pemilih warna HEX: palet tetap (DESIGN 3.4 + status) + input hex manual
/// buat warna di luar palet.
class _GridWarna extends StatefulWidget {
  const _GridWarna({required this.terpilih, required this.onPilih});

  final String terpilih;
  final ValueChanged<String> onPilih;

  @override
  State<_GridWarna> createState() => _GridWarnaState();
}

class _GridWarnaState extends State<_GridWarna> {
  late final TextEditingController _hex = TextEditingController(
    text: widget.terpilih,
  );

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  void _terapkanHex(String mentah) {
    final bersih = '#${mentah.replaceAll('#', '').trim().toUpperCase()}';
    if (RegExp(r'^#[0-9A-F]{6}$').hasMatch(bersih)) widget.onPilih(bersih);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          key: const Key('grid-warna-kategori'),
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final hex in poolWarna)
              GestureDetector(
                key: Key('warna-$hex'),
                onTap: () {
                  _hex.text = hex;
                  widget.onPilih(hex);
                },
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: warnaDariHex(hex),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: hex == widget.terpilih
                          ? Theme.of(context).colorScheme.primary
                          : AppColors.border,
                      width: hex == widget.terpilih ? 2 : 1,
                    ),
                  ),
                  child: hex == widget.terpilih
                      ? const Icon(Icons.check, size: 20, color: Colors.white)
                      : null,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.palette_outlined,
                size: 24, color: AppColors.textSecondary),
            const SizedBox(width: 8),
            Expanded(
              child: AppTextField(
                key: const Key('field-warna-hex'),
                hint: '#RRGGBB',
                controller: _hex,
                maxLenght: 7,
                onChanged: _terapkanHex,
              ),
            ),
          ],
        ),
      ],
    );
  }
}