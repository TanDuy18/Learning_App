import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:eduquiz/core/theme/app_theme.dart';

class SelectQuizPage extends StatefulWidget {
  final String classId;
  const SelectQuizPage({super.key, required this.classId});

  @override
  State<SelectQuizPage> createState() => _SelectQuizPageState();
}

class _SelectQuizPageState extends State<SelectQuizPage> {
  int _selectedQuizIndex = 1; // Mặc định chọn đề thứ 2 như ảnh

  // Data giả lập
  final List<Map<String, dynamic>> _quizzes = [
    {'title': 'Đề giữa kì HK I', 'questions': 40, 'time': '60 phút', 'type': 'Trắc nghiệm'},
    {'title': 'Đề cuối kì HK I', 'questions': 20, 'time': '60 phút', 'type': 'Trắc nghiệm'},
    {'title': 'Kiểm tra 15 phút chương 2', 'questions': 10, 'time': '10 phút', 'type': 'Giữa giờ'},
    {'title': 'Kiểm tra 15 phút chương 3', 'questions': 15, 'time': '10 phút', 'type': 'Giữa giờ'},
  ];

  @override
  Widget build(BuildContext context) {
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
          
          // Filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              children: [
                _buildChip('Tất cả', true),
                _buildChip('Tự luận', false),
                _buildChip('Trắc nghiệm', false),
              ],
            ),
          ),

          // Banner Import
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: InkWell(
              onTap: () async {
                // Mở màn hình Import
                final imported = await context.push('/classes/${widget.classId}/assign/import-quiz');
                if (imported != null) {
                  // Xử lý sau khi import xong
                }
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF), // Xanh nhạt
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBFDBFE), style: BorderStyle.solid),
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
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: _quizzes.length,
              itemBuilder: (context, index) {
                final q = _quizzes[index];
                final isSelected = _selectedQuizIndex == index;
                return GestureDetector(
                  onTap: () => setState(() => _selectedQuizIndex = index),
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
                              Text(q['title'], style: AppTheme.heading(size: 15, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Text('${q['questions']} câu · ${q['time']}', style: AppTheme.body(size: 12, color: Colors.grey.shade600)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(4)),
                                child: Text(q['type'], style: AppTheme.body(size: 11, color: Colors.grey.shade700)),
                              )
                            ],
                          ),
                        ),
                        Radio<int>(
                          value: index,
                          groupValue: _selectedQuizIndex,
                          activeColor: const Color(0xFF3B82F6),
                          onChanged: (val) => setState(() => _selectedQuizIndex = val!),
                        )
                      ],
                    ),
                  ),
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
              onPressed: () {
                // Trả kết quả về màn hình 1
                context.pop(_quizzes[_selectedQuizIndex]['title']);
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
