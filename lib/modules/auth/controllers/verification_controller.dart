import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/services/otp_verification_service.dart';

class VerificationController extends GetxController {
  final List<TextEditingController> digitControllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> focusNodes = List.generate(6, (_) => FocusNode());

  final isVerifying = false.obs;
  final resendSecondsRemaining = 60.obs;
  Timer? _resendTimer;

  late final String fullName;
  late final String email;
  late final String password;
  late final String phone;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments as Map<String, dynamic>? ?? {};
    fullName = (args['name'] ?? 'User').toString();
    email = (args['email'] ?? 'emailuser@gmail.com').toString();
    password = (args['password'] ?? '').toString();
    phone = (args['phone'] ?? '').toString();

    _startResendCooldown();
  }

  void _startResendCooldown() {
    resendSecondsRemaining.value = 60;
    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (resendSecondsRemaining.value <= 1) {
        resendSecondsRemaining.value = 0;
        timer.cancel();
      } else {
        resendSecondsRemaining.value--;
      }
    });
  }

  /// Mengatur perpindahan fokus otomatis & tempel (paste) 6 digit sekaligus
  void onDigitChanged(int index, String value) {
    final digitsOnly = value.replaceAll(RegExp(r'[^0-9]'), '');

    // Jika user menempelkan 6 digit sekaligus ke salah satu kotak
    if (digitsOnly.length > 1) {
      for (int i = 0; i < 6; i++) {
        digitControllers[i].text =
            i < digitsOnly.length ? digitsOnly[i] : '';
      }
      FocusScope.of(Get.context!).unfocus();
      return;
    }

    digitControllers[index].text = digitsOnly;
    digitControllers[index].selection = TextSelection.fromPosition(
      TextPosition(offset: digitControllers[index].text.length),
    );

    if (digitsOnly.isNotEmpty && index < 5) {
      focusNodes[index + 1].requestFocus();
    } else if (digitsOnly.isEmpty && index > 0) {
      focusNodes[index - 1].requestFocus();
    }
  }

  String get enteredCode =>
      digitControllers.map((c) => c.text.trim()).join();

  Future<void> verifyAndCreateAccount() async {
    final code = enteredCode;
    if (code.length < 6) {
      Get.snackbar(
        'Kode Belum Lengkap',
        'Masukkan 6 digit kode verifikasi yang dikirim ke email Anda.',
        backgroundColor: Colors.red.shade700,
        colorText: AppColors.white,
      );
      return;
    }

    final validationError = OtpVerificationService.verifyCode(
      email: email,
      inputCode: code,
    );

    if (validationError != null) {
      Get.snackbar(
        'Verifikasi Gagal',
        validationError,
        backgroundColor: Colors.red.shade700,
        colorText: AppColors.white,
      );
      return;
    }

    isVerifying.value = true;
    try {
      // 1. Buat akun di Firebase Authentication setelah OTP terbukti valid
      final credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user;
      if (user != null) {
        await user.updateDisplayName(fullName);

        // 2. Simpan metadata pengguna ke node users/$uid di Realtime Database
        await FirebaseDatabase.instance.ref('users/${user.uid}').set({
          'name': fullName,
          'email': email,
          'phone': phone,
          'role': 'user',
          'status': 'pending',
          'provider': 'email',
          'email_verified': true,
          'created_at_ms': ServerValue.timestamp,
        });

        await FirebaseAuth.instance.signOut();
      }

      Get.snackbar(
        'Pendaftaran Diterima',
        'Akun Anda menunggu persetujuan SuperAdmin sebelum dapat masuk.',
        backgroundColor: AppColors.primaryGreen,
        colorText: AppColors.white,
        duration: const Duration(seconds: 4),
      );
      Get.offAllNamed('/login');
    } on FirebaseAuthException catch (e) {
      Get.snackbar(
        'Registrasi Gagal',
        e.code == 'email-already-in-use'
            ? 'Email ini sudah terdaftar. Silakan masuk melalui halaman Login.'
            : (e.message ?? 'Terjadi kesalahan saat membuat akun.'),
        backgroundColor: Colors.red.shade700,
        colorText: AppColors.white,
      );
    } finally {
      isVerifying.value = false;
    }
  }

  Future<void> resendCode() async {
    if (resendSecondsRemaining.value > 0) return;

    try {
      await OtpVerificationService.sendOtpToEmail(
        recipientEmail: email,
        recipientName: fullName,
      );
      for (final c in digitControllers) {
        c.clear();
      }
      focusNodes[0].requestFocus();
      _startResendCooldown();

      Get.snackbar(
        'Kode Terkirim Ulang',
        'Kode verifikasi baru telah dikirim ke $email.',
        backgroundColor: AppColors.primaryGreen,
        colorText: AppColors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Gagal Mengirim Kode',
        e.toString(),
        backgroundColor: Colors.red.shade700,
        colorText: AppColors.white,
      );
    }
  }

  @override
  void onClose() {
    _resendTimer?.cancel();
    for (final c in digitControllers) {
      c.dispose();
    }
    for (final f in focusNodes) {
      f.dispose();
    }
    super.onClose();
  }
}