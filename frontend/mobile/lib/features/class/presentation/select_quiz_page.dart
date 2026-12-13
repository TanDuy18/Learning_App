import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:eduquiz/core/theme/app_theme.dart';
import 'package:eduquiz/features/exam/data/exams_repository.dart';
import 'package:eduquiz/features/exam/widgets/exam_card.dart'; // Chứa ExamItem

class SelectQuizPage extends ConsumerStatefulWidget {
  final String classId;
  const SelectQuizPage({super.key, required this.classId});

  @override
  ConsumerState<SelectQuizPage> createState() => _SelectQuizPageState();
}

class _SelectQuizPageState extends ConsumerState<SelectQuizPage> {
  String _searchKeyword = '';
  ExamItem? _selectedQuiz;

  @override
  Widget build(BuildContext context) {
    // Lấy danh sách đề thi của giảng viên hiện tại
    final asyncExams = ref.watch(myExamsProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: Colors.black87),
          onPressed: () => context.pop(),
        ),
        title: Text('Chọn đề thi', style: AppTheme.heading(size: 18, fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          // Thanh tìm kiếm
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: TextField(
              onChanged: (value) => setState(() => _searchKeyword = value.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Tìm đề theo tên',
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: const Color(0xFFF3F4F6),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),
          
          // Filter chips (Tạm thời chỉ có trắc nghiệm vì chưa làm tự luận)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              children: [
                _buildChip('Tất cả', true),
                _buildChip('Trắc nghiệm', false),
              ],
            ),
          ),

          // Banner Import (Nếu cần giữ)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: InkWell(
              onTap: () => context.push('/classes/${widget.classId}/assign/import-quiz'),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.auto_awesome, color: Color(0xFF2563EB)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Nhập đề từ Word hoặc Excel\nTự động tách câu hỏi, tạo đề chỉ trong vài giây',
                        style: AppTheme.body(size: 13, color: const Color(0xFF1E3A8A), height: 1.4),
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: Color(0xFF2563EB)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Danh sách đề
          Expanded(
            child: asyncExams.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Lỗi tải danh sách đề: $e', style: AppTheme.body(size: 14, color: Colors.red)),
                    TextButton(
                      onPressed: () => ref.invalidate(myExamsProvider),
                      child: const Text('Thử lại'),
                    )
                  ],
                ),
              ),
              data: (quizzes) {
                // Lọc theo từ khóa tìm kiếm
                final filtered = quizzes.where((q) => q.title.toLowerCase().contains(_searchKeyword)).toList();

                if (filtered.isEmpty) {
                  return Center(child: Text('Không tìm thấy đề nào.', style: AppTheme.body(size: 14, color: Colors.grey)));
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final q = filtered[index];
                    final isSelected = _selectedQuiz?.id == q.id;
                    
                    return GestureDetector(
                      onTap: () => setState(() => _selectedQuiz = q),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFFEFF6FF) : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isSelected ? const Color(0xFF3B82F6) : const Color(0xFFE5E7EB)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(q.title, style: AppTheme.heading(size: 15, fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 6),
                                  Text('${q.questions} câu · ${q.minutes} phút', style: AppTheme.body(size: 12, color: Colors.grey.shade600)),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(4)),
                                    child: Text('Trắc nghiệm', style: AppTheme.body(size: 11, color: Colors.grey.shade700)),
                                  )
                                ],
                              ),
                            ),
                            Radio<int>(
                              value: q.id,
                              groupValue: _selectedQuiz?.id,
                              activeColor: const Color(0xFF3B82F6),
                              onChanged: (val) => setState(() => _selectedQuiz = q),
                            )
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: _selectedQuiz == null ? null : () {
                // TRẢ VỀ CẢ ID VÀ TITLE CHO MÀN HÌNH TRƯỚC
                context.pop({
                  'id': _selectedQuiz!.id.toString(),
                  'title': _selectedQuiz!.title,
                });
              },
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF3B82F6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text('Dùng đề này', style: AppTheme.heading(size: 15, color: Colors.white)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChip(String text, bool active) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: active ? const Color(0xFF3B82F6) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: active ? const Color(0xFF3B82F6) : const Color(0xFFE5E7EB)),
      ),
      child: Text(text, style: AppTheme.body(size: 13, color: active ? Colors.white : Colors.grey.shade700)),
    );
  }
}
