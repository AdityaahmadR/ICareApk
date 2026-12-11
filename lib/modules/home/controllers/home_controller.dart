import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/monitoring_model.dart';
import '../../../data/services/firebase_iot_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/services/local_prefs_service.dart';
import '../../../data/services/local_database_service.dart';

class HomeController extends GetxController {
  final FirebaseIotService _iotService = FirebaseIotService();
  StreamSubscription<DatabaseEvent>? _dataSubscription;
  StreamSubscription<DatabaseEvent>? _pumpSubscription;
  
  final currentTabIndex = 0.obs;
  final userName = 'User'.obs;
  final userEmail = 'user@gmail.com'.obs;
  final isAdmin = false.obs;
  final currentDateText =
      AppDateFormatter.formatFullIndonesianDate(DateTime.now()).obs;
  final isAutoMode = true.obs;
  final isConnected = false.obs;
  final isRelayOn = false.obs;
  final nodeDisplayName = 'Sawah Node 1'.obs;
  final isNodeConnected = false.obs;

  dynamic _latestDataTerkini;
  dynamic _latestStatusPompa;
  bool? _lastKnownRelayState;
  bool _initialLogChecked = false;
  DateTime? _lastControlActionAt;

  Timer? _nodeWatchdogTimer;

  final monitoringData = MonitoringModel(
    waterLevelCm: 0,
    waterLevelStatus: 'WARMUP',
    waterFlowLpm: 0,
    waterFlowStatus: 'Menunggu',
    pumpStatus: 'Mati',
    relayOn: false,
    waterPressureBar: 0.0,
    isAutoMode: true,
    ultrasonicValid: false,
    deviceReason: '',
    history24h: const [
      SensorHistoryPoint(timeLabel: '00.00', waterLevelCm: 52, waterFlowLpm: 68),
      SensorHistoryPoint(timeLabel: '12.00', waterLevelCm: 72, waterFlowLpm: 86),
      SensorHistoryPoint(timeLabel: 'Sekarang', waterLevelCm: 0, waterFlowLpm: 0),
    ],
    recommendation: 'Menghubungkan ke perangkat IoT di Firebase...',
  ).obs;

  @override
  void onInit() {
    super.onInit();
    currentDateText.value =
        AppDateFormatter.formatFullIndonesianDate(DateTime.now());

    // 1. Muat instan dari SharedPreferences
    userName.value = LocalPrefsService.userName;
    userEmail.value = LocalPrefsService.userEmail;
    isAdmin.value = LocalPrefsService.isAdmin;

    // 2. Sinkronkan jika ada pembaruan dari FirebaseAuth
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      if (currentUser.email != null && currentUser.email!.isNotEmpty) {
        userEmail.value = currentUser.email!;
      }
      if (currentUser.displayName != null &&
          currentUser.displayName!.trim().isNotEmpty) {
        userName.value = currentUser.displayName!;
      }
    }

    // 3. Muat cache pembacaan sensor terakhir dari SQLite sebelum stream online masuk
    _loadOfflineCacheFromSqlite();
    _listenToRealtimeDatabase();
    refreshSensorData();

