import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/history_model.dart';
import '../../home/controllers/home_controller.dart';
import '../controllers/history_controller.dart';

class HistoryView extends GetView<HistoryController> {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      body: Column(
        children: [
          // 1. Header Hijau Membulat di Bagian Bawah
          _buildHeaderBanner(),

          // 2. Area Konten Riwayat yang Bisa Di-scroll
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primaryGreen,
                  ),
                );
              }

              final grouped = controller.groupedLogs;

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Kolom Pencarian (muncul saat ikon kaca pembesar diketuk)
                    if (controller.isSearchVisible.value)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: TextField(
                          controller: controller.searchController,
                          onChanged: controller.onSearchChanged,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textDark,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Cari aktivitas pompa atau mode...',
                            hintStyle: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textHint,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: AppColors.textMuted,
                              size: 20,
                            ),
                            suffixIcon: IconButton(
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                              onPressed: controller.toggleSearch,
                            ),
                            filled: true,
                            fillColor: AppColors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.inputBorder,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.inputBorder,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.primaryGreen,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),

                    // Chip Filter Tanggal (muncul saat tanggal dipilih dari kalender)
                    if (controller.selectedDate.value != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryGreen,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Filter: ${HistoryLogModel.formatDate(controller.selectedDate.value!)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.white,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                GestureDetector(
                                  onTap: controller.clearDateFilter,
                                  child: const Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                    color: AppColors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                    // Jika hasil filter kosong
                    if (grouped.isEmpty)
                      _buildEmptyState(context)
                    else
                      ..._buildGroupedSections(context, grouped),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderBanner() {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(Get.context!).padding.top + 18,
        left: 20,
        right: 20,
        bottom: 30,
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Riwayat',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.white,
              height: 1.15,
            ),
          ),
          GestureDetector(
            onTap: () {
              if (Get.isRegistered<HomeController>()) {
                Get.find<HomeController>().changeTab(2);
              }
            },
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

  List<Widget> _buildGroupedSections(
    BuildContext context,
    Map<String, List<HistoryLogModel>> grouped,
  ) {
    final List<Widget> widgets = [];
    int sectionIndex = 0;

    grouped.forEach((groupTitle, items) {
      // Baris Judul Grup ("Hari Ini", "Kemarin", dll.)
      widgets.add(
        Padding(
          padding: EdgeInsets.only(
            top: sectionIndex == 0 ? 0 : 8,
            bottom: 12,
            left: 2,
            right: 2,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                groupTitle,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              // Ikon Search & Kalender hanya tampil di baris header pertama
              if (sectionIndex == 0)
                Row(
                  children: [
                    GestureDetector(
                      onTap: controller.toggleSearch,
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.search_rounded,
                          size: 24,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: () => controller.pickDate(context),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.calendar_today_outlined,
                          size: 22,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      );

      // Daftar Kartu Riwayat di dalam grup tersebut
      for (final log in items) {
        widgets.add(_buildHistoryCard(log));
        widgets.add(const SizedBox(height: 14));
      }

      sectionIndex++;
    });

    return widgets;
  }

  Widget _buildHistoryCard(HistoryLogModel log) {
    final String formattedLevel = log.waterLevelCm % 1 == 0
        ? log.waterLevelCm.toInt().toString()
        : log.waterLevelCm.toStringAsFixed(1);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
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
          // Baris Atas: Ikon Lingkaran + Judul & Detail Ketinggian Air
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: log.isPumpOn
                      ? AppColors.historyGreenBadge
                      : AppColors.historyRedBadge,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.water_drop_rounded,
                  size: 24,
                  color: log.isPumpOn
                      ? AppColors.historyGreenIconDark
                      : AppColors.white,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      log.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Colors.black,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tinggi Air: $formattedLevel cm  •  ${log.durationLabel}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          Divider(
            height: 1,
            thickness: 1,
            color: AppColors.inputBorder.withValues(alpha: 0.8),
          ),
          const SizedBox(height: 10),

          // Baris Bawah: Waktu & Pill Mode Operasi
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.access_time_rounded,
                    size: 16,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${log.dateText} • ${log.timeText}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF4B5563),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  const Text(
                    'Mode Operasi: ',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF4B5563),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: log.isAutoMode
                          ? AppColors.historyGreenBadge
                          : AppColors.historyManualPill,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      log.isAutoMode ? 'Otomatis' : 'Manual',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Riwayat',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: controller.toggleSearch,
                    child: const Icon(Icons.search_rounded, size: 24),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => controller.pickDate(context),
                    child: const Icon(Icons.calendar_today_outlined, size: 22),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 60),
          const Icon(
            Icons.history_toggle_off_rounded,
            size: 56,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 12),
          const Text(
            'Tidak ada data riwayat yang cocok',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }
}