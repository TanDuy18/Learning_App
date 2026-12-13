import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:eduquiz/core/theme/app_theme.dart';

class ImportQuizPage extends StatefulWidget {
  final String classId;
  const ImportQuizPage({super.key, required this.classId});

  @override
  State<ImportQuizPage> createState() => _ImportQuizPageState();
}

class _ImportQuizPageState extends State<ImportQuizPage> {
  int _fileTypeTab = 0; // 0: Word, 1: Excel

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
        title: Text('Nhập đề từ file', style: AppTheme.heading(size: 18, fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          // Tab chọn Word / Excel
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              children: [
                Expanded(child: _buildFileTypeTab(0, Icons.description, 'Word File', Colors.blue)),
                const SizedBox(width: 12),
                Expanded(child: _buildFileTypeTab(1, Icons.table_chart, 'Excel File', Colors.green)),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Vùng Dropzone (Kéo thả)
                Container(
                  height: 120,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFCBD5E1), style: BorderStyle.solid), // Thực tế nên dùng thư viện dashed_border
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.cloud_upload_outlined, size: 32, color: Colors.blue.shade400),
                      const SizedBox(height: 8),
                      Text('Tải file mẫu để xem đúng định dạng', style: AppTheme.body(size: 14, color: Colors.blue.shade600)),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Kết quả
                Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.green, size: 20),
                    const SizedBox(width: 8),
                    Text('de-giua-ki.docx', style: AppTheme.heading(size: 15, fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 12),
                
                // Cảnh báo
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '2 câu chưa có đáp án đúng. Bạn có thể sửa file rồi tải lên, hoặc bỏ qua 2 câu này.',
                          style: AppTheme.body(size: 13, color: const Color(0xFF9A3412), height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Danh sách câu hỏi preview
                _buildPreviewQuestion('Câu 1', 'Cho hàm số y = 3x³ - 2x + 1. Giao điểm...', 'Đáp án: A'),
                _buildPreviewQuestion('Câu 2', 'Trong không gian với hệ tọa độ Oxyz, đường thẳng...', 'Đáp án: A'),
                _buildPreviewQuestion('Câu 7', 'Hệ số góc của boa Cung trong...', 'Thiếu đáp án', isError: true),
              ],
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
                // TODO: Gọi API import
                context.pop('Imported');
              },
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF3B82F6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text('Dùng đề này (38 câu)', style: AppTheme.heading(size: 15, color: Colors.white)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFileTypeTab(int index, IconData icon, String text, Color color) {
    final active = _fileTypeTab == index;
    return GestureDetector(
      onTap: () => setState(() => _fileTypeTab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: active ? color.withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? color : const Color(0xFFE5E7EB)),
        ),
        child: Column(
          children: [
            Icon(icon, color: active ? color : Colors.grey, size: 24),
            const SizedBox(height: 4),
            Text(text, style: AppTheme.heading(size: 13, color: active ? color : Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewQuestion(String qNum, String content, String answer, {bool isError = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE5E7EB)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(qNum, style: AppTheme.heading(size: 14, fontWeight: FontWeight.w700)),
              const Spacer(),
              Text(answer, style: AppTheme.body(size: 12, color: isError ? Colors.orange : Colors.blue).copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 8),
          Text(content, style: AppTheme.body(size: 13, color: Colors.grey.shade800), maxLines: 2, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}
