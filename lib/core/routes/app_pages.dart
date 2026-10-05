import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../features/ai_ui/cara_kerja_ai_view.dart';
import '../../features/dompet/dompet_controller.dart';
import '../../features/dompet/dompet_view.dart';
import '../../features/peringatan/peringatan_controller.dart';
import '../../features/peringatan/peringatan_view.dart';
import '../../features/hutang/hutang_controller.dart';
import '../../features/hutang/hutang_view.dart';
import '../../features/onboarding/hasil_rencana_controller.dart';
import '../../features/onboarding/hasil_rencana_view.dart';
import '../../features/onboarding/kuis_controller.dart';
import '../../features/onboarding/kuis_view.dart';
import '../../features/onboarding/login_controller.dart';
import '../../features/onboarding/login_view.dart';
import '../../features/onboarding/pilih_bahasa_controller.dart';
import '../../features/onboarding/pilih_bahasa_view.dart';
import '../../features/onboarding/pilih_status_controller.dart';
import '../../features/onboarding/pilih_status_view.dart';
import '../../features/onboarding/pilih_tema_controller.dart';
import '../../features/onboarding/splash_controller.dart';
import '../../features/onboarding/splash_view.dart';
import '../../features/onboarding/tema_view.dart';
import '../../features/kategori/kategori_controller.dart';
import '../../features/kategori/kategori_view.dart';
import '../../features/profil/cadangan_controller.dart';
import '../../features/profil/cadangan_view.dart';
import '../../features/shell/shell_binding.dart';
import '../../features/shell/shell_view.dart';
import '../../features/transaksi/detail_transaksi_controller.dart';
import '../../features/transaksi/detail_transaksi_view.dart';
import '../../features/transaksi/tambah_transaksi_controller.dart';
import '../../features/transaksi/tambah_transaksi_view.dart';
import 'app_routes.dart';

final List<GetPage<dynamic>> appPages = [
  GetPage(
    name: AppRoutes.splash,
    page: () => const SplashView(),
    binding: SplashBinding(),
    transition: Transition.fade,
  ),
  GetPage(
    name: AppRoutes.login,
    page: () => const LoginView(),
    binding: LoginBinding(),
    transition: Transition.fade,
  ),
  GetPage(
    name: AppRoutes.pilihStatus,
    page: () => const PilihStatusView(),
    binding: PilihStatusBinding(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  ),
  GetPage(
    name: AppRoutes.kuis,
    page: () => const KuisView(),
    binding: KuisBinding(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  ),
  GetPage(
    name: AppRoutes.shell,
    page: () => const ShellView(),
    binding: ShellBinding(),
  ),
  GetPage(
    name: AppRoutes.tema,
    page: () => const TemaView(),
    binding: PilihTemaBinding(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  ),
  GetPage(
    name: AppRoutes.pilihBahasa,
    page: () => const PilihBahasaView(),
    binding: PilihBahasaBinding(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  ),
  GetPage(
    name: AppRoutes.hasilRencana,
    page: () => const HasilRencanaView(),
    binding: HasilRencanaBinding(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  ),
  // L09 modal dari FAB L08 - form tambah transaksi (T09), mode edit dari L11.
  GetPage(
    name: AppRoutes.tambahTransaksi,
    page: () => const TambahTransaksiView(),
    binding: TambahTransaksiBinding(),
    transition: Transition.downToUp,
    transitionDuration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  ),
  // L11 detail/edit/hapus - masuk dari baris L10 (T10).
  GetPage(
    name: AppRoutes.detailTransaksi,
    page: () => const DetailTransaksiView(),
    binding: DetailTransaksiBinding(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  ),
  // L14 Kelola Dompet - masuk dari L13 "Kelola Dompet" (T13).
  GetPage(
    name: AppRoutes.dompet,
    page: () => const DompetView(),
    binding: DompetBinding(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  ),
  // L15 Daftar Peringatan - masuk dari lonceng header L08/L13 (T14).
  GetPage(
    name: AppRoutes.peringatan,
    page: () => const PeringatanView(),
    binding: PeringatanBinding(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  ),
  // L16 Hutang Piutang - masuk dari kartu hutang di L08 (T15).
  GetPage(
    name: AppRoutes.hutang,
    page: () => const HutangView(),
    binding: HutangBinding(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  ),
  // L18 Kelola Kategori - masuk dari L13 "Kelola Kategori" (T16).
  GetPage(
    name: AppRoutes.kelolaKategori,
    page: () => const KategoriView(),
    binding: KategoriBinding(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  ),
  // L17 Cara Kerja AI - masuk dari L13 menu "Cara Kerja AI" dan dari info
  // kecil di bawah label "AI: {kategori}" di L09 (T17).
  GetPage(
    name: AppRoutes.caraKerjaAi,
    page: () => const CaraKerjaAiView(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  ),
  // L13b Cadangan Data - masuk dari L13 menu "Cadangan Data" (T20).
  GetPage(
    name: AppRoutes.cadangan,
    page: () => const CadanganView(),
    binding: CadanganBinding(),
    transition: Transition.rightToLeft,
    transitionDuration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  ),
];

class DompetBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<DompetController>(() => DompetController());
  }
}

class PeringatanBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<PeringatanController>(() => PeringatanController());
  }
}

class HutangBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HutangController>(() => HutangController());
  }
}

class KategoriBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<KategoriController>(() => KategoriController());
  }
}

class CadanganBinding extends Bindings {
  @override
  void dependencies() {
    // Tes bisa Get.put duluan (dengan fake berkas) - binding tidak menimpa.
    if (!Get.isRegistered<CadanganController>()) {
      Get.lazyPut<CadanganController>(() => CadanganController());
    }
  }
}
