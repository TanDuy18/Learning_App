import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:eduquiz/core/theme/app_theme.dart';
import 'package:eduquiz/features/class/data/class_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CreateAssignmentPage extends ConsumerStatefulWidget {
  final String classId;
  const CreateAssignmentPage({super.key, required this.classId});

  @override
  ConsumerState<CreateAssignmentPage> createState() =>
      _CreateAssignmentPageState();
}

class _CreateAssignmentPageState extends ConsumerState<CreateAssignmentPage> {
  int _tabIndex = 0;

  final _assignTitleCtrl = TextEditingController(text: 'Bài tập tuần 6');
  final _assignDescCtrl = TextEditingController(
    text: 'Làm các câu 1 đến 20, nộp trước hạn.',
  );

  final _examTitleCtrl = TextEditingController(text: 'Kiểm tra giữa kì I');
  final _examDescCtrl = TextEditingController(
    text: 'Thời gian làm bài 45 phút.',
  );
  final _examDurationCtrl = TextEditingController(text: '45');

  String _selectedQuizTitle = 'Chưa chọn đề thi';
  String _selectedQuizId = '';
  bool _isLoading = false;

  // 1. THÊM 2 BIẾN LƯU THỜI GIAN
  DateTime _startTime = DateTime.now();
  DateTime _endTime = DateTime.now().add(const Duration(days: 7));

  @override
  void dispose() {
    _assignTitleCtrl.dispose();
    _assignDescCtrl.dispose();
    _examTitleCtrl.dispose();
    _examDescCtrl.dispose();
    _examDurationCtrl.dispose();
    super.dispose();
  }