    // 4. Pantau berkala setiap 15 detik apakah node masih mengirim pembaruan
    _nodeWatchdogTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      final lastMs = monitoringData.value.lastUpdateEpochMs;
      if (lastMs > 0) {
        final ageMs = DateTime.now().millisecondsSinceEpoch - lastMs;
        if (ageMs > 180000) {
          isNodeConnected.value = false;
        }
      }
    });
  }

  Future<void> _loadOfflineCacheFromSqlite() async {
    final latest = await LocalDatabaseService.getLatestSnapshot();
    if (latest != null && !isConnected.value) {
      final cachedLevel = (latest['tinggi_air_cm'] as num?)?.toDouble() ?? 0.0;
      final cachedFlow = (latest['debit_air_lpm'] as num?)?.toDouble() ?? 0.0;
      final cachedPumpOn = (latest['pompa_menyala'] as int?) == 1;
      final cachedAuto = (latest['mode_otomatis'] as int?) == 1;

      isRelayOn.value = cachedPumpOn;
      isAutoMode.value = cachedAuto;
      monitoringData.value = MonitoringModel(
        waterLevelCm: cachedLevel,
        waterLevelStatus: 'Cache Lokal',
        waterFlowLpm: cachedFlow,
        waterFlowStatus: 'Cache Lokal',
        pumpStatus: cachedPumpOn ? 'Aktif' : 'Mati',
        relayOn: cachedPumpOn,
        waterPressureBar: 0.0,
        isAutoMode: cachedAuto,
        ultrasonicValid: true,
        deviceReason: 'OFFLINE_CACHE',
        history24h: monitoringData.value.history24h,
        recommendation:
            'Menampilkan data terakhir dari SQLite lokal (${cachedLevel.toStringAsFixed(1)} cm). Menyambungkan ke Firebase...',
      );
    }
  }

  void _listenToRealtimeDatabase() {
    _dataSubscription = _iotService.currentDataStream.listen(
      (DatabaseEvent event) {
        isConnected.value = true;
        _latestDataTerkini = event.snapshot.value;
        _syncCombinedTelemetry();
      },
      onError: (error) {
        isConnected.value = false;
        debugPrint('Firebase data_terkini Error: $error');
      },
    );

    _pumpSubscription = _iotService.pumpStatusStream.listen(
      (DatabaseEvent event) {
        isConnected.value = true;
        _latestStatusPompa = event.snapshot.value;
        _syncCombinedTelemetry();
      },
      onError: (error) {
        debugPrint('Firebase status_pompa Error: $error');
      },
    );
  }

  Future<void> _syncCombinedTelemetry() async {
    if (_latestDataTerkini == null && _latestStatusPompa == null) return;

    final parsed = MonitoringModel.fromFirebase({
      'data_terkini': _latestDataTerkini ?? {},
      'status_pompa': _latestStatusPompa ?? {},
    });
    monitoringData.value = parsed;
    nodeDisplayName.value = parsed.nodeDisplayName;
    isNodeConnected.value = isConnected.value && parsed.isNodeConnected;

    final bool isCoolingDown = _lastControlActionAt != null &&
        DateTime.now().difference(_lastControlActionAt!).inSeconds < 4;

    // Hanya ikuti status_pompa jika mode sedang Otomatis
    if (!isCoolingDown) {
      isAutoMode.value = parsed.isAutoMode;
      isRelayOn.value = parsed.relayOn;
    }

    if (!_initialLogChecked && _latestDataTerkini != null) {
      _initialLogChecked = true;
      _lastKnownRelayState = parsed.relayOn;
      try {
        final alreadyHasLogs = await _iotService.hasHistoryLogs();
        if (!alreadyHasLogs) {
          await _iotService.addHistoryLog(
            title: parsed.relayOn
                ? (parsed.isAutoMode
                    ? 'Pompa Menyala Otomatis'
                    : 'Pompa Menyala')
                : 'Pompa Mati',
            waterLevelCm: parsed.waterLevelCm,
            durationLabel: 'Pemantauan Real-time',
            isPumpOn: parsed.relayOn,
            isAutoMode: parsed.isAutoMode,
          );
        }
      } catch (e) {
        _initialLogChecked = false;
      }
    } else if (_lastKnownRelayState != null &&
        _lastKnownRelayState != parsed.relayOn) {
      _lastKnownRelayState = parsed.relayOn;
      final logTitle = parsed.relayOn
          ? (parsed.isAutoMode ? 'Pompa Menyala Otomatis' : 'Pompa Menyala')
          : 'Pompa Mati';
      final logDuration =
          parsed.isAutoMode ? 'Kontrol Otomatis' : 'Kontrol Manual';

      // Simpan ke SQLite lokal jika fitur cache aktif
      if (LocalPrefsService.isOfflineCacheEnabled) {
        await LocalDatabaseService.insertHistoryLog(
          title: logTitle,
          waterLevelCm: parsed.waterLevelCm,
          waterFlowLpm: parsed.waterFlowLpm,
          durationLabel: logDuration,
          isPumpOn: parsed.relayOn,
          isAutoMode: parsed.isAutoMode,
        );
      }

      try {
        await _iotService.addHistoryLog(
          title: logTitle,
          waterLevelCm: parsed.waterLevelCm,
          durationLabel: logDuration,
          isPumpOn: parsed.relayOn,
          isAutoMode: parsed.isAutoMode,
        );
      } catch (e) {
        debugPrint('[I-CARE] Gagal catat perubahan pompa: $e');
      }
    }
  }

  void changeTab(int index) {
    currentTabIndex.value = index;
  }

  Future<void> setPumpMode(bool auto) async {
    if (isAutoMode.value == auto) return;
    final bool previousMode = isAutoMode.value;
    _lastControlActionAt = DateTime.now();
    isAutoMode.value = auto;

    try {
      await _iotService.updatePumpMode(
        auto,
        currentRelayOn: isRelayOn.value,
      );
      debugPrint(
          '[I-CARE] Sukses kirim desired -> autoMode: $auto, relayOn: ${isRelayOn.value}');

      Get.snackbar(
        'Mode Pompa Diubah',
        auto
            ? 'Pompa beralih ke mode Otomatis.'
            : 'Pompa beralih ke mode Manual.',
        backgroundColor: AppColors.primaryGreen,
        colorText: AppColors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 2),
      );

      try {
        await _iotService.addHistoryLog(
          title: auto ? 'Mode Operasi Otomatis' : 'Mode Operasi Manual',
          waterLevelCm: monitoringData.value.waterLevelCm,
          durationLabel: 'Diubah Pengguna',
          isPumpOn: isRelayOn.value,
          isAutoMode: auto,
        );
      } catch (logErr) {
        debugPrint('[I-CARE] Gagal catat log riwayat: $logErr');
      }
    } catch (e) {
      debugPrint('[I-CARE] Gagal ubah mode pompa: $e');
      _lastControlActionAt = null;
      isAutoMode.value = previousMode;
      Get.snackbar(
        'Gagal Mengirim Perintah',
        e.toString(),
        backgroundColor: Colors.red.shade700,
        colorText: AppColors.white,
      );
    }
  }

  Future<void> toggleManualPump(bool turnOn) async {
    final bool previousState = isRelayOn.value;
    _lastControlActionAt = DateTime.now();
    isRelayOn.value = turnOn;
    _lastKnownRelayState = turnOn;

    try {
      await _iotService.updateManualRelay(turnOn);
      debugPrint('[I-CARE] Sukses kirim pompa_menyala -> $turnOn');

      Get.snackbar(
        'Kontrol Pompa Manual',
        turnOn
            ? 'Perintah NYALAKAN pompa dikirim.'
            : 'Perintah MATIKAN pompa dikirim.',
        backgroundColor: AppColors.primaryGreen,
        colorText: AppColors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 2),
      );

      try {
        await _iotService.addHistoryLog(
          title: turnOn ? 'Pompa Menyala' : 'Pompa Mati',
          waterLevelCm: monitoringData.value.waterLevelCm,
          durationLabel: 'Kontrol Manual',
          isPumpOn: turnOn,
          isAutoMode: false,
        );
      } catch (logErr) {
        debugPrint('[I-CARE] Gagal catat log riwayat: $logErr');
      }
    } catch (e) {
      debugPrint('[I-CARE] Gagal kontrol pompa: $e');
      _lastControlActionAt = null;
      isRelayOn.value = previousState;
      _lastKnownRelayState = previousState;
      Get.snackbar(
        'Gagal Mengontrol Pompa',
        e.toString(),
        backgroundColor: Colors.red.shade700,
        colorText: AppColors.white,
      );
    }
  }

  Future<void> refreshSensorData() async {
    try {
      final latest = await _iotService.fetchLatestSnapshotOnce();
      isConnected.value = true;
      if (latest['data_terkini'] != null) {
        _latestDataTerkini = latest['data_terkini'];
      }
      if (latest['status_pompa'] != null) {
        _latestStatusPompa = latest['status_pompa'];
      }
      await _syncCombinedTelemetry();
    } catch (e) {
      debugPrint('[I-CARE] Gagal refresh snapshot Firebase: $e');
    }
  }

  Future<void> updateUserDisplayName(String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await user.updateDisplayName(trimmed);
        await user.reload();
      }
      await LocalPrefsService.updateUserName(trimmed);
      userName.value = trimmed;
      Get.back();
      Get.snackbar(
        'Profil Diperbarui',
        'Nama pengguna berhasil diubah menjadi $trimmed.',
        backgroundColor: AppColors.primaryGreen,
        colorText: AppColors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      Get.snackbar(
        'Gagal Memperbarui Profil',
        'Terjadi kesalahan saat menyimpan nama pengguna.',
        backgroundColor: Colors.red.shade700,
        colorText: AppColors.white,
      );
    }
  }

  Future<void> logout() async {
    try {
      await LocalPrefsService.clearSession();
      await FirebaseAuth.instance.signOut();
      Get.offAllNamed('/login');
    } catch (e) {
      Get.snackbar(
        'Gagal Keluar',
        'Terjadi kesalahan saat keluar dari akun.',
        backgroundColor: Colors.red.shade700,
        colorText: AppColors.white,
      );
    }
  }

  @override
  void onClose() {
    _dataSubscription?.cancel();
    _pumpSubscription?.cancel();
    _nodeWatchdogTimer?.cancel();
    super.onClose();
  }
}