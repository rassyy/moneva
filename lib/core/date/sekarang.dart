// Sumber waktu satu-satunya untuk layer UI.
//
// Tiap view yang butuh "sekarang" (sapaan L08, label hari relatif, periode
// bulan) baca lewat [sekarang], bukan DateTime.now() langsung. Kalau view
// baca jam sistem langsung, hasil render ikut jam laptop - golden test
// jadi flaky tiap kali test dijalankan di jam berbeda.
//
// Produksi: [sekarang].
// Test: [kunciTanggal] sebelum pumpWidget, [lepasKunciTanggal] di tearDown.
// Murni - tanpa GetX, tanpa plugin, tanpa IO.

import 'package:flutter/foundation.dart' show visibleForTesting;

typedef _JamProvider = DateTime Function();

DateTime _jamSistem() => DateTime.now();

_JamProvider _provider = _jamSistem;

/// Jam aplikasi sekarang. Selalu lewat fungsi ini, jangan DateTime.now()
/// langsung di view atau controller yang dibaca golden test.
DateTime sekarang() => _provider();

/// Kunci jam ke [tetap] supaya render deterministik (test golden).
@visibleForTesting
void kunciTanggal(DateTime tetap) => _provider = () => tetap;

/// Kembalikan ke jam sistem. Wajib dipanggil di tearDown test.
@visibleForTesting
void lepasKunciTanggal() => _provider = _jamSistem;