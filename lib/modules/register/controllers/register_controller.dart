import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/register_model.dart';
import '../../../routes/app_routes.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../data/services/otp_verification_service.dart';
import '../../../core/utils/email_validator.dart';


class RegisterController extends GetxController {
  final formKey = GlobalKey<FormState>();

  // Controller input form
  final fullNameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  // State reaktif GetX
  final isPasswordHidden = true.obs;
  final isConfirmPasswordHidden = true.obs;
  final isAgreedToTerms = false.obs;
  final isLoading = false.obs;

  void togglePasswordVisibility() {
    isPasswordHidden.value = !isPasswordHidden.value;
  }

  void toggleConfirmPasswordVisibility() {
    isConfirmPasswordHidden.value = !isConfirmPasswordHidden.value;
  }

  void toggleTermsAgreement(bool? value) {
    isAgreedToTerms.value = value ?? false;
  }

  Future<void> register() async {
    if (!formKey.currentState!.validate()) return;

    if (!isAgreedToTerms.value) {
      Get.snackbar(
        'Persetujuan Diperlukan',
        'Silakan centang persetujuan Syarat & Ketentuan serta Kebijakan Privasi.',
        backgroundColor: Colors.orange.shade800,
        colorText: AppColors.white,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    final emailError = EmailValidator.validate(emailController.text);
    if (emailError != null) {
      Get.snackbar(
        'Email Tidak Valid',
        emailError,
        backgroundColor: Colors.red.shade700,
        colorText: AppColors.white,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    try {
      isLoading.value = true;

      final request = RegisterRequestModel(
        fullName: fullNameController.text.trim(),
        email: emailController.text.trim().toLowerCase(),
        phoneNumber: phoneController.text.trim(),
        password: passwordController.text,
      );

      await OtpVerificationService.sendOtpToEmail(
        recipientEmail: request.email,
        recipientName: request.fullName,
      );

      Get.snackbar(
        'Kode Verifikasi Terkirim',
        'Masukkan 6 digit kode yang dikirim ke ${request.email}.',
        backgroundColor: AppColors.primaryGreen,
        colorText: AppColors.white,
        snackPosition: SnackPosition.TOP,
      );

      Get.toNamed(
        '/verification',
        arguments: {
          'name': request.fullName,
          'email': request.email,
          'phone': request.phoneNumber,
          'password': request.password,
        },
      );
    } on FirebaseAuthException catch (e) {
      String message = 'Terjadi kesalahan saat mendaftarkan akun.';
      if (e.code == 'email-already-in-use') {
        message = 'Email ini sudah terdaftar. Silakan langsung masuk.';
      } else if (e.code == 'weak-password') {
        message = 'Kata sandi terlalu lemah (minimal 6 karakter).';
      } else if (e.code == 'invalid-email') {
        message = 'Format email tidak valid.';
      }

      Get.snackbar(
        'Pendaftaran Gagal',
        message,
        backgroundColor: Colors.red.shade700,
        colorText: AppColors.white,
        snackPosition: SnackPosition.TOP,
      );
    } catch (e) {
      Get.snackbar(
        'Pendaftaran Gagal',
        'Periksa koneksi internet Anda dan coba lagi.',
        backgroundColor: Colors.red.shade700,
        colorText: AppColors.white,
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void openTermsAndConditions() {
    Get.snackbar(
      'Syarat & Ketentuan',
      'Menampilkan dokumen Syarat & Ketentuan layanan I Care.',
    );
  }

  void openPrivacyPolicy() {
    Get.snackbar(
      'Kebijakan Privasi',
      'Menampilkan dokumen Kebijakan Privasi pengguna I Care.',
    );
  }

  void goToLogin() {
    if (Get.previousRoute == AppRoutes.LOGIN) {
      Get.back();
    } else {
      Get.offNamed(AppRoutes.LOGIN);
    }
  }

  @override
  void onClose() {
    fullNameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.onClose();
  }
}