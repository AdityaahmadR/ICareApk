import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../home/controllers/home_controller.dart';
import '../controllers/admin_controller.dart';

class AdminHistoryView extends StatelessWidget {
  const AdminHistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    final homeController = Get.find<HomeController>();
    final adminController = Get.put(AdminController());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Header Hijau Membulat ("History" + Avatar Profil)
        _buildHeaderBanner(context, homeController),

        // 2. Konten Daftar Riwayat Approval
        Expanded(
          child: Obx(() {
            final items = adminController.filteredApprovalHistory;
            final bool isSearching = adminController.isHistorySearchOpen.value;
            final DateTime? pickedDate =
                adminController.selectedHistoryDate.value;

            // Kelompokkan item berdasarkan label tanggal ('Hari Ini', 'Kemarin', dll.)
            final Map<String, List<dynamic>> grouped = {};
            for (final item in items) {
              final label = adminController
                  .formatHistoryGroupLabel(item['action_at_ms']);
              grouped.putIfAbsent(label, () => []).add(item);
            }

            final groupEntries = grouped.entries.toList();

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Kotak Pencarian (muncul saat ikon kaca pembesar diklik)
                  if (isSearching)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: const [
                            BoxShadow(
                              color: AppColors.cardShadow,
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: TextField(
                          autofocus: true,
                          onChanged: (val) =>
                              adminController.historySearchQuery.value = val,
                          decoration: InputDecoration(
                            hintText: 'Cari nama atau email pendaftar...',
                            hintStyle: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textMuted,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: AppColors.primaryGreen,
                            ),
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.close_rounded, size: 20),
                              onPressed: () {
                                adminController.historySearchQuery.value = '';
                                adminController.isHistorySearchOpen.value =
                                    false;
                              },
                            ),
                            border: InputBorder.none,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ),

                  // Chip Indikator Filter Tanggal (jika tanggal kalender dipilih)
                  if (pickedDate != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: InputChip(
                          backgroundColor: AppColors.white,
                          label: Text(
                            'Filter: ${pickedDate.day}/${pickedDate.month}/${pickedDate.year}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                          deleteIcon: const Icon(Icons.close, size: 16),
                          onDeleted: () =>
                              adminController.selectedHistoryDate.value = null,
                        ),
                      ),
                    ),

                  // Jika belum ada riwayat sama sekali
                  if (groupEntries.isEmpty) ...[
                    _buildSectionHeaderRow(
                      context,
                      adminController,
                      title: 'Hari Ini',
                      showActions: true,
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.cardShadow,
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Text(
                        'Belum ada riwayat persetujuan atau penolakan pendaftaran.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ] else
                    // Tampilkan kelompok tanggal beserta kartu-kartunya
                    ...List.generate(groupEntries.length, (groupIndex) {
                      final entry = groupEntries[groupIndex];
                      return Padding(
                        padding: EdgeInsets.only(
                          top: groupIndex == 0 ? 0 : 8,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildSectionHeaderRow(
                              context,
                              adminController,
                              title: entry.key,
                              showActions: groupIndex == 0,
                            ),
                            const SizedBox(height: 10),
                            ...entry.value.map(
                              (item) => _buildHistoryCard(
                                adminController,
                                item,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildHeaderBanner(
    BuildContext context,
    HomeController homeController,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        22,
        MediaQuery.of(context).padding.top + 18,
        22,
        26,
      ),
      decoration: const BoxDecoration(
        color: AppColors.primaryGreen,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'History',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.white,
              height: 1.15,
            ),
          ),
          GestureDetector(
            onTap: () => homeController.changeTab(2),
            child: Container(
              width: 54,
              height: 54,
              decoration: const BoxDecoration(
                color: Color(0xFFD9D9D9),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person_outline_rounded,
                size: 32,
                color: Color(0xFF1F2937),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeaderRow(
    BuildContext context,
    AdminController controller, {
    required String title,
    required bool showActions,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: Color(0xFF111827),
          ),
        ),
        if (showActions)
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  controller.isHistorySearchOpen.value =
                      !controller.isHistorySearchOpen.value;
                  if (!controller.isHistorySearchOpen.value) {
                    controller.historySearchQuery.value = '';
                  }
                },
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.search_rounded,
                    size: 24,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () async {
                  final now = DateTime.now();
                  final picked = await showDatePicker(
                    context: context,
                    initialDate:
                        controller.selectedHistoryDate.value ?? now,
                    firstDate: DateTime(2025),
                    lastDate: DateTime(now.year + 1),
                  );
                  if (picked != null) {
                    controller.selectedHistoryDate.value = picked;
                  }
                },
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.calendar_today_outlined,
                    size: 22,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildHistoryCard(
    AdminController controller,
    Map<String, dynamic> item,
  ) {
    final bool isApproved =
        (item['status'] ?? 'approved').toString() == 'approved';
    final String name = (item['name'] ?? 'Nama User').toString();
    final String email = (item['email'] ?? 'user@gmail.com').toString();
    final String timeText =
        controller.formatHistoryItemTimestamp(item['action_at_ms']);

    final Color avatarCircleColor =
        isApproved ? const Color(0xFF85A93E) : const Color(0xFFBD5353);
    final Color avatarIconColor =
        isApproved ? const Color(0xFF1F2937) : AppColors.white;
    final Color badgeColor =
        isApproved ? AppColors.primaryGreen : const Color(0xFFDC2626);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // Baris Atas: Avatar + Judul Status + Nama & Email
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: avatarCircleColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.person_outline_rounded,
                  size: 26,
                  color: avatarIconColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isApproved
                          ? 'Pendaftaran Disetujui'
                          : 'Pendaftaran Ditolak',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$name  •  $email',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 9),
          const Divider(height: 1, thickness: 1, color: Color(0xFFE5E7EB)),
          const SizedBox(height: 8),

          // Baris Bawah: Ikon Jam + Tanggal & Jam + Pill Disetujui/Ditolak
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.access_time_rounded,
                    size: 15,
                    color: Color(0xFF4B5563),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    timeText,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4B5563),
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 3.5),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  isApproved ? 'Disetujui' : 'Ditolak',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}