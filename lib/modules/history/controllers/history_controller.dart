import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../data/models/history_model.dart';
import '../../../data/services/firebase_iot_service.dart';

class HistoryController extends GetxController {
  final FirebaseIotService _iotService = FirebaseIotService();
  StreamSubscription<DatabaseEvent>? _historySub;

  final allLogs = <HistoryLogModel>[].obs;
  final isLoading = true.obs;

  final isSearchVisible = false.obs;
  final searchController = TextEditingController();
  final searchQuery = ''.obs;
  final selectedDate = Rxn<DateTime>();

  @override
  void onInit() {
    super.onInit();
    _listenFirebaseHistory();
  }

  void _listenFirebaseHistory() {
    _historySub = _iotService.historyStream.listen(
      (DatabaseEvent event) {
        final raw = event.snapshot.value;
        final parsed = <HistoryLogModel>[];

        if (raw is Map) {
          raw.forEach((key, value) {
            if (value is Map) {
              parsed.add(
                HistoryLogModel.fromFirebase(key.toString(), value),
              );
            }
          });
        }

        // Urutkan dari riwayat terbaru ke terlama berdasarkan timestamp asli tiap item
        parsed.sort((a, b) => b.timestampMs.compareTo(a.timestampMs));

        allLogs.value = parsed;
        isLoading.value = false;
      },
      onError: (err) {
        debugPrint('[I-CARE] Gagal memuat riwayat Firebase: $err');
        isLoading.value = false;
      },
    );
  }

  /// Kelompok riwayat yang sudah difilter & dikelompokkan berdasarkan tanggal asli
  Map<String, List<HistoryLogModel>> get groupedLogs {
    final query = searchQuery.value.trim().toLowerCase();
    final filterDate = selectedDate.value;

    final filtered = allLogs.where((log) {
      if (query.isNotEmpty) {
        final matchTitle = log.title.toLowerCase().contains(query);
        final matchDuration = log.durationLabel.toLowerCase().contains(query);
        final matchMode =
            (log.isAutoMode ? 'otomatis' : 'manual').contains(query);
        if (!matchTitle && !matchDuration && !matchMode) return false;
      }

      if (filterDate != null) {
        final dt = log.recordedAt;
        if (dt == null) return false;
        if (dt.year != filterDate.year ||
            dt.month != filterDate.month ||
            dt.day != filterDate.day) {
          return false;
        }
      }

      return true;
    }).toList();

    final Map<String, List<HistoryLogModel>> grouped = {};
    for (final log in filtered) {
      final label = _formatGroupLabel(log.recordedAt);
      grouped.putIfAbsent(label, () => []).add(log);
    }
    return grouped;
  }

  String _formatGroupLabel(DateTime? dt) {
    if (dt == null) return 'Riwayat Sebelumnya';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final itemDay = DateTime(dt.year, dt.month, dt.day);
    final diffDays = today.difference(itemDay).inDays;

    if (diffDays == 0) return 'Hari Ini';
    if (diffDays == 1) return 'Kemarin';

    return HistoryLogModel.formatDate(dt);
  }

  void toggleSearch() {
    isSearchVisible.value = !isSearchVisible.value;
    if (!isSearchVisible.value) {
      searchController.clear();
      searchQuery.value = '';
    }
  }

  void onSearchChanged(String value) {
    searchQuery.value = value;
  }

  Future<void> pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate.value ?? now,
      firstDate: DateTime(2025),
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null) {
      selectedDate.value = picked;
    }
  }

  void clearDateFilter() {
    selectedDate.value = null;
  }

  @override
  void onClose() {
    _historySub?.cancel();
    searchController.dispose();
    super.onClose();
  }
}