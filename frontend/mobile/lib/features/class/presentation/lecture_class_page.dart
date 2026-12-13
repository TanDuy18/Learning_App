import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:eduquiz/core/theme/app_theme.dart';
import 'package:eduquiz/features/home/widgets/home_theme.dart';

import '../data/class_repository.dart'; 

// 1. Model dữ liệu
class LecturerClassModel {
  final String id;
  final String title;
  final String subtitle;
  final int studentCount;
  final int openAssignments;
  final Color themeColor;

  const LecturerClassModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.studentCount,
    this.openAssignments = 0,
    required this.themeColor,
  });

  factory LecturerClassModel.fromJson(Map<String, dynamic> json) {
    final colors = [
      const Color(0xFF3B82F6),
      const Color(0xFF0F766E),
      const Color(0xFF8B5CF6),
      const Color(0xFFF59E0B),
      const Color(0xFFE11D48),
    ];
    final idStr = json['id'].toString();
    final colorIndex = idStr.hashCode % colors.length;

    return LecturerClassModel(
      id: idStr,
      title: json['name'] ?? 'Chưa có tên',
      subtitle: 'Nhóm ${json['subject'] ?? ''} · ${json['semester'] ?? ''}',
      studentCount: json['studentCount'] ?? 0,
      openAssignments: 0, 
      themeColor: colors[colorIndex],
    );
  }
}

// 2. Màn hình danh sách lớp
class LecturerClassListPage extends ConsumerWidget {
  const LecturerClassListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncClasses = ref.watch(lecturerClassesProvider);

    return Scaffold(
      backgroundColor: kPageBg,
      // NÚT TẠO LỚP
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await context.push('/classes/create');
          if (result == true && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: Colors.white),
                    SizedBox(width: 8),
                    Text('Đã tạo lớp học mới thành công!'),
                  ],
                ),
                behavior: SnackBarBehavior.floating,
                backgroundColor: Color(0xFF16A34A),
                duration: Duration(seconds: 3),
              ),
            );
            ref.invalidate(lecturerClassesProvider);
          }
        },
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        elevation: 4,
        icon: const Icon(Icons.add_rounded, size: 24),
        label: Text(
          'Tạo lớp',
          style: AppTheme.heading(size: 16, color: Colors.white, fontWeight: FontWeight.w600),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),

      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADER
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Text(
                'Lớp của tôi',
                style: AppTheme.heading2(size: 26, fontWeight: FontWeight.w800, color: const Color(0xFF111827)),
              ),
            ),

            // DANH SÁCH LỚP
            Expanded(
              child: asyncClasses.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, st) => Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Không tải được danh sách lớp', style: AppTheme.body(size: 14, color: Colors.red)),
                      TextButton(
                        onPressed: () => ref.invalidate(lecturerClassesProvider),
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                ),
                data: (classes) {
                  if (classes.isEmpty) {
                    return Center(
                      child: Text('Bạn chưa tạo lớp nào.', style: AppTheme.body(size: 15, color: Colors.grey)),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                    itemCount: classes.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      return _ClassCard(
                        data: classes[index],
                        onTap: () {
                          context.push('/classes/detail/${classes[index].id}');
                        },
                        // TRUYỀN HÀM XOÁ VÀO ĐÂY
                        onDelete: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Xoá lớp học?'),
                              content: Text('Bạn có chắc muốn xoá lớp "${classes[index].title}"? Hành động này không thể hoàn tác.'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Huỷ'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('Xoá', style: TextStyle(color: Colors.red)),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true && context.mounted) {
                            try {
                              await ref.read(classRepositoryProvider).deleteClass(classes[index].id);
                              ref.invalidate(lecturerClassesProvider);
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi xoá lớp: $e')));
                              }
                            }
                          }
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 3. Widget Thẻ hiển thị Lớp học
class _ClassCard extends StatelessWidget {
  const _ClassCard({required this.data, required this.onTap, this.onDelete});

  final LecturerClassModel data;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1F2937).withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          splashColor: data.themeColor.withOpacity(0.1),
          highlightColor: data.themeColor.withOpacity(0.05),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Dải màu
                Container(height: 6, width: double.infinity, color: data.themeColor),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // HÀNG CHỨA TÊN VÀ NÚT 3 CHẤM
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              data.title,
                              style: AppTheme.heading(
                                size: 17,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF111827),
                                height: 1.3,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          // NÚT 3 CHẤM XOÁ
                          if (onDelete != null)
                            PopupMenuButton<String>(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(), // Xoá padding mặc định
                              icon: const Icon(Icons.more_vert, color: Colors.grey),
                              onSelected: (val) {
                                if (val == 'delete') onDelete!();
                              },
                              itemBuilder: (context) => [
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Xoá lớp', style: TextStyle(color: Colors.red)),
                                ),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // Subtitle (Nhóm / HK)
                      Text(
                        data.subtitle,
                        style: AppTheme.body(
                          size: 13,
                          color: const Color(0xFF6B7280),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Các Badge
                      Row(
                        children: [
                          _buildBadge(
                            icon: Icons.people_alt_rounded,
                            text: '${data.studentCount} sinh viên',
                            bgColor: const Color(0xFFEFF6FF),
                            textColor: const Color(0xFF1D4ED8),
                          ),
                          if (data.openAssignments > 0) ...[
                            const SizedBox(width: 8),
                            _buildBadge(
                              text: '${data.openAssignments} bài đang mở',
                              bgColor: const Color(0xFFFFF7ED),
                              textColor: const Color(0xFFC2410C),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Hàm vẽ Badge
  Widget _buildBadge({
    IconData? icon,
    required String text,
    required Color bgColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: textColor.withOpacity(0.15), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: AppTheme.body(size: 12, color: textColor).copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
