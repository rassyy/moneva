// T03 - uji SHA-256 murni Dart (vektor FIPS 180-4) dan hash password lokal.

import 'package:flutter_test/flutter_test.dart';
import 'package:moneva/core/utils/password_hash.dart';

void main() {
  group('sha256Hex vektor resmi', () {
    test('string kosong', () {
      expect(
        PasswordHash.sha256Hex(''.codeUnits),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
    });

    test('abc', () {
      expect(
        PasswordHash.sha256Hex('abc'.codeUnits),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
    });

    test('448 bit (dua blok padding)', () {
      expect(
        PasswordHash.sha256Hex('abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq'.codeUnits),
        '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1',
      );
    });
  });

  group('hash password lokal', () {
    test('format skema + salt + hex, password polos tidak tersimpan', () {
      final tersimpan = PasswordHash.hash('rahasia123');
      expect(tersimpan, startsWith('sha256\$'));
      expect(tersimpan.split('\$'), hasLength(3));
      expect(tersimpan.contains('rahasia123'), isFalse);
      expect(RegExp(r'^sha256\$[0-9a-f]{32}\$[0-9a-f]{64}$').hasMatch(tersimpan), isTrue);
    });

    test('salt acak: hash sama tapi beda untuk password sama', () {
      final a = PasswordHash.hash('kata sandi');
      final b = PasswordHash.hash('kata sandi');
      expect(a, isNot(b));
      expect(PasswordHash.cocok('kata sandi', a), isTrue);
      expect(PasswordHash.cocok('kata sandi', b), isTrue);
    });

    test('password salah / hash rusak ditolak', () {
      final tersimpan = PasswordHash.hash('benar123');
      expect(PasswordHash.cocok('benar124', tersimpan), isFalse);
      expect(PasswordHash.cocok('benar123', 'bukan-hash'), isFalse);
      expect(PasswordHash.cocok('benar123', 'md5\$x\$y'), isFalse);
    });
  });
}
