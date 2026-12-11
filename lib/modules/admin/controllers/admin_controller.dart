import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';

class AdminController extends GetxController {
  final DatabaseReference _db = FirebaseDatabase.instance.ref();

  final allUsers = <Map<String, dynamic>>[].obs;
  final pendingUsers = <Map<String, dynamic>>[].obs;
  final petaksList = <Map<String, dynamic>>[].obs;
  final approvalHistoryLogs = <Map<String, dynamic>>[].obs;

  final historySearchQuery = ''.obs;
  final isHistorySearchOpen = false.obs;
  final selectedHistoryDate = Rxn<DateTime>();

  final selectedYear = DateTime.now().year.obs;
  final monthlyRegistrations = List<int>.filled(12, 0).obs;

  /// Jika true, Admin sedang membuka tampilan monitoring sensor & pompa
  final isViewingSensorDashboard = false.obs;

  StreamSubscription<DatabaseEvent>? _usersSub;
  StreamSubscription<DatabaseEvent>? _petaksSub;
  StreamSubscription<DatabaseEvent>? _approvalHistorySub;

  @override
  void onInit() {
    super.onInit();
    _listenUsers();
    _listenPetaks();
    _listenApprovalHistory();
  }

  void _listenApprovalHistory() {
    _approvalHistorySub =
        _db.child('approval_history').limitToLast(100).onValue.listen((event) {
      final raw = event.snapshot.value;
      final parsed = <Map<String, dynamic>>[];

      if (raw is Map) {
        raw.forEach((key, value) {
          if (value is Map) {
            final item = Map<String, dynamic>.from(value);
            item['id'] = key.toString();
            parsed.add(item);
          }
        });
      }

      parsed.sort((a, b) {
        final ta = _parseTimestamp(a['action_at_ms']);
        final tb = _parseTimestamp(b['action_at_ms']);
        return tb.compareTo(ta);
      });

      approvalHistoryLogs.value = parsed;
    });
  }

  /// Daftar riwayat yang sudah difilter berdasarkan pencarian & tanggal kalender
  List<Map<String, dynamic>> get filteredApprovalHistory {
    // Jika node approval_history belum memiliki entri, tampilkan user yang sudah diproses
    final source = approvalHistoryLogs.isNotEmpty
        ? approvalHistoryLogs
        : allUsers
            .where((u) {
              final st = (u['status'] ?? 'pending').toString();
              return st == 'approved' || st == 'rejected';
            })
            .map((u) => {
                  'uid': u['uid'] ?? '',
                  'name': u['name'] ?? 'User',
                  'email': u['email'] ?? '-',
                  'status': u['status'] ?? 'approved',
                  'action_at_ms':
                      u['updated_at_ms'] ?? u['created_at_ms'] ?? 0,
                })
            .toList();

    final query = historySearchQuery.value.trim().toLowerCase();
    final filterDate = selectedHistoryDate.value;

    return source.where((item) {
      if (query.isNotEmpty) {
        final name = (item['name'] ?? '').toString().toLowerCase();
        final email = (item['email'] ?? '').toString().toLowerCase();
        if (!name.contains(query) && !email.contains(query)) {
          return false;
        }
      }

      if (filterDate != null) {
        final ms = _parseTimestamp(item['action_at_ms']);
        if (ms <= 0) return false;
        final dt = DateTime.fromMillisecondsSinceEpoch(ms);
        if (dt.year != filterDate.year ||
            dt.month != filterDate.month ||
            dt.day != filterDate.day) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  String _findUserEmailByUid(String uid) {
    final found = allUsers.firstWhereOrNull((u) => u['uid'] == uid);
    return (found?['email'] ?? '-').toString();
  }

  void _listenUsers() {
    _usersSub = _db.child('users').onValue.listen((event) {
      final raw = event.snapshot.value;
      if (raw is Map) {
        final parsedAll = <Map<String, dynamic>>[];
        raw.forEach((key, value) {
          if (value is Map) {
            final item = Map<String, dynamic>.from(value);
            item['uid'] = key.toString();
            parsedAll.add(item);
          }
        });

        // Urutkan dari pendaftaran terbaru
        parsedAll.sort((a, b) {
          final ta = _parseTimestamp(a['created_at_ms']);
          final tb = _parseTimestamp(b['created_at_ms']);
          return tb.compareTo(ta);
        });

        allUsers.value = parsedAll;
        pendingUsers.value = parsedAll
            .where((u) => (u['status'] ?? 'pending').toString() == 'pending')
            .toList();

        _recalculateMonthlyStats();
      } else {
        allUsers.clear();
        pendingUsers.clear();
        monthlyRegistrations.value = List<int>.filled(12, 0);
      }
    });
  }

  void _recalculateMonthlyStats() {
    final counts = List<int>.filled(12, 0);
    for (final user in allUsers) {
      final ts = _parseTimestamp(user['created_at_ms']);
      if (ts > 0) {
        final dt = DateTime.fromMillisecondsSinceEpoch(ts);
        if (dt.year == selectedYear.value) {
          counts[dt.month - 1]++;
        }
      }
    }
    monthlyRegistrations.value = counts;
  }

  void changeYear(int year) {
    selectedYear.value = year;
    _recalculateMonthlyStats();
  }

  void _listenPetaks() {
    _petaksSub = _db.child('petaks').onValue.listen((event) {
      final raw = event.snapshot.value;
      if (raw is Map) {
        final parsed = <Map<String, dynamic>>[];
        raw.forEach((key, value) {
          if (value is Map) {
            final item = Map<String, dynamic>.from(value);
            item['id'] = key.toString();
            parsed.add(item);
          }
        });
        petaksList.value = parsed;
      } else {
        petaksList.clear();
      }
    });
  }

  Future<void> approveUser(String uid, String name) async {
    final email = _findUserEmailByUid(uid);
    await _db.child('users/$uid').update({
      'status': 'approved',
      'updated_at_ms': ServerValue.timestamp,
    });
    await _db.child('approval_history').push().set({
      'uid': uid,
      'name': name,
      'email': email,
      'status': 'approved',
      'action_at_ms': ServerValue.timestamp,
    });

    Get.snackbar(
      'User Disetujui',
      '$name kini dapat masuk ke aplikasi.',
      backgroundColor: AppColors.primaryGreen,
      colorText: AppColors.white,
      snackPosition: SnackPosition.TOP,
      duration: const Duration(seconds: 2),
    );
  }

  Future<void> rejectUser(String uid, String name) async {
    final email = _findUserEmailByUid(uid);
    await _db.child('users/$uid').update({
      'status': 'rejected',
      'updated_at_ms': ServerValue.timestamp,
    });
    await _db.child('approval_history').push().set({
      'uid': uid,
      'name': name,
      'email': email,
      'status': 'rejected',
      'action_at_ms': ServerValue.timestamp,
    });

    Get.snackbar(
      'User Ditolak',
      'Permintaan akses $name telah ditolak.',
      backgroundColor: const Color(0xFFDC2626),
      colorText: AppColors.white,
      snackPosition: SnackPosition.TOP,
      duration: const Duration(seconds: 2),
    );
  }

  /// Label pengelompokan tanggal ('Hari Ini', 'Kemarin', atau '19 Nov 2026')
  String formatHistoryGroupLabel(dynamic rawTimestamp) {
    final ms = _parseTimestamp(rawTimestamp);
    if (ms <= 0) return 'Hari Ini';

    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diffDays = today.difference(target).inDays;

    if (diffDays == 0) return 'Hari Ini';
    if (diffDays == 1) return 'Kemarin';

    const shortMonths = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${dt.day} ${shortMonths[dt.month - 1]} ${dt.year}';
  }

  /// Format waktu di bagian bawah kartu ('19 Nov 2026 • 20.13')
  String formatHistoryItemTimestamp(dynamic rawTimestamp) {
    final ms = _parseTimestamp(rawTimestamp);
    if (ms <= 0) return '-';

    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    const shortMonths = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${shortMonths[dt.month - 1]} ${dt.year}  •  $hour.$minute';
  }

  Future<void> toggleUserRole(String uid, String currentRole) async {
    final nextRole = currentRole == 'admin' ? 'user' : 'admin';
    await _db.child('users/$uid').update({'role': nextRole});
    Get.snackbar(
      'Peran Diperbarui',
      'Role diubah menjadi ${nextRole.toUpperCase()}.',
      backgroundColor: AppColors.primaryGreen,
      colorText: AppColors.white,
    );
  }

  Future<void> addPetak({
    required String name,
    required String deviceId,
  }) async {
    if (name.trim().isEmpty || deviceId.trim().isEmpty) return;
    await _db.child('petaks').push().set({
      'name': name.trim(),
      'device_id': deviceId.trim(),
      'created_at_ms': ServerValue.timestamp,
    });
    Get.back();
    Get.snackbar(
      'Petak Ditambahkan',
      'Petak "${name.trim()}" berhasil disimpan.',
      backgroundColor: AppColors.primaryGreen,
      colorText: AppColors.white,
    );
  }

  Future<void> deletePetak(String id) async {
    await _db.child('petaks/$id').remove();
  }

  int _parseTimestamp(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw) ?? 0;
    return 0;
  }

  /// Format waktu relatif seperti pada desain ('1 detik yang lalu', 'Kemarin', '23 November 2026')
  String formatRelativeRegistrationTime(dynamic rawTimestamp) {
    final ms = _parseTimestamp(rawTimestamp);
    if (ms <= 0) return 'Baru saja';

    final created = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    final diff = now.difference(created);

    if (diff.inSeconds < 60) {
      final sec = diff.inSeconds <= 0 ? 1 : diff.inSeconds;
      return '$sec detik yang lalu';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} menit yang lalu';
    }
    if (diff.inHours < 24 && created.day == now.day) {
      return '${diff.inHours} jam yang lalu';
    }

    final yesterday = now.subtract(const Duration(days: 1));
    if (created.year == yesterday.year &&
        created.month == yesterday.month &&
        created.day == yesterday.day) {
      return 'Kemarin';
    }

    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${created.day} ${months[created.month - 1]} ${created.year}';
  }

  @override
  void onClose() {
    _usersSub?.cancel();
    _petaksSub?.cancel();
    _approvalHistorySub?.cancel();
    super.onClose();
  }
}