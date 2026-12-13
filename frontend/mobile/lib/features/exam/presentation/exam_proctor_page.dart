import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:eduquiz/core/theme/app_theme.dart';
import 'package:eduquiz/features/class/data/assigned_repository.dart';
import 'package:eduquiz/features/exam/data/quiz_play_repository.dart';

class ExamProctorPage extends ConsumerStatefulWidget {
  final AssignedItem item; 
  const ExamProctorPage({super.key, required this.item});

  @override
  ConsumerState<ExamProctorPage> createState() => _ExamProctorPageState();
}

class _ExamProctorPageState extends ConsumerState<ExamProctorPage> {
  bool _agreeTerms = false;
  bool _isLoading = false;

  Future<void> _startExam() async {
    setState(() => _isLoading = true);
    try {
      final attempt = await ref.read(quizPlayRepositoryProvider).start(
        widget.item.quizId,
        mode: QuizModeApi.assigned, 
        minutes: widget.item.durationMinutes, 
      );

      if (!mounted) return;
      context.pushReplacement('/exams/${widget.item.quizId}/play', extra: attempt);
      
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi bắt đầu thi: $e'), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E2C), 
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Thi trung thực nhé', style: AppTheme.heading(size: 24, fontWeight: FontWeight.w700, color: Colors.white)),
              const SizedBox(height: 8),
              Text('Bài thi này được AI giám sát trong lúc bạn làm.', style: AppTheme.body(size: 14, color: Colors.white70)),
              const SizedBox(height: 24),

              Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF2A2A3A),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF4A4A6A)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.camera_alt_outlined, size: 48, color: Colors.white54),
                    const SizedBox(height: 12),
                    Text('Ghi hình mở trong góc màn hình', style: AppTheme.body(size: 13, color: Colors.white54)),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              Text('Hệ thống sẽ quan sát bạn trong ${widget.item.durationMinutes ?? 45} phút làm bài.', style: AppTheme.heading(size: 16, color: Colors.white)),
              const SizedBox(height: 16),
              
              _buildBulletPoint('Ngồi đối diện camera'),
              _buildBulletPoint('Không rời màn hình'),
              _buildBulletPoint('Tìm kiếm tài liệu bị khóa'),
              
              const Spacer(),

              Row(
                children: [
                  Checkbox(
                    value: _agreeTerms,
                    activeColor: const Color(0xFF3B82F6),
                    checkColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                    onChanged: (val) => setState(() => _agreeTerms = val!),
                  ),
                  Expanded(
                    child: Text('Tôi đồng ý được giám sát và cam kết làm bài trung thực.', style: AppTheme.body(size: 14, color: Colors.white)),
                  ),
                ],
              ),
              
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: (_agreeTerms && !_isLoading) ? _startExam : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF3B82F6),
                    disabledBackgroundColor: const Color(0xFF2A2A3A),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading 
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text('Bắt đầu làm bài', style: AppTheme.heading(size: 16, color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBulletPoint(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const Icon(Icons.check, size: 16, color: Color(0xFF3B82F6)),
          const SizedBox(width: 8),
          Text(text, style: AppTheme.body(size: 14, color: Colors.white70)),
        ],
      ),
    );
  }
}