  // 2. HÀM CHỌN NGÀY GIỜ
  Future<void> _pickDateTime({required bool isStart}) async {
    final initialDate = isStart ? _startTime : _endTime;

    // Chọn ngày
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: Color(0xFF3B82F6)),
          ),
          child: child!,
        );
      },
    );
    if (pickedDate == null || !mounted) return;

    // Chọn giờ
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialDate),
    );
    if (pickedTime == null || !mounted) return;

    // Gộp ngày và giờ
    final finalDateTime = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    setState(() {
      if (isStart) {
        _startTime = finalDateTime;
      } else {
        _endTime = finalDateTime;
      }
    });
  }

  // 3. HÀM FORMAT NGÀY GIỜ ĐỂ HIỂN THỊ
  String _formatDateTime(DateTime dt) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return '${twoDigits(dt.hour)}:${twoDigits(dt.minute)}, ${twoDigits(dt.day)}/${twoDigits(dt.month)}/${dt.year}';
  }

  Future<void> _handleSubmit() async {
    if (_tabIndex == 0 && _assignTitleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập tiêu đề bài tập')),
      );
      return;
    }
    if (_tabIndex == 1 && _selectedQuizId.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Vui lòng chọn đề thi')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      await ref
          .read(classRepositoryProvider)
          .createAssignment(
            classId: widget.classId,
            quizId: _tabIndex == 0 ? null : _selectedQuizId,
            title: _tabIndex == 0 ? _assignTitleCtrl.text : _examTitleCtrl.text,
            type: _tabIndex == 0 ? "HOMEWORK" : "EXAM",
            startTime: _startTime, // Gửi thời gian thực tế đã chọn
            endTime: _endTime, // Gửi thời gian thực tế đã chọn
          );

      if (!mounted) return;
      context.pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Lỗi: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: Colors.black87,
          ),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Giao bài',
          style: AppTheme.heading(size: 20, fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  _buildTabBtn(0, 'Bài tập'),
                  _buildTabBtn(1, 'Kiểm tra'),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF3F4F6)),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _tabIndex == 0 ? _buildAssignmentForm() : _buildExamForm(),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFF3F4F6))),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 1,
                child: OutlinedButton(
                  onPressed: () {},
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: Color(0xFFE5E7EB)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'Lưu nháp',
                    style: AppTheme.heading(
                      size: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: _isLoading ? null : _handleSubmit,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF3B82F6),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          _tabIndex == 0 ? 'Giao bài' : 'Giao đề',
                          style: AppTheme.heading(
                            size: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAssignmentForm() {
    return ListView(
      key: const ValueKey('assignment_form'),
      padding: const EdgeInsets.all(20),
      children: [
        _buildLabel('Tiêu đề'),
        _buildTextField(_assignTitleCtrl, 'Nhập tiêu đề bài tập'),
        const SizedBox(height: 16),
        _buildLabel('Hướng dẫn (không bắt buộc)'),
        _buildTextField(_assignDescCtrl, 'Nhập hướng dẫn...', maxLines: 3),
        const SizedBox(height: 20),
        _buildSelectBox(
          label: 'Giao cho',
          value: 'Cả lớp · 38 sinh viên',
          onTap: () {},
        ),
        const SizedBox(height: 16),

        // 4. GẮN HÀM CHỌN NGÀY GIỜ VÀO 2 Ô NÀY
        _buildSelectBox(
          label: 'Mở lúc',
          value: _formatDateTime(_startTime),
          onTap: () => _pickDateTime(isStart: true),
        ),
        const SizedBox(height: 16),
        _buildSelectBox(
          label: 'Hạn nộp',
          value: _formatDateTime(_endTime),
          isFocused: true,
          onTap: () => _pickDateTime(isStart: false),
        ),
        const SizedBox(height: 12),
        Text(
          'Sau hạn nộp, bài chuyển sang mục Quá hạn của sinh viên.',
          style: AppTheme.body(
            size: 13,
            color: const Color(0xFF6B7280),
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildExamForm() {
    return ListView(
      key: const ValueKey('exam_form'),
      padding: const EdgeInsets.all(20),
      children: [
        _buildLabel('Tiêu đề'),
        _buildTextField(_examTitleCtrl, 'Nhập tiêu đề bài kiểm tra'),
        const SizedBox(height: 16),
        _buildLabel('Hướng dẫn (không bắt buộc)'),
        _buildTextField(_examDescCtrl, 'Nhập hướng dẫn...', maxLines: 2),
        const SizedBox(height: 20),
        _buildSelectBox(
          label: 'Đề thi',
          value: _selectedQuizTitle,
          isFocused: _selectedQuizTitle == 'Chưa chọn đề thi',
          textColor: _selectedQuizTitle == 'Chưa chọn đề thi'
              ? Colors.red
              : Colors.black87,
          onTap: () async {
            final result = await context.push(
              '/classes/${widget.classId}/assign/select-quiz',
            );

            if (result != null && result is Map) {
              setState(() {
                _selectedQuizId = result['id'].toString();
                _selectedQuizTitle = result['title'].toString();
              });
            }
          },
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel('Thời gian (phút)'),
                  _buildTextField(
                    _examDurationCtrl,
                    'VD: 45',
                    keyboardType: TextInputType.number,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _buildSelectBox(
          label: 'Giao cho',
          value: 'Cả lớp · 38 sinh viên',
          onTap: () {},
        ),
        const SizedBox(height: 16),

        // Áp dụng luôn cho tab kiểm tra
        _buildSelectBox(
          label: 'Mở lúc',
          value: _formatDateTime(_startTime),
          onTap: () => _pickDateTime(isStart: true),
        ),
        const SizedBox(height: 16),
        _buildSelectBox(
          label: 'Đóng lúc',
          value: _formatDateTime(_endTime),
          onTap: () => _pickDateTime(isStart: false),
        ),
        const SizedBox(height: 12),
        Text(
          'Sinh viên không thể vào làm bài sau thời gian đóng.',
          style: AppTheme.body(
            size: 13,
            color: const Color(0xFF6B7280),
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildTabBtn(int index, String text) {
    final isActive = _tabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          FocusScope.of(context).unfocus();
          setState(() => _tabIndex = index);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [],
          ),
          alignment: Alignment.center,
          child: Text(
            text,
            style: AppTheme.heading(
              size: 14,
              color: isActive
                  ? const Color(0xFF3B82F6)
                  : const Color(0xFF6B7280),
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: AppTheme.heading(size: 14, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String hint, {
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      style: AppTheme.body(size: 15, color: Colors.black87),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppTheme.body(size: 15, color: Colors.grey.shade400),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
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
    );
  }

  Widget _buildSelectBox({
    required String label,
    required String value,
    required VoidCallback onTap,
    bool isFocused = false,
    Color textColor = Colors.black87,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isFocused
                ? const Color(0xFF3B82F6)
                : const Color(0xFFE5E7EB),
            width: isFocused ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTheme.body(
                      size: 12,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: AppTheme.heading(
                      size: 15,
                      fontWeight: FontWeight.w500,
                      color: textColor,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF9CA3AF)),
          ],
        ),
      ),
    );
  }
}
