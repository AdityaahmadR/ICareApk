import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

class FirebaseIotService {
  static const String _databaseUrl =
      'https://icareiot-default-rtdb.asia-southeast1.firebasedatabase.app/';

  // Jika data sensor berada di dalam folder node tertentu (misal 'devices/esp32_01'),
  // isi nama path-nya di bawah ini. Biarkan kosong ('') jika langsung di root '/'.
  static const String rootNodePath = 'devices/ESP32_Gateway';

  late final FirebaseDatabase _database;
  late final DatabaseReference _rootRef;

  FirebaseIotService() {
    _database = FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: _databaseUrl,
    );
    _rootRef = rootNodePath.isEmpty
        ? _database.ref()
        : _database.ref(rootNodePath);
  }

  /// Stream real-time khusus data sensor terkini ('data_terkini')
  Stream<DatabaseEvent> get currentDataStream =>
      _rootRef.child('data_terkini').onValue;

  /// Stream real-time status & mode pompa ('status_pompa')
  Stream<DatabaseEvent> get pumpStatusStream =>
      _rootRef.child('status_pompa').onValue;

  /// Mengambil snapshot terbaru secara langsung (untuk inisialisasi & pull-to-refresh)
  Future<Map<String, dynamic>> fetchLatestSnapshotOnce() async {
    final dataSnap = await _rootRef.child('data_terkini').get();
    final pumpSnap = await _rootRef.child('status_pompa').get();
    return {
      'data_terkini': dataSnap.value,
      'status_pompa': pumpSnap.value,
    };
  }

  /// Stream riwayat aktivitas pompa & ketinggian air
  Stream<DatabaseEvent> get historyStream =>
      _rootRef.child('riwayat').limitToLast(50).onValue;

  /// Mengecek apakah node 'riwayat' sudah memiliki catatan sebelumnya
  Future<bool> hasHistoryLogs() async {
    final snapshot = await _rootRef.child('riwayat').limitToFirst(1).get();
    return snapshot.exists && snapshot.value != null;
  }

  /// Menyimpan catatan riwayat aktual dengan timestamp permanen ke Firebase
  Future<void> addHistoryLog({
    required String title,
    required double waterLevelCm,
    required String durationLabel,
    required bool isPumpOn,
    required bool isAutoMode,
  }) async {
    final now = DateTime.now();
    final localIso =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')} '
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}:'
        '${now.second.toString().padLeft(2, '0')}';

    await _rootRef.child('riwayat').push().set({
      'judul': title,
      'tinggi_air_cm': waterLevelCm,
      'durasi': durationLabel,
      'pompa_menyala': isPumpOn,
      'mode_otomatis': isAutoMode,
      'timestamp_ms': ServerValue.timestamp,
      'waktu_lokal': localIso,
    });
  }

  /// Mengirim perintah mode operasi ke node 'desired' agar dieksekusi ESP32
  Future<void> updatePumpMode(
    bool isAutoMode, {
    required bool currentRelayOn,
  }) async {
    await _rootRef.child('desired').update({
      'autoMode': isAutoMode,
      'relayOn': currentRelayOn,
      'updatedAtMs': ServerValue.timestamp,
    });
  }

  /// Mengirim perintah hidup/mati pompa saat mode Manual ke node 'desired'
  Future<void> updateManualRelay(bool turnOn) async {
    await _rootRef.child('desired').update({
      'autoMode': false,
      'relayOn': turnOn,
      'updatedAtMs': ServerValue.timestamp,
    });
  }
}