class SensorHistoryPoint {
  final String timeLabel;
  final double waterLevelCm;
  final double waterFlowLpm;

  const SensorHistoryPoint({
    required this.timeLabel,
    required this.waterLevelCm,
    required this.waterFlowLpm,
  });
}

class MonitoringModel {
  final double waterLevelCm;
  final double maxWaterLevelCm;
  final String waterLevelStatus;
  final double waterFlowLpm;
  final double maxWaterFlowLpm;
  final String waterFlowStatus;
  final double totalVolumeLiter;
  final double maxTotalVolumeLiter;
  final String volumeStatus;
  final String pumpStatus;
  final bool relayOn;
  final double waterPressureBar;
  final bool isAutoMode;
  final bool ultrasonicValid;
  final String deviceReason;
  final String nodeId;
  final bool isNodeConnected;
  final int lastUpdateEpochMs;
  final List<SensorHistoryPoint> history24h;
  final String recommendation;

  const MonitoringModel({
    required this.waterLevelCm,
    this.maxWaterLevelCm = 100.0,
    required this.waterLevelStatus,
    required this.waterFlowLpm,
    this.maxWaterFlowLpm = 120.0,
    required this.waterFlowStatus,
    this.totalVolumeLiter = 0.0,
    this.maxTotalVolumeLiter = 500.0,
    this.volumeStatus = 'Normal',
    required this.pumpStatus,
    required this.relayOn,
    required this.waterPressureBar,
    required this.isAutoMode,
    required this.ultrasonicValid,
    required this.deviceReason,
    this.nodeId = 'NODE_01',
    this.isNodeConnected = false,
    this.lastUpdateEpochMs = 0,
    required this.history24h,
    required this.recommendation,
  });

  /// Mengubah ID node teknis (misal 'NODE_01') menjadi label ramah pengguna ('Sawah Node 1')
  String get nodeDisplayName {
    final clean = nodeId.trim();
    if (clean.isEmpty) return 'Sawah Node 1';
    if (clean.toLowerCase().contains('sawah')) return clean;

    final match = RegExp(r'(\d+)').firstMatch(clean);
    if (match != null) {
      final number = int.tryParse(match.group(1)!) ?? 1;
      return 'Sawah Node $number';
    }
    return clean;
  }

  factory MonitoringModel.fromFirebase(dynamic raw) {
    final Map<String, dynamic> root =
        raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};

    final Map<String, dynamic> latest = root['data_terkini'] is Map
        ? Map<String, dynamic>.from(root['data_terkini'])
        : root;

    final Map<String, dynamic> pump = root['status_pompa'] is Map
        ? Map<String, dynamic>.from(root['status_pompa'])
        : <String, dynamic>{};

    double parseDouble(dynamic val, [double fallback = 0.0]) {
      if (val is num) return val.toDouble();
      if (val is String) return double.tryParse(val) ?? fallback;
      return fallback;
    }

    int parseInt(dynamic val, [int fallback = 0]) {
      if (val is int) return val;
      if (val is num) return val.toInt();
      if (val is String) return int.tryParse(val) ?? fallback;
      return fallback;
    }

    final bool sensorConnected = latest['sensor_terhubung'] == true;
    final bool loraOnline = latest['koneksi_lora'] == true;
    final bool sensorValid = latest['sensor_air_valid'] == true;
    final String nodeId = (latest['id_node'] ?? 'NODE_01').toString();

    final int updatedServerMs = parseInt(latest['waktu_update_server']);
    final int receivedEpochMs = parseInt(latest['waktu_terima_epoch_ms']);
    final int lastEpochMs =
        updatedServerMs > 0 ? updatedServerMs : receivedEpochMs;

    // Cek apakah node aktif & data belum kedaluwarsa (> 3 menit dianggap terputus)
    final bool isFreshData = lastEpochMs == 0 ||
        (DateTime.now().millisecondsSinceEpoch - lastEpochMs) <= 180000;
    final bool nodeOnline = sensorConnected && loraOnline && isFreshData;

    final double waterLevel = parseDouble(
      latest['jarak_sensor_ke_air_cm'] ?? latest['tinggi_air_sawah_cm'],
    );
    final double waterFlow = parseDouble(latest['debit_air_lpm']);
    final double totalVolume = parseDouble(latest['total_volume_liter']);

    final String modeStr =
        (pump['mode_operasi'] ?? 'OTOMATIS').toString().toUpperCase();
    final bool isAuto = modeStr != 'MANUAL';
    final bool relayOn = pump['pompa_menyala'] == true ||
        (pump['pompa_menyala'] == null && latest['pompa_menyala'] == true);

    final double pressure = parseDouble(
      pump['tekanan_air_bar'] ?? latest['tekanan_air_bar'],
      relayOn ? 1.2 : 0.0,
    );

    final double autoOffCm = parseDouble(pump['batas_mati_otomatis_cm'], 80.0);
    final double autoOnCm = parseDouble(pump['batas_nyala_otomatis_cm'], 90.0);
    final String reason = (pump['keterangan_status'] ?? '').toString();

    final String levelStatus = !sensorConnected
        ? 'Terputus'
        : waterLevel <= 0
            ? 'Menunggu'
            : waterLevel <= autoOffCm
                ? 'Normal' 
                : 'Tinggi';

    final String flowStatus = !sensorConnected
        ? 'Terputus'
        : waterFlow >= 0
            ? 'Normal'
            : 'Menunggu';

    final String volStatus = !sensorConnected
        ? 'Terputus'
        : totalVolume <= 0
            ? 'Kosong'
            : totalVolume < 40
                ? 'Rendah'
                : 'Normal';

    final String recText = !nodeOnline
        ? 'Perangkat $nodeId terputus. Periksa daya atau koneksi LoRa pada node lapangan.'
        : !isAuto
            ? 'Mode manual aktif. Gunakan tombol di atas untuk menyalakan atau mematikan pompa.'
            : 'Level air sudah ideal, pompa otomatis akan mati saat mencapai ${autoOffCm.toStringAsFixed(0)}cm (menyala pada jarak ≥ ${autoOnCm.toStringAsFixed(0)}cm).';

    return MonitoringModel(
      waterLevelCm: waterLevel,
      waterLevelStatus: levelStatus,
      waterFlowLpm: waterFlow,
      waterFlowStatus: flowStatus,
      totalVolumeLiter: totalVolume,
      volumeStatus: volStatus,
      pumpStatus: relayOn ? 'Aktif' : 'Normal',
      relayOn: relayOn,
      waterPressureBar: pressure,
      isAutoMode: isAuto,
      ultrasonicValid: sensorValid,
      deviceReason: reason,
      nodeId: nodeId,
      isNodeConnected: nodeOnline,
      lastUpdateEpochMs: lastEpochMs,
      history24h: [
        const SensorHistoryPoint(
          timeLabel: '00.00',
          waterLevelCm: 52,
          waterFlowLpm: 68,
        ),
        const SensorHistoryPoint(
          timeLabel: '12.00',
          waterLevelCm: 72,
          waterFlowLpm: 86,
        ),
        SensorHistoryPoint(
          timeLabel: 'Sekarang',
          waterLevelCm: waterLevel,
          waterFlowLpm: waterFlow,
        ),
      ],
      recommendation: recText,
    );
  }
}