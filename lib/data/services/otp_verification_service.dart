import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class OtpVerificationService {
  // Isi kredensial dari dashboard gratis EmailJS (https://www.emailjs.com)
  static const String _serviceId = 'service_iotapp';
  static const String _templateId = 'template_d8jpvb1';
  static const String _publicKey = 'yZxnKYUXRgl6e8nPD';

  static String? _activeOtp;
  static String? _targetEmail;
  static DateTime? _expiresAt;

  /// Menghasilkan kode 6 digit acak dan mengirimkannya ke email tujuan
  static Future<void> sendOtpToEmail({
    required String recipientEmail,
    required String recipientName,
  }) async {
    final random = Random.secure();
    final code = (100000 + random.nextInt(900000)).toString();

    _activeOtp = code;
    _targetEmail = recipientEmail.trim().toLowerCase();
    _expiresAt = DateTime.now().add(const Duration(minutes: 5));

    // Log debug untuk memudahkan pengujian saat kredensial EmailJS belum diisi
    debugPrint('[I-CARE OTP] Kode verifikasi untuk $_targetEmail: $code');

    if (_serviceId == 'YOUR_EMAILJS_SERVICE_ID') {
      // Simulasi jeda jaringan jika masih memakai mode pengembangan lokal
      await Future.delayed(const Duration(milliseconds: 500));
      return;
    }

    final response = await http.post(
      Uri.parse('https://api.emailjs.com/api/v1.0/email/send'),
      headers: {
        'Content-Type': 'application/json',
        'origin': 'http://localhost',
      },
      body: jsonEncode({
        'service_id': _serviceId,
        'template_id': _templateId,
        'user_id': _publicKey,
        'template_params': {
          'to_email': _targetEmail,
          'to_name': recipientName,
          'otp_code': code,
          'app_name': 'I-Care',
        },
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Gagal mengirim email OTP (${response.statusCode}).');
    }
  }

  /// Memvalidasi kecocokan 6 digit kode yang dimasukkan pengguna
  static String? verifyCode({
    required String email,
    required String inputCode,
  }) {
    if (_activeOtp == null || _targetEmail == null || _expiresAt == null) {
      return 'Sesi kode tidak ditemukan. Silakan kirim ulang kode.';
    }
    if (email.trim().toLowerCase() != _targetEmail) {
      return 'Alamat email tidak sesuai dengan sesi verifikasi.';
    }
    if (DateTime.now().isAfter(_expiresAt!)) {
      return 'Kode verifikasi telah kedaluwarsa. Tekan Kirim Ulang Kode.';
    }
    if (inputCode.trim() != _activeOtp) {
      return 'Kode verifikasi 6 digit salah. Periksa kembali email Anda.';
    }

    // Bersihkan OTP setelah berhasil diverifikasi
    _activeOtp = null;
    _targetEmail = null;
    _expiresAt = null;
    return null;
  }
}