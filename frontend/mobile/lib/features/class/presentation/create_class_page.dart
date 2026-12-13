import 'package:eduquiz/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/class_repository.dart';

class CreateClassPage extends ConsumerStatefulWidget {
  const CreateClassPage({super.key});

  @override
  ConsumerState<CreateClassPage> createState() => _CreateClassPageState();
}

class _CreateClassPageState extends ConsumerState<CreateClassPage> {
  final _nameCtrl = TextEditingController();
  final _subjectCtrl = TextEditingController();
  final _semesterCtrl = TextEditingController();

  final List<Color> _colors = const [
    Color(0xFF1E88E5), Color(0xFF00897B), Color(0xFF8E24AA),
    Color(0xFFF4511E), Color(0xFFD81B60),
  ];
  int _selectedColorIndex = 0;

  bool _isLoading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _subjectCtrl.dispose();
    _semesterCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleCreateClass() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng nhập tên lớp')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      await ref.read(classRepositoryProvider).createClass(
        name: _nameCtrl.text.trim(),
        subjectName: _subjectCtrl.text.trim(),
        semester: _semesterCtrl.text.trim(),
      );

      if (!mounted) return;
      
      // Đóng trang và gửi kết quả true về màn hình trước
      context.pop(true); 
      
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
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
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: Colors.black87),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Tạo lớp',
          style: AppTheme.heading(size: 20, fontWeight: FontWeight.w700, color: Colors.black),
        ),
        centerTitle: false,
        titleSpacing: 0,
      ),
      
      // PHẦN GIAO DIỆN FORM
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildLabel('Tên lớp'),
            _buildTextField(_nameCtrl, 'Lịch sử Đảng - Nhóm 3.1'),
            
            const SizedBox(height: 16),
            
            _buildLabel('Môn học'),
            _buildTextField(_subjectCtrl, 'Lịch sử Đảng Cộng sản Việt Nam'),
            
            const SizedBox(height: 16),
            
            _buildLabel('Học kỳ'),
            _buildTextField(_semesterCtrl, 'HK I 2026-2027'),
            
            const SizedBox(height: 20),
            
            _buildLabel('Màu lớp'),
            const SizedBox(height: 8),
            Row(
              children: [
                for (int i = 0; i < _colors.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedColorIndex = i),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: _colors[i],
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _selectedColorIndex == i ? Colors.black87 : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Container(
                            decoration: BoxDecoration(
                              color: _colors[i],
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Màu lớp để sinh viên tham gia sẽ được tạo tự động sau khi bạn bấm Tạo lớp.',
              style: AppTheme.body(size: 12, color: Colors.grey.shade500, height: 1.4),
            ),
          ],
        ),
      ),
      
      // NÚT TẠO LỚP
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: _isLoading ? null : _handleCreateClass,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF3B82F6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _isLoading 
                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : Text('Tạo lớp', style: AppTheme.heading(size: 16, color: Colors.white, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: AppTheme.heading(size: 14, color: const Color(0xFF374151), fontWeight: FontWeight.w500),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint) {
    return TextField(
      controller: controller,
      style: AppTheme.body(size: 15, color: Colors.black),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppTheme.body(size: 15, color: Colors.grey.shade400),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF3B82F6), width: 1.5),
        ),
      ),
    );
  }
}
