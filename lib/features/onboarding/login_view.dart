import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/connectivity/connectivity_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/offline_strip.dart';
import 'login_controller.dart';

/// L02 Login / Registrasi (DESIGN.md bagian 6 L2):
/// Google disabled ("segera hadir"), field email + kata sandi,
/// tombol Masuk/Daftar, link ganti mode, dan aksi tamu (task T03).
class LoginView extends GetView<LoginController> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final warna = Theme.of(context).colorScheme;
    final offline = Get.find<ConnectivityController>().offline;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
          children: [
            Center(
              child: Image.asset(
                'assets/images/logo_moneva.png',
                width: 64,
                height: 64,
              ),
            ),
            const SizedBox(height: 16),
            Obx(
              () => Text(
                controller.modeDaftar.value
                    ? 'Buat akun MONEVA'
                    : 'Masuk ke MONEVA',
                textAlign: TextAlign.center,
                style: teks.titleLarge,
              ),
            ),
            const SizedBox(height: 8),
            Obx(
              () =>
                  offline.value ? const OfflineStrip() : const SizedBox.shrink(),
            ),
            const SizedBox(height: 24),

            // Google - tampil tapi disabled (belum diimplementasi).
            const AppButton(
              label: 'Lanjutkan dengan Google',
              icon: Icons.g_mobiledata,
              onPressed: null,
            ),
            const SizedBox(height: 4),
            Text(
              'segera hadir',
              textAlign: TextAlign.center,
              style: teks.bodySmall?.copyWith(
                fontSize: 12,
                color: AppColors.textDisabled,
              ),
            ),

            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'atau',
                    style: teks.bodySmall?.copyWith(fontSize: 12),
                  ),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 16),

            Obx(
              () => AppTextField(
                label: 'EMAIL',
                hint: 'nama@kampus.ac.id',
                controller: controller.email,
                keyboardType: TextInputType.emailAddress,
                enabled: !controller.loading,
                errorText: controller.errorEmail.value,
                prefix: const Icon(
                  Icons.mail_outline,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Obx(
              () => AppTextField(
                label: 'KATA SANDI',
                hint: 'Minimal 6 karakter',
                controller: controller.sandi,
                obscureText: !controller.lihatSandi.value,
                enabled: !controller.loading,
                errorText: controller.errorSandi.value,
                prefix: const Icon(
                  Icons.lock_outline,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                suffix: IconButton(
                  onPressed: controller.loading
                      ? null
                      : controller.toggleLihatSandi,
                  icon: Icon(
                    controller.lihatSandi.value
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),

            Obx(
              () => AppButton(
                label: controller.modeDaftar.value ? 'Daftar' : 'Masuk',
                loading: controller.aksi.value == AuthAksi.masuk ||
                    controller.aksi.value == AuthAksi.daftar,
                onPressed: controller.submit,
              ),
            ),
            const SizedBox(height: 12),

            Obx(
              () => GestureDetector(
                onTap: controller.loading ? null : controller.gantiMode,
                behavior: HitTestBehavior.opaque,
                child: Text.rich(
                  TextSpan(
                    style: teks.bodySmall?.copyWith(fontSize: 12),
                    children: [
                      TextSpan(
                        text: controller.modeDaftar.value
                            ? 'Sudah punya akun? '
                            : 'Belum punya akun? ',
                      ),
                      TextSpan(
                        text: controller.modeDaftar.value ? 'Masuk' : 'Daftar',
                        style: TextStyle(
                          color: warna.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const SizedBox(height: 16),

            Obx(
              () => AppButton(
                label: 'Lanjut sebagai tamu',
                variant: AppButtonVariant.outline,
                onPressed: controller.loading ? null : controller.lanjutTamu,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
