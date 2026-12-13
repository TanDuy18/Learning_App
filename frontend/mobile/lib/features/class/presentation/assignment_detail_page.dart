import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:eduquiz/core/theme/app_theme.dart';
import 'package:eduquiz/features/home/widgets/home_theme.dart';
import '../data/class_repository.dart';

class AssignmentDetailPage extends ConsumerWidget {
  final String classId;
  final String assignmentId;
  final String title;
  final String type; // "HOMEWORK" hoặc "EXAM"

  const AssignmentDetailPage({
    super.key,
    required this.classId,
    required this.assignmentId,
    required this.title,
    required this.type,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(assignmentSubmissionsProvider((classId: classId, assignmentId: assignmentId)));

    return Scaffold(
      backgroundColor: kPageBg,
      appBar: AppBar(
        backgroundColor: kPageBg,
        elevation: 0,
        title: Text(title, style: AppTheme.heading(size: 18, fontWeight: FontWeight.w700)),
      ),
      body: asyncData.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Lỗi: $e')),
        data: (submissions) {
          final submittedCount = submissions.where((s) => s.isSubmitted).length;
          final total = submissions.length;

          return Column(
            children: [
              // Thống kê tổng quan
              Container(
                margin: const EdgeInsets.all(20),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStat('Tổng số', '$total', Colors.black87),
                    _buildStat('Đã nộp', '$submittedCount', const Color(0xFF16A34A)),
                    _buildStat('Chưa nộp', '${total - submittedCount}', Colors.red),
                  ],
                ),
              ),

              // Danh sách sinh viên
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: submissions.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final s = submissions[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: s.isSubmitted ? const Color(0xFFDCFCE7) : const Color(0xFFF3F4F6),
                        child: Text(
                          s.studentName.isNotEmpty ? s.studentName[0].toUpperCase() : '?',
                          style: AppTheme.heading(size: 16, color: s.isSubmitted ? const Color(0xFF166534) : Colors.grey),
                        ),
                      ),
                      title: Text(s.studentName, style: AppTheme.heading(size: 15, fontWeight: FontWeight.w600)),
                      subtitle: Text(s.studentEmail, style: AppTheme.body(size: 13, color: Colors.grey)),
                      trailing: s.isSubmitted 
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                // Nếu là bài kiểm tra (EXAM) thì hiện điểm
                                if (type == 'EXAM' && s.score != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEFF6FF),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '${s.score!.toStringAsFixed(1)} điểm', 
                                      style: AppTheme.heading(size: 13, color: const Color(0xFF1D4ED8), fontWeight: FontWeight.w700),
                                    ),
                                  )
                                else 
                                  const Icon(Icons.check_circle, color: Color(0xFF16A34A)),
                                
                                const SizedBox(height: 4),
                                Text(s.submittedAt ?? '', style: AppTheme.body(size: 11, color: Colors.grey)),
                              ],
                            )
                          : Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEE2E2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text('Chưa nộp', style: AppTheme.heading(size: 12, color: Colors.red)),
                            ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: AppTheme.heading2(size: 24, color: color, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(label, style: AppTheme.body(size: 13, color: Colors.grey)),
      ],
    );
  }
}
