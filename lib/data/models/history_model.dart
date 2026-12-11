class HistoryLogModel {
  final String id;
  final String title;
  final double waterLevelCm;
  final String durationLabel;
  final bool isPumpOn;
  final bool isAutoMode;
  final int timestampMs;
  final DateTime? recordedAt;
  final String dateText;
  final String timeText;

  const HistoryLogModel({
    required this.id,
    required this.title,
    required this.waterLevelCm,
    required this.durationLabel,
    required this.isPumpOn,
    required this.isAutoMode,
    required this.timestampMs,
    required this.recordedAt,
    required this.dateText,
    required this.timeText,
  });

  factory HistoryLogModel.fromFirebase(String id, Map<dynamic, dynamic> map) {
    final DateTime? exactTime = _extractImmutableDateTime(map);
    final int exactMs = exactTime?.millisecondsSinceEpoch ?? 0;

    return HistoryLogModel(
      id: id,
      title: (map['judul'] ?? map['title'] ?? 'Aktivitas Pompa').toString(),
      waterLevelCm: _parseDouble(
        map['tinggi_air_cm'] ??
            map['jarak_sensor_ke_air_cm'] ??
            map['tinggi_air_sawah_cm'],
      ),
      durationLabel:
          (map['durasi'] ?? map['keterangan'] ?? 'Pemantauan').toString(),
      isPumpOn: map['pompa_menyala'] == true || map['pompa_menyala'] == 1,
      isAutoMode: map['mode_otomatis'] != false && map['mode_otomatis'] != 0,
      timestampMs: exactMs,
      recordedAt: exactTime,
      dateText: exactTime != null ? formatDate(exactTime) : 'Tanggal tidak tercatat',
      timeText: exactTime != null ? formatTime(exactTime) : '--.--',
    );
  }

  /// Mengekstrak waktu kejadian asli dari Firebase tanpa pernah memakai DateTime.now()
  static DateTime? _extractImmutableDateTime(Map<dynamic, dynamic> map) {
    final int epochMs = _parseEpochMs(
      map['timestamp_ms'] ??
          map['waktu_update_server'] ??
          map['waktu_terima_epoch_ms'] ??
          map['timestamp'] ??
          map['created_at_ms'],
    );
    if (epochMs > 0) {
      return DateTime.fromMillisecondsSinceEpoch(epochMs);
    }

    final rawLocal = (map['waktu_lokal'] ?? '').toString().trim();
    if (rawLocal.isNotEmpty) {
      final parsedStr = DateTime.tryParse(rawLocal.replaceFirst(' ', 'T'));
      if (parsedStr != null) return parsedStr;
    }

    return null;
  }

  static int _parseEpochMs(dynamic raw) {
    int val = 0;
    if (raw is int) {
      val = raw;
    } else if (raw is num) {
      val = raw.toInt();
    } else if (raw is String) {
      val = int.tryParse(raw.trim()) ?? 0;
    }

    if (val <= 0) return 0;
    // Konversi otomatis jika timestamp dari mikrokontroler masih dalam detik (10 digit)
    if (val < 100000000000) {
      return val * 1000;
    }
    return val;
  }

  static double _parseDouble(dynamic raw) {
    if (raw is num) return raw.toDouble();
    if (raw is String) return double.tryParse(raw) ?? 0.0;
    return 0.0;
  }

  static String formatDate(DateTime date) {
    const months = [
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  static String formatTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour.$minute';
  }
}