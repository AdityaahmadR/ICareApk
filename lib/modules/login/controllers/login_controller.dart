import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/login_model.dart';
import '../../../routes/app_routes.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../../data/services/local_prefs_service.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';

class LoginController extends GetxController {
  // Key untuk validasi Form
  final formKey = GlobalKey<FormState>();

  // Controller input teks
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  // State reaktif menggunakan GetX (.obs)
  final isPasswordHidden = true.obs;
  final isLoading = false.obs;

  final isSocialLoading = false.obs;

Future<void> _finalizeSocialLogin(UserCredential credential) async {
    final user = credential.user;
    if (user != null) {
      await _verifyApprovalAndProceed(user, provider: 'google');
    }
  }

  Future<void> _verifyApprovalAndProceed(
    User user, {
    String provider = 'email',
  }) async {
    final userRef = FirebaseDatabase.instance.ref('users/${user.uid}');
    final snapshot = await userRef.get();

    final String fallbackName =
        (user.displayName != null && user.displayName!.trim().isNotEmpty)
            ? user.displayName!
            : (user.email?.split('@').first ?? 'User');

    // Jika pendaftar Google/OAuth baru pertama kali masuk, buat akun berstatus pending
    if (!snapshot.exists || snapshot.value == null) {
      await userRef.set({
        'name': fallbackName,
        'email': user.email ?? '',
        'role': 'user',
        'status': 'pending',
        'provider': provider,
        'created_at_ms': ServerValue.timestamp,
      });

      await FirebaseAuth.instance.signOut();
      Get.snackbar(
        'Menunggu Approval SuperAdmin',
        'Akun berhasil didaftarkan. Tunggu persetujuan SuperAdmin untuk masuk.',
        backgroundColor: Colors.orange.shade800,
        colorText: AppColors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 4),
      );
      return;
    }

    final data = Map<String, dynamic>.from(snapshot.value as Map);
    final String status = (data['status'] ?? 'pending').toString();
    final String role = (data['role'] ?? 'user').toString();

    if (status != 'approved' && role != 'admin') {
      await FirebaseAuth.instance.signOut();
      Get.snackbar(
        status == 'rejected' ? 'Akun Ditolak' : 'Butuh Approval',
        status == 'rejected'
            ? 'Pendaftaran akun Anda ditolak oleh SuperAdmin.'
            : 'Akun Anda masih menunggu persetujuan SuperAdmin.',
        backgroundColor: Colors.red.shade700,
        colorText: AppColors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 4),
      );
      return;
    }

    await LocalPrefsService.saveLoginSession(
      uid: user.uid,
      name: (data['name'] ?? fallbackName).toString(),
      email: user.email ?? (data['email'] ?? '').toString(),
      role: role,
    );

    Get.offAllNamed(AppRoutes.HOME);
    Get.snackbar(
      'Berhasil Masuk',
      role == 'admin'
          ? 'Selamat datang, SuperAdmin!'
          : 'Selamat datang kembali di I Care!',
      backgroundColor: AppColors.primaryGreen,
      colorText: AppColors.white,
      snackPosition: SnackPosition.TOP,
    );
  }

/// 1. Login dengan Google
Future<void> loginWithGoogle() async {
  if (isSocialLoading.value) return;
  isSocialLoading.value = true;

  try {
    final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
    if (googleUser == null) return; // User membatalkan popup

    final GoogleSignInAuthentication googleAuth =
        await googleUser.authentication;

    final OAuthCredential credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final userCredential =
        await FirebaseAuth.instance.signInWithCredential(credential);
    await _finalizeSocialLogin(userCredential);
  } on FirebaseAuthException catch (e) {
    Get.snackbar(
      'Login Google Gagal',
      e.message ?? 'Terjadi kesalahan autentikasi Google.',
      backgroundColor: Colors.red.shade700,
      colorText: AppColors.white,
    );
  } catch (e) {
    Get.snackbar(
      'Login Google Gagal',
      'Pastikan SHA-1 aplikasi sudah terdaftar di Firebase Console.',
      backgroundColor: Colors.red.shade700,
      colorText: AppColors.white,
    );
  } finally {
    isSocialLoading.value = false;
  }
}

/// 2. Login dengan Facebook
Future<void> loginWithFacebook() async {
  if (isSocialLoading.value) return;
  isSocialLoading.value = true;

  try {
    final LoginResult result = await FacebookAuth.instance.login(
      permissions: ['email', 'public_profile'],
    );

    if (result.status == LoginStatus.cancelled) return;
    if (result.status != LoginStatus.success || result.accessToken == null) {
      throw Exception(result.message ?? 'Autentikasi Facebook dibatalkan.');
    }

    final OAuthCredential credential = FacebookAuthProvider.credential(
      result.accessToken!.tokenString,
    );

    final userCredential =
        await FirebaseAuth.instance.signInWithCredential(credential);
    await _finalizeSocialLogin(userCredential);
  } on FirebaseAuthException catch (e) {
    Get.snackbar(
      'Login Facebook Gagal',
      e.code == 'account-exists-with-different-credential'
          ? 'Email ini sudah terdaftar dengan metode login lain.'
          : (e.message ?? 'Terjadi kesalahan autentikasi Facebook.'),
      backgroundColor: Colors.red.shade700,
      colorText: AppColors.white,
    );
  } catch (e) {
    Get.snackbar(
      'Login Facebook Gagal',
      e.toString(),
      backgroundColor: Colors.red.shade700,
      colorText: AppColors.white,
    );
  } finally {
    isSocialLoading.value = false;
  }
}

/// 3. Login dengan Apple (Mendukung Android & iOS via Firebase OAuth)
Future<void> loginWithApple() async {
  if (isSocialLoading.value) return;
  isSocialLoading.value = true;

  try {
    final appleProvider = OAuthProvider('apple.com')
      ..addScope('email')
      ..addScope('name');

    final userCredential =
        await FirebaseAuth.instance.signInWithProvider(appleProvider);
    await _finalizeSocialLogin(userCredential);
  } on FirebaseAuthException catch (e) {
    Get.snackbar(
      'Login Apple Gagal',
      e.message ?? 'Terjadi kesalahan autentikasi Apple.',
      backgroundColor: Colors.red.shade700,
      colorText: AppColors.white,
    );
  } catch (e) {
    Get.snackbar(
      'Login Apple Gagal',
      'Pastikan Apple Sign-In sudah diaktifkan di Firebase Console.',
      backgroundColor: Colors.red.shade700,
      colorText: AppColors.white,
    );
  } finally {
    isSocialLoading.value = false;
  }
}

  // Toggle ikon mata pada field password
  void togglePasswordVisibility() {
    isPasswordHidden.value = !isPasswordHidden.value;
  }

  // Proses Login Email & Password
  Future<void> login() async {
    if (!formKey.currentState!.validate()) return;

    try {
      isLoading.value = true;

      final request = LoginRequestModel(
        email: emailController.text,
        password: passwordController.text,
      );

      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: request.email,
        password: request.password,
      );

      debugPrint('Login berhasil. UID aktif: ${credential.user?.uid}');

      final user = credential.user;
      if (user != null) {
        await _verifyApprovalAndProceed(user, provider: 'email');
      }
      
    } on FirebaseAuthException catch (e) {
      String message = 'Terjadi kesalahan saat masuk.';
      if (e.code == 'user-not-found' ||
          e.code == 'wrong-password' ||
          e.code == 'invalid-credential') {
        message = 'Email atau password tidak sesuai.';
      } else if (e.code == 'invalid-email') {
        message = 'Format email tidak valid.';
      } else if (e.code == 'too-many-requests') {
        message = 'Terlalu banyak percobaan gagal. Coba beberapa saat lagi.';
      }

      Get.snackbar(
        'Gagal Masuk',
        message,
        backgroundColor: Colors.red.shade700,
        colorText: AppColors.white,
        snackPosition: SnackPosition.TOP,
      );
    } catch (e) {
      Get.snackbar(
        'Gagal Masuk',
        'Periksa koneksi internet Anda dan coba lagi.',
        backgroundColor: Colors.red.shade700,
        colorText: AppColors.white,
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void goToForgotPassword() {
    Get.snackbar('Lupa Password', 'Navigasi ke halaman reset password.');
  }

  void goToRegister() {
    Get.toNamed(AppRoutes.REGISTER);
  }

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}