import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/services/local_prefs_service.dart';
import '../../home/controllers/home_controller.dart';

class ProfileController extends GetxController {
  final isEditing = false.obs;
  final isSaving = false.obs;

  final userName = 'Nama User'.obs;
  final userEmail = 'user@gmail.com'.obs;
  final userPhone = ''.obs;
  final userRole = 'user'.obs;

  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    loadUserProfile();
  }

  Future<void> loadUserProfile() async {
    userName.value = LocalPrefsService.userName;
    userEmail.value = LocalPrefsService.userEmail;
    userRole.value = LocalPrefsService.userRole;

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      if (user.displayName != null && user.displayName!.trim().isNotEmpty) {
        userName.value = user.displayName!.trim();
      }
      if (user.email != null && user.email!.isNotEmpty) {
        userEmail.value = user.email!;
      }

      try {
        final snapshot =
            await FirebaseDatabase.instance.ref('users/${user.uid}').get();
        if (snapshot.exists && snapshot.value is Map) {
          final data = Map<String, dynamic>.from(snapshot.value as Map);
          final dbName = (data['name'] ?? '').toString().trim();
          final dbPhone = (data['phone'] ?? '').toString().trim();
          final dbRole = (data['role'] ?? userRole.value).toString().trim();

          if (dbName.isNotEmpty) userName.value = dbName;
          userPhone.value = dbPhone;
          if (dbRole.isNotEmpty) userRole.value = dbRole;
        }
      } catch (e) {
        debugPrint('[I-CARE] Gagal memuat detail profil dari Firebase: $e');
      }
    }

    _syncTextControllers();
  }

  void _syncTextControllers() {
    nameController.text = userName.value;
    phoneController.text = userPhone.value;
    emailController.text = userEmail.value;
  }

  void startEditing() {
    _syncTextControllers();
    isEditing.value = true;
  }

  void cancelEditing() {
    _syncTextControllers();
    isEditing.value = false;
  }

  Future<void> saveProfileChanges() async {
    final newName = nameController.text.trim();
    final newPhone = phoneController.text.trim();

    if (newName.isEmpty) {
      Get.snackbar(
        'Nama Kosong',
        'Nama lengkap tidak boleh kosong.',
        backgroundColor: Colors.red.shade700,
        colorText: AppColors.white,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    isSaving.value = true;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await user.updateDisplayName(newName);
        await user.reload();

        await FirebaseDatabase.instance.ref('users/${user.uid}').update({
          'name': newName,
          'phone': newPhone,
          'updated_at_ms': ServerValue.timestamp,
        });
      }

      await LocalPrefsService.updateUserName(newName);

      userName.value = newName;
      userPhone.value = newPhone;

      if (Get.isRegistered<HomeController>()) {
        Get.find<HomeController>().userName.value = newName;
      }

      isEditing.value = false;
      Get.snackbar(
        'Profil Diperbarui',
        'Perubahan profil Anda berhasil disimpan.',
        backgroundColor: AppColors.primaryGreen,
        colorText: AppColors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      Get.snackbar(
        'Gagal Menyimpan',
        'Terjadi kesalahan saat memperbarui profil.',
        backgroundColor: Colors.red.shade700,
        colorText: AppColors.white,
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) return;

    final hasPasswordProvider =
        user.providerData.any((info) => info.providerId == 'password');

    if (!hasPasswordProvider) {
      Get.back();
      Get.snackbar(
        'Akun Login Google/Sosial',
        'Akun Anda masuk menggunakan Google. Kata sandi dikelola melalui akun Google Anda.',
        backgroundColor: Colors.orange.shade800,
        colorText: AppColors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 4),
      );
      return;
    }

    if (currentPassword.isEmpty || newPassword.length < 6) {
      Get.snackbar(
        'Input Tidak Valid',
        'Masukkan kata sandi lama dan kata sandi baru minimal 6 karakter.',
        backgroundColor: Colors.red.shade700,
        colorText: AppColors.white,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    try {
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);

      Get.back();
      Get.snackbar(
        'Kata Sandi Diubah',
        'Kata sandi akun Anda berhasil diperbarui.',
        backgroundColor: AppColors.primaryGreen,
        colorText: AppColors.white,
        snackPosition: SnackPosition.TOP,
      );
    } on FirebaseAuthException catch (e) {
      String msg = 'Gagal mengubah kata sandi.';
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        msg = 'Kata sandi lama yang Anda masukkan salah.';
      } else if (e.code == 'weak-password') {
        msg = 'Kata sandi baru terlalu lemah (minimal 6 karakter).';
      }
      Get.snackbar(
        'Gagal Ubah Kata Sandi',
        msg,
        backgroundColor: Colors.red.shade700,
        colorText: AppColors.white,
        snackPosition: SnackPosition.TOP,
      );
    }
  }

  Future<void> logout() async {
    if (Get.isRegistered<HomeController>()) {
      await Get.find<HomeController>().logout();
    }
  }

  @override
  void onClose() {
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    super.onClose();
  }
}