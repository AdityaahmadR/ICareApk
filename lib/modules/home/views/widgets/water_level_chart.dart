import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/monitoring_model.dart';

class DualSensorChart extends StatefulWidget {
  final List<SensorHistoryPoint> dataPoints;

  const DualSensorChart({
    super.key,
    required this.dataPoints,
  });

  @override
  State<DualSensorChart> createState() => _DualSensorChartState();
}

class _DualSensorChartState extends State<DualSensorChart> {
  int? _selectedIndex;

  void _handleTouch(Offset localPosition, double chartWidth) {
    if (widget.dataPoints.length < 2 || chartWidth <= 0) return;

    final double stepX = chartWidth / (widget.dataPoints.length - 1);
    final int nearestIndex =
        (localPosition.dx / stepX).round().clamp(0, widget.dataPoints.length - 1);

    setState(() {
      _selectedIndex = nearestIndex;
    });
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.dataPoints;
    final SensorHistoryPoint? selectedPoint =
        (_selectedIndex != null && _selectedIndex! < points.length)
            ? points[_selectedIndex!]
            : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Legenda warna garis (Biru = Ketinggian Air, Merah = Debit Air)
        Row(
          children: [
            _buildLegendItem(
              color: AppColors.chartLineBlue,
              label: 'Ketinggian Air (cm)',
            ),
            const SizedBox(width: 16),
            _buildLegendItem(
              color: AppColors.chartLineRed,
              label: 'Debit Air (L/mnt)',
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Kartu Detail Tooltip saat garis grafik ditekan
        if (selectedPoint != null)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.backgroundCream.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.primaryGreen.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pukul ${selectedPoint.timeLabel}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _buildDetailBadge(
                          color: AppColors.chartLineBlue,
                          text:
                              'Tinggi: ${selectedPoint.waterLevelCm.toStringAsFixed(1)} cm',
                        ),
                        const SizedBox(width: 12),
                        _buildDetailBadge(
                          color: AppColors.chartLineRed,
                          text:
                              'Debit: ${selectedPoint.waterFlowLpm.toStringAsFixed(1)} L/mnt',
                        ),
                      ],
                    ),
                  ],
                ),
                GestureDetector(
                  onTap: () => setState(() => _selectedIndex = null),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          const Padding(
            padding: EdgeInsets.only(bottom: 6),
            child: Text(
              'Ketuk atau geser garis grafik untuk melihat detail',
              style: TextStyle(
                fontSize: 11,
                fontStyle: FontStyle.italic,
                color: AppColors.textMuted,
              ),
            ),
          ),

        // Area Kanvas Grafik Interaktif
        LayoutBuilder(
          builder: (context, constraints) {
            final double width = constraints.maxWidth;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) =>
                  _handleTouch(details.localPosition, width),
              onPanDown: (details) =>
                  _handleTouch(details.localPosition, width),
              onPanUpdate: (details) =>
                  _handleTouch(details.localPosition, width),
              child: SizedBox(
                height: 82,
                width: double.infinity,
                child: CustomPaint(
                  painter: _DualSensorLinePainter(
                    dataPoints: points,
                    selectedIndex: _selectedIndex,
                  ),
                ),
              ),
            );
          },
        ),

        const SizedBox(height: 10),

        // Label Sumbu Waktu Bawah
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '00.00',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            Text(
              '12.00',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            Text(
              'Sekarang',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLegendItem({required Color color, required String label}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
      ],
    );
  }

  Widget _buildDetailBadge({required Color color, required String text}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
      ],
    );
  }
}

class _DualSensorLinePainter extends CustomPainter {
  final List<SensorHistoryPoint> dataPoints;
  final int? selectedIndex;

  _DualSensorLinePainter({
    required this.dataPoints,
    required this.selectedIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (dataPoints.length < 2) return;

    const double minVal = 0.0;
    const double maxVal = 105.0;
    const double verticalPadding = 8.0;

    final double usableHeight = size.height - (verticalPadding * 2);
    final double stepX = size.width / (dataPoints.length - 1);

    // 1. Garis Bantu Horizontal Tipis
    final gridPaint = Paint()
      ..color = AppColors.inputBorder.withValues(alpha: 0.7)
      ..strokeWidth = 1.0;
    for (int g = 0; g <= 2; g++) {
      final double yGrid = verticalPadding + (usableHeight / 2) * g;
      canvas.drawLine(Offset(0, yGrid), Offset(size.width, yGrid), gridPaint);
    }

    // 2. Hitung Koordinat Garis Biru (Ketinggian Air) & Garis Merah (Debit Air)
    final bluePath = Path();
    final redPath = Path();
    final List<Offset> blueOffsets = [];
    final List<Offset> redOffsets = [];

    for (int i = 0; i < dataPoints.length; i++) {
      final double x = i * stepX;

      final double normWater =
          ((dataPoints[i].waterLevelCm - minVal) / (maxVal - minVal))
              .clamp(0.0, 1.0);
      final double yWater =
          size.height - verticalPadding - (normWater * usableHeight);

      final double normFlow =
          ((dataPoints[i].waterFlowLpm - minVal) / (maxVal - minVal))
              .clamp(0.0, 1.0);
      final double yFlow =
          size.height - verticalPadding - (normFlow * usableHeight);

      blueOffsets.add(Offset(x, yWater));
      redOffsets.add(Offset(x, yFlow));

      if (i == 0) {
        bluePath.moveTo(x, yWater);
        redPath.moveTo(x, yFlow);
      } else {
        bluePath.lineTo(x, yWater);
        redPath.lineTo(x, yFlow);
      }
    }

    // 3. Gambar Garis Merah (Debit Air)
    final redPaint = Paint()
      ..color = AppColors.chartLineRed
      ..strokeWidth = 2.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(redPath, redPaint);

    // 4. Gambar Garis Biru (Ketinggian Air)
    final bluePaint = Paint()
      ..color = AppColors.chartLineBlue
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(bluePath, bluePaint);

    // 5. Jika user menekan titik tertentu, tampilkan garis vertikal & titik sorot
    if (selectedIndex != null &&
        selectedIndex! >= 0 &&
        selectedIndex! < dataPoints.length) {
      final Offset selBlue = blueOffsets[selectedIndex!];
      final Offset selRed = redOffsets[selectedIndex!];

      final guideLinePaint = Paint()
        ..color = AppColors.textMuted.withValues(alpha: 0.55)
        ..strokeWidth = 1.5;
      canvas.drawLine(
        Offset(selBlue.dx, 0),
        Offset(selBlue.dx, size.height),
        guideLinePaint,
      );

      _drawHighlightedDot(canvas, selRed, AppColors.chartLineRed);
      _drawHighlightedDot(canvas, selBlue, AppColors.chartLineBlue);
    }
  }

  void _drawHighlightedDot(Canvas canvas, Offset center, Color color) {
    final haloPaint = Paint()
      ..color = color.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 9, haloPaint);

    final borderPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 5, borderPaint);

    final innerPaint = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 2.3, innerPaint);
  }

  @override
  bool shouldRepaint(covariant _DualSensorLinePainter oldDelegate) {
    return oldDelegate.dataPoints != dataPoints ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}