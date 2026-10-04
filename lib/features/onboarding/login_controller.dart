import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/routes/app_routes.dart';
import '../../core/utils/password_hash.dart';
import '../../data/database/db_helper.dart';

/// Aksi yang sedang diproses - dipakai buat state loading per tombol.
enum AuthAksi { masuk, daftar, tamu }

/// L02 Login / Registrasi - akun lokal di t_user:
/// email + hash password (bukan password polos), atau mode tamu.
class LoginController extends GetxController {
  final email = TextEditingController();
  final sandi = TextEditingController();

  final modeDaftar = false.obs;
  final lihatSandi = false.obs;
  final aksi = Rxn<AuthAksi>();

  /// Error inline per field (state error - bukan snackbar).
  /// [errorEmail] bisa berisi string kosong: border merah saja tanpa pesan.
  final errorEmail = RxnString();
  final errorSandi = RxnString();

  bool get loading => aksi.value != null;

  @override
  void onClose() {
    email.dispose();
    sandi.dispose();
    super.onClose();
  }

  void gantiMode() {
    modeDaftar.value = !modeDaftar.value;
    errorEmail.value = null;
    errorSandi.value = null;
  }

  void toggleLihatSandi() => lihatSandi.toggle();

  bool _validasi() {
    errorEmail.value = null;
    errorSandi.value = null;

    final mail = email.text.trim();
    final pass = sandi.text;
    var lolos = true;

    if (mail.isEmpty) {
      errorEmail.value = 'Email wajib diisi';
      lolos = false;
    } else if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(mail)) {
      errorEmail.value = 'Format email belum benar';
      lolos = false;
    }

    if (pass.isEmpty) {
      errorSandi.value = 'Kata sandi wajib diisi';
      lolos = false;
    } else if (pass.length < 6) {
      errorSandi.value = 'Minimal 6 karakter';
      lolos = false;
    }
    return lolos;
  }

  Future<void> submit() =>
      modeDaftar.value ? _daftar() : _masuk();

  Future<void> _masuk() async {
    if (!_validasi()) return;
    aksi.value = AuthAksi.masuk;
    try {
      final userDao = Get.find<DbHelper>().userDao;
      final user = await userDao.byEmail(email.text.trim());
      final hash = user?['password_hash'] as String?;
      if (user == null ||
          hash == null ||
          !PasswordHash.cocok(sandi.text, hash)) {
        errorEmail.value = '';
        errorSandi.value = 'Email atau sandi salah';
        return;
      }
      await userDao.bukaSesi(user['id']! as int);
      _lanjutSetelahMasuk(user['status'] as String?);
    } catch (_) {
      errorSandi.value = 'Data lokal gagal dibaca, coba lagi';
    } finally {
      aksi.value = null;
    }
  }

  Future<void> _daftar() async {
    if (!_validasi()) return;
    aksi.value = AuthAksi.daftar;
    try {
      final userDao = Get.find<DbHelper>().userDao;
      final mail = email.text.trim();
      if (await userDao.byEmail(mail) != null) {
        errorEmail.value = 'Email sudah terdaftar, pakai Masuk';
        return;
      }
      await userDao.daftar(
        email: mail,
        passwordHash: PasswordHash.hash(sandi.text),
      );
      Get.toNamed<dynamic>(AppRoutes.pilihStatus);
    } catch (_) {
      errorSandi.value = 'Data lokal gagal disimpan, coba lagi';
    } finally {
      aksi.value = null;
    }
  }

  /// Setelah sesi terbuka: status belum diisi -> onboarding L03,
  /// sudah -> Beranda L08.
  void _lanjutSetelahMasuk(String? status) {
    if (status == null || status.isEmpty) {
      Get.toNamed<dynamic>(AppRoutes.pilihStatus);
    } else {
      Get.offAllNamed(AppRoutes.shell);
    }
  }

  /// Mode tamu: bikin user_id baru tanpa email, langsung ke Beranda.
  Future<void> lanjutTamu() async {
    aksi.value = AuthAksi.tamu;
    try {
      final userDao = Get.find<DbHelper>().userDao;
      await userDao.tamu();
      final user = await userDao.sesiAktif();
      _lanjutSetelahMasuk(user?['status'] as String?);
    } catch (_) {
      errorSandi.value = 'Data lokal gagal disimpan, coba lagi';
    } finally {
      aksi.value = null;
    }
  }
}

class LoginBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(LoginController());
  }
}
