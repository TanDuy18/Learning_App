import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:eduquiz/core/theme/app_theme.dart';
import 'package:eduquiz/features/home/widgets/home_theme.dart';
import '../data/class_repository.dart'; // Import chứa Provider và Model

class ClassDetailPage extends ConsumerStatefulWidget { 
  final String classId;
  const ClassDetailPage({super.key, required this.classId});

  @override
  ConsumerState<ClassDetailPage> createState() => _ClassDetailPageState();
}

class _ClassDetailPageState extends ConsumerState<ClassDetailPage> {
  int _activeTab = 0; // 0: Bài giao, 1: Sinh viên

  @override
  Widget build(BuildContext context) {
    // Lắng nghe data bài tập từ API
    final asyncAssignments = ref.watch(classAssignmentsProvider(widget.classId));
    final assignmentCount = asyncAssignments.value?.length ?? 0;

    return Scaffold(
      backgroundColor: kPageBg,
      appBar: AppBar(
        backgroundColor: kPageBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: Colors.black87),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Lịch sử Đảng - Nhóm 3.1', // Tên lớp (Có thể truyền qua param nếu cần)
          style: AppTheme.heading(size: 18, fontWeight: FontWeight.w700, color: Colors.black),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert_rounded, color: Colors.black87),
            onPressed: () {},
          ),
        ],
      ),
      
      body: Column(
        children: [
          const SizedBox(height: 10),
          // THANH TAB
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  _buildTabBtn(0, 'Bài giao $assignmentCount'),
                  _buildTabBtn(1, 'Sinh viên'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // NỘI DUNG TAB
          Expanded(
            child: _activeTab == 0
                ? _buildAssignmentTab(asyncAssignments)
                : _buildStudentTab(),
          ),
        ],
      ),

      // NÚT GIAO BÀI DƯỚI CÙNG
      bottomNavigationBar: _activeTab == 0 ? SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: SizedBox(
            height: 50,
            child: FilledButton.icon(
              onPressed: () async {
                final result = await context.push('/classes/${widget.classId}/assign');
                
                if (result == true && context.mounted) {
                  ref.invalidate(classAssignmentsProvider(widget.classId));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Đã giao bài thành công!'), backgroundColor: Colors.green),
                  );
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF3B82F6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: Text('Giao bài', style: AppTheme.heading(size: 16, color: Colors.white, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
      ) : null,
    );
  }

  // ==========================================
  // TAB 1: BÀI TẬP
  // ==========================================
  Widget _buildAssignmentTab(AsyncValue<List<ClassAssignmentModel>> asyncAssignments) {
    return asyncAssignments.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Lỗi tải danh sách: $e', style: AppTheme.body(size: 14, color: Colors.red)),
            TextButton(
              onPressed: () => ref.invalidate(classAssignmentsProvider(widget.classId)),
              child: const Text('Thử lại'),
            )
          ],
        ),
      ),
      data: (assignments) {
        if (assignments.isEmpty) {
          return Center(
            child: Text('Chưa có bài tập nào được giao.', style: AppTheme.body(size: 15, color: Colors.grey)),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          itemCount: assignments.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            return _AssignmentCard(data: assignments[index]);
          },
        );
      },
    );
  }

  // ==========================================
  // TAB 2: SINH VIÊN
  // ==========================================
  Widget _buildStudentTab() {
    final asyncStudents = ref.watch(classStudentsProvider(widget.classId));

    return asyncStudents.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('Lỗi tải danh sách: $e')),
      data: (students) {
        final pendingCount = students.where((s) => s.isPending).length;
        final joinedCount = students.length - pendingCount;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text('$joinedCount sinh viên · $pendingCount chờ tham gia', style: AppTheme.body(size: 13, color: const Color(0xFF6B7280))),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => _showAddStudentSheet(context),
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                    label: Text('Thêm sinh viên', style: AppTheme.heading(size: 13, fontWeight: FontWeight.w600)),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF3B82F6),
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            
            Expanded(
              child: students.isEmpty 
                ? Center(child: Text('Chưa có sinh viên nào', style: AppTheme.body(size: 14, color: Colors.grey)))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: students.length,
                    itemBuilder: (context, index) => _buildStudentTile(students[index]),
                  ),
            ),
          ],
        );
      }
    );
  }

  Widget _buildStudentTile(StudentModel student) {
    final initials = student.name.split(' ').map((e) => e.isNotEmpty ? e[0] : '').takeLast(2).join().toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: student.isPending ? const Color(0xFFF3F4F6) : const Color(0xFFEFF6FF),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: AppTheme.heading(
                size: 14, 
                color: student.isPending ? const Color(0xFF9CA3AF) : const Color(0xFF1D4ED8),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student.name, 
                  style: AppTheme.heading(
                    size: 15, 
                    fontWeight: FontWeight.w600,
                    color: student.isPending ? const Color(0xFF9CA3AF) : Colors.black87,
                  )
                ),
                const SizedBox(height: 2),
                Text(
                  student.email, 
                  style: AppTheme.body(
                    size: 13, 
                    color: student.isPending ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
                  )
                ),
              ],
            ),
          ),
          if (student.isPending)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text('Chờ tham gia', style: AppTheme.body(size: 11, color: const Color(0xFFC2410C), weight: FontWeight.w600)),
            ),
          IconButton(
            icon: const Icon(Icons.more_vert_rounded, color: Color(0xFF9CA3AF), size: 20),
            onPressed: () => _showStudentOptionsSheet(context, student),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // CÁC BOTTOM SHEET & DIALOG
  // ==========================================
  void _showAddStudentSheet(BuildContext context) {
    final emailCtrl = TextEditingController();
    List<String> addedEmails = [];
    bool isLoading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder( 
          builder: (context, setStateSheet) {
            
            void addEmail() {
              final text = emailCtrl.text.trim();
              if (text.isEmpty) return;
              
              final emails = text.split(RegExp(r'[,\s]+'));
              setStateSheet(() {
                for (var e in emails) {
                  if (e.isNotEmpty && !addedEmails.contains(e)) {
                    addedEmails.add(e);
                  }
                }
                emailCtrl.clear();
              });
            }

            Future<void> submitStudents() async {
              if (addedEmails.isEmpty) return;
              setStateSheet(() => isLoading = true);
              
              try {
                await ref.read(classRepositoryProvider).addStudents(
                  classId: widget.classId,
                  emails: addedEmails,
                );

                if (!context.mounted) return;
                Navigator.pop(ctx);
                
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Đã thêm ${addedEmails.length} sinh viên vào lớp!'),
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: const Color(0xFF16A34A),
                  ),
                );

                ref.invalidate(classStudentsProvider(widget.classId));

              } catch (e) {
                if (!context.mounted) return;
                setStateSheet(() => isLoading = false);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
              }
            }

            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Thêm sinh viên', style: AppTheme.heading(size: 18, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text(
                        'Nhập email của sinh viên. Có thể thêm nhiều email cùng lúc, cách nhau bằng dấu phẩy hoặc dấu cách.',
                        style: AppTheme.body(size: 13, color: const Color(0xFF6B7280), height: 1.4),
                      ),
                      const SizedBox(height: 16),
                      
                      TextField(
                        controller: emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        onSubmitted: (_) => addEmail(),
                        decoration: InputDecoration(
                          hintText: 'sinhvien@gmail.com',
                          hintStyle: AppTheme.body(size: 14, color: Colors.grey.shade400),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.add_circle_outline_rounded, color: Color(0xFF3B82F6)),
                            onPressed: addEmail,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFF3B82F6), width: 1.5),
                          ),
                        ),
                      ),
                      
                      if (addedEmails.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: addedEmails.map((email) => Chip(
                            label: Text(email, style: AppTheme.body(size: 12)),
                            deleteIcon: const Icon(Icons.close_rounded, size: 16),
                            onDeleted: isLoading ? null : () {
                              setStateSheet(() => addedEmails.remove(email));
                            },
                            backgroundColor: const Color(0xFFF3F4F6),
                            side: BorderSide.none,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          )).toList(),
                        ),
                      ],

                      const SizedBox(height: 24),
                      
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          onPressed: (addedEmails.isEmpty || isLoading) ? null : submitStudents,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF3B82F6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: isLoading
                            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : Text(
                                'Thêm ${addedEmails.isNotEmpty ? "${addedEmails.length} " : ""}sinh viên', 
                                style: AppTheme.heading(size: 15, color: Colors.white, fontWeight: FontWeight.w600)
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
        );
      }
    );
  }

  void _showStudentOptionsSheet(BuildContext context, StudentModel student) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: const Color(0xFFF3F4F6),
                        child: const Icon(Icons.person, color: Colors.grey),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              student.email, 
                              style: AppTheme.heading(size: 16, fontWeight: FontWeight.w600),
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (student.isPending)
                              Text('Chưa tham gia lớp', style: AppTheme.body(size: 12, color: const Color(0xFFC2410C))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.mail_outline_rounded, color: Colors.black87),
                  title: Text('Gửi lại lời mời', style: AppTheme.body(size: 15)),
                  onTap: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã gửi lại lời mời (Demo)')));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.copy_rounded, color: Colors.black87),
                  title: Text('Sao chép email', style: AppTheme.body(size: 15)),
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: student.email));
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã sao chép email')));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.person_remove_outlined, color: Colors.red),
                  title: Text('Xóa khỏi lớp', style: AppTheme.body(size: 15, color: Colors.red)),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final confirm = await _showDeleteConfirmDialog(context, student.email);
                    if (confirm == true && context.mounted) {
                      _handleDeleteStudent(context, student);
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<bool?> _showDeleteConfirmDialog(BuildContext context, String email) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Xoá sinh viên?', style: AppTheme.heading(size: 18, fontWeight: FontWeight.w700)),
        content: Text(
          'Bạn có chắc chắn muốn xoá sinh viên $email ra khỏi lớp học này không? Hành động này không thể hoàn tác.',
          style: AppTheme.body(size: 14, color: const Color(0xFF4B5563), height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Hủy', style: AppTheme.heading(size: 14, color: Colors.grey)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade600),
            child: Text('Xoá', style: AppTheme.heading(size: 14, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _handleDeleteStudent(BuildContext context, StudentModel student) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đang xoá sinh viên...'), duration: Duration(seconds: 1)),
    );

    try {
      await ref.read(classRepositoryProvider).removeStudent(
        classId: widget.classId,
        studentId: student.id,
      );

      if (!context.mounted) return;
      
      ref.invalidate(classStudentsProvider(widget.classId));

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã xoá sinh viên khỏi lớp!'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFF16A34A),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
      );
    }
  }

  // Hàm phụ trợ vẽ nút Tab
  Widget _buildTabBtn(int index, String text) {
    final isActive = _activeTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _activeTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isActive ? [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))] : [],
          ),
          alignment: Alignment.center,
          child: Text(
            text,
            style: AppTheme.heading(
              size: 14,
              color: isActive ? const Color(0xFF1D4ED8) : const Color(0xFF6B7280),
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

// --- WIDGET THẺ BÀI TẬP ---
class _AssignmentCard extends StatelessWidget {
  const _AssignmentCard({required this.data});
  final ClassAssignmentModel data;

  @override
  Widget build(BuildContext context) {
    final statusColor = data.isActive ? const Color(0xFFD97706) : const Color(0xFF6B7280);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF3F4F6), width: 1.5),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(data.title, style: AppTheme.heading(size: 15, fontWeight: FontWeight.w700, color: const Color(0xFF111827))),
          const SizedBox(height: 6),
          Text(data.statusText, style: AppTheme.body(size: 13, color: statusColor).copyWith(fontWeight: FontWeight.w500)),
          if (data.total > 0) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: data.submitted / data.total,
                minHeight: 6,
                backgroundColor: const Color(0xFFE5E7EB),
                color: const Color(0xFF3B82F6),
              ),
            ),
            const SizedBox(height: 6),
            Text('${data.submitted}/${data.total} đã nộp', style: AppTheme.body(size: 12, color: const Color(0xFF6B7280))),
          ]
        ],
      ),
    );
  }
}

// Extension phụ trợ lấy 2 chữ cái đầu của tên
extension StringExtension on Iterable<String> {
  Iterable<String> takeLast(int n) {
    if (length <= n) return this;
    return skip(length - n);
  }
}
