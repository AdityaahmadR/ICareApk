import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../controllers/home_controller.dart';
import 'widgets/water_level_chart.dart';
import '../../../data/models/monitoring_model.dart';
import '../../history/views/history_view.dart';
import '../../profile/views/profile_view.dart';
import '../../admin/controllers/admin_controller.dart';
import '../../admin/views/admin_home_view.dart';
import '../../admin/views/admin_history_view.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      body: Obx(() {
        switch (controller.currentTabIndex.value) {
          case 1:
            return controller.isAdmin.value
                ? const AdminHistoryView()
                : const HistoryView();
          case 2:
            return const ProfileView();
          case 0:
          default:
            if (controller.isAdmin.value) {
              final adminCtrl = Get.put(AdminController());
              if (adminCtrl.isViewingSensorDashboard.value) {
                return Stack(
                  children: [
                    _buildDashboardContent(),
                    Positioned(
                      top: MediaQuery.of(context).padding.top + 8,
                      right: 84,
                      child: Material(
                        color: const Color(0xFF3E5E00),
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () =>
                              adminCtrl.isViewingSensorDashboard.value = false,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.arrow_back_rounded,
                                    color: AppColors.white, size: 15),
                                SizedBox(width: 4),
                                Text(
                                  'Panel Admin',
                                  style: TextStyle(
                                    color: AppColors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }
              return const AdminHomeView();
            }
            return _buildDashboardContent();
        }
      }),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  Widget _buildDashboardContent() {
    return RefreshIndicator(
      color: AppColors.primaryGreen,
      onRefresh: controller.refreshSensorData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Header Banner Hijau Membulat di Bagian Bawah
            _buildHeaderBanner(),

            // 2. Konten Utama Dashboard
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
              child: Obx(() {
                final data = controller.monitoringData.value;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Baris 1: Dua Kartu Sensor (Ketinggian Air & Debit Air)
                 Row(
                   children: [
                     Expanded(
                       child: _buildSensorCard(
                         title: 'Ketinggian Air',
                         value: data.waterLevelCm % 1 == 0
                             ? data.waterLevelCm.toInt().toString()
                             : data.waterLevelCm.toStringAsFixed(1),
                         unit: 'cm',
                         progress:
                             (data.waterLevelCm / data.maxWaterLevelCm)
                                 .clamp(0.0, 1.0),
                         status: data.waterLevelStatus,
                       ),
                     ),
                     const SizedBox(width: 14),
                     Expanded(
                       child: _buildSensorCard(
                         title: 'Debit Air',
                         value: data.waterFlowLpm % 1 == 0
                             ? data.waterFlowLpm.toInt().toString()
                             : data.waterFlowLpm.toStringAsFixed(1),
                         unit: 'L/mnt',
                         progress: (data.waterFlowLpm / data.maxWaterFlowLpm)
                             .clamp(0.0, 1.0),
                         status: data.waterFlowStatus,
                       ),
                     ),
                   ],
                 ),

                 const SizedBox(height: 14),

                // Baris 2: Kartu Total Volume Air (Langsung dari Firebase total_volume_liter)
                 Row(
                   children: [
                     Expanded(
                       child: _buildSensorCard(
                         title: 'Total Volume Air',
                         value: data.totalVolumeLiter
                             .toStringAsFixed(2)
                             .replaceFirst(RegExp(r'\.?0+$'), ''),
                         unit: 'L',
                         progress: (data.totalVolumeLiter /
                                 data.maxTotalVolumeLiter)
                             .clamp(0.0, 1.0),
                         status: data.volumeStatus,
                       ),
                     ),
                     const SizedBox(width: 14),
                     const Expanded(child: SizedBox.shrink()),
                   ],
                 ),

                 const SizedBox(height: 16),

                    // Baris 2: Kartu Kontrol Pompa Air
                    _buildPumpControlCard(
                      status: data.pumpStatus,
                      pressure: data.waterPressureBar,
                      relayOn: controller.isRelayOn.value,
                    ),

                    const SizedBox(height: 16),

                    // Baris 3: Kartu Grafik Ketinggian Air 24 Jam
                    _buildChartCard(data.history24h),

                    const SizedBox(height: 16),

                    // Baris 4: Kartu Putih Rekomendasi (Sesuai Desain Baru)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.cardShadow,
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: RichText(
                        text: TextSpan(
                          text: 'Rekomendasi: ',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            height: 1.45,
                            color: AppColors.primaryGreen,
                          ),
                          children: [
                            TextSpan(
                              text: data.recommendation,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderBanner() {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(Get.context!).padding.top + 18,
        left: 20,
        right: 20,
        bottom: 34,
      ),
      decoration: const BoxDecoration(
        color: AppColors.primaryGreen,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(36),
          bottomRight: Radius.circular(36),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Obx(() {
           final bool connected = controller.isNodeConnected.value;
           return Column(
             crossAxisAlignment: CrossAxisAlignment.start,
             children: [
               Text(
                 'Halo, ${controller.userName.value}',
                 style: const TextStyle(
                   fontSize: 28,
                   fontWeight: FontWeight.w800,
                   color: AppColors.white,
                   height: 1.15,
                 ),
               ),
               const SizedBox(height: 6),
               Text(
                 controller.currentDateText.value,
                 style: TextStyle(
                   fontSize: 13,
                   fontWeight: FontWeight.w500,
                   color: AppColors.white.withValues(alpha: 0.9),
                 ),
               ),
               const SizedBox(height: 12),
               // Pill Pembaca Node & Status Koneksi
               Container(
                 padding: const EdgeInsets.symmetric(
                   horizontal: 12,
                   vertical: 6,
                 ),
                 decoration: BoxDecoration(
                   color: const Color(0xFF3E5E00),
                   borderRadius: BorderRadius.circular(20),
                 ),
                 child: Row(
                   mainAxisSize: MainAxisSize.min,
                   children: [
                     Container(
                       width: 9,
                       height: 9,
                       decoration: BoxDecoration(
                         color: connected
                             ? const Color(0xFF7CB342)
                             : const Color(0xFFEF4444),
                         shape: BoxShape.circle,
                         border: Border.all(
                           color: AppColors.white.withValues(alpha: 0.45),
                           width: 1.2,
                         ),
                       ),
                     ),
                     const SizedBox(width: 8),
                     Flexible(
                       child: Text(
                         '${controller.nodeDisplayName.value}  •  ${connected ? 'Sensor Terhubung' : 'Sensor Terputus'}',
                         overflow: TextOverflow.ellipsis,
                         style: const TextStyle(
                           fontSize: 12,
                           fontWeight: FontWeight.w600,
                           color: AppColors.white,
                         ),
                       ),
                     ),
                   ],
                 ),
               ),
             ],
           );
         }),
        ),
          GestureDetector(
            onTap: () => controller.changeTab(2),
            child: Container(
              width: 54,
              height: 54,
              decoration: const BoxDecoration(
                color: AppColors.avatarBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person_outline_rounded,
                size: 38,
                color: Color(0xFF1F2937),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSensorCard({
    required String title,
    required String value,
    required String unit,
    required double progress,
    required String status,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: Colors.black,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                unit,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Progress Bar dengan sudut membulat
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: AppColors.progressTrack,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.progressBlue,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            status,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryGreen,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPumpControlCard({
    required String status,
    required bool relayOn,
    required double pressure,
  }) {
    final String formattedPressure =
        pressure.toStringAsFixed(1).replaceAll('.', ',');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Informasi Status & Tekanan Pompa
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pompa Air',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    status,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: relayOn
                          ? AppColors.primaryGreen
                          : AppColors.textMuted,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tekanan Air $formattedPressure Bar',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),

              // Toggle Otomatis / Manual
              Obx(() {
                final bool isAuto = controller.isAutoMode.value;
                return Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.progressTrack,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      _buildModeSegment(
                        label: 'Otomatis',
                        isActive: isAuto,
                        onTap: () => controller.setPumpMode(true),
                      ),
                      _buildModeSegment(
                        label: 'Manual',
                        isActive: !isAuto,
                        onTap: () => controller.setPumpMode(false),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),

          // Sakelar ON/OFF muncul otomatis saat mode Manual dipilih
          Obx(() {
            if (controller.isAutoMode.value) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.backgroundCream.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Saklar Relay Pompa',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    Switch(
                      value: controller.isRelayOn.value,
                      activeTrackColor: AppColors.primaryGreen,
                      onChanged: (val) => controller.toggleManualPump(val),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildModeSegment({
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primaryGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: isActive ? AppColors.white : AppColors.textDark,
          ),
        ),
      ),
    );
  }

  Widget _buildChartCard(List<SensorHistoryPoint> history24h) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Ketinggian air 24 jam',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              Text(
                'cm',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DualSensorChart(dataPoints: history24h),
        ],
      ),
    );
  }

  Widget _buildBottomNavBar() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 12,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Obx(
            () => Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(
                  index: 0,
                  icon: Icons.home_rounded,
                  label: 'Home',
                ),
                _buildNavItem(
                  index: 1,
                  icon: Icons.history_rounded,
                  label: 'Riwayat',
                ),
                _buildNavItem(
                  index: 2,
                  icon: Icons.account_circle_outlined,
                  label: 'Profile',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final bool isSelected = controller.currentTabIndex.value == index;
    final Color activeColor =
        isSelected ? AppColors.primaryGreen : const Color(0xFF1F2937);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => controller.changeTab(index),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 30,
              color: activeColor,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: activeColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}