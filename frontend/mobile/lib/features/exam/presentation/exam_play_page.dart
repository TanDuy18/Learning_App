import 'dart:async';

import 'package:eduquiz/core/theme/app_theme.dart';
import 'package:eduquiz/features/home/widgets/home_theme.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/quiz_play_repository.dart';
import 'quiz_result_page.dart';

import 'package:eduquiz/features/exam/widgets/proctor_camera_widget.dart';
import 'package:eduquiz/features/auth/providers/auth_controller.dart';
import 'package:eduquiz/features/history/data/history_repository.dart';

const _accent = Color(0xFF0B6FA4);
const _grey = Color(0xFF676767);
const _line = Color(0xFFEAEAEA);
const _amber = Color(0xFFF59E0B);

class ExamPlayPage extends ConsumerStatefulWidget {
  const ExamPlayPage({
    super.key,
    required this.attempt,
    this.quizId,
    this.quizTitle,
    this.subject,
  });

  final PlayAttempt attempt;
  final int? quizId;
  final String? quizTitle;
  final String? subject;

  @override
  ConsumerState<ExamPlayPage> createState() => _PlayViewState();
}

class _PlayViewState extends ConsumerState<ExamPlayPage>
    with WidgetsBindingObserver {
  late final Map<int, Set<int>> _answers;
  final Set<int> _confirmed = {};
  final Set<int> _flags = {};
  final Set<int> _reported = {};
  int _cur = 0;

  bool _submitting = false;
  Timer? _timer;
  Timer? _saveDebounce;
  int _secondsLeft = 0;

  // BIẾN CHỐNG GIAN LẬN
  bool _allowExit = false;
  int _appLeaveCount = 0; // Đếm số lần thu nhỏ app
  int _cameraViolationCount = 0; // Đếm số lần vi phạm camera

  PlayAttempt get _attempt => widget.attempt;
  List<PlayQuestion> get _qs => _attempt.questions;
  bool get _practice => _attempt.mode == 'PRACTICE';
  bool get _timed => _attempt.expiresAt != null;
  int get _total => _qs.length;
  int get _unanswered => _total - _answers.length;

  // ✅ CHỈ BẬT GIÁM SÁT KHI MODE LÀ EXAM (Thi thật)
  // (Nếu sau này ASSIGNED cũng cần giám sát, bạn thêm: || _attempt.mode == 'ASSIGNED')
  bool get _showAiCamera => _attempt.mode == 'EXAM';

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _answers = {};
    for (var i = 0; i < _qs.length; i++) {
      final selectedIds = _qs[i].selectedOptionIds;
      if (selectedIds.isEmpty) continue;
      final indices = <int>{};
      for (final optId in selectedIds) {
        final idx = _qs[i].options.indexWhere((o) => o.id == optId);
        if (idx != -1) indices.add(idx);
      }
      if (indices.isNotEmpty) _answers[i] = indices;
    }

    if (_practice) _confirmed.addAll(_answers.keys);

    if (_attempt.expiresAt != null) {
      _tick();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    // ✅ NẾU KHÔNG PHẢI EXAM THÌ KHÔNG ĐẾM VI PHẠM
    if (!_showAiCamera) return;

    if (state == AppLifecycleState.paused && !_allowExit) {
      _appLeaveCount++;
    } else if (state == AppLifecycleState.resumed &&
        !_allowExit &&
        _appLeaveCount > 0) {
      _showViolationWarning();
    }
  }

  void _showViolationWarning() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Cảnh báo vi phạm!',
          style: TextStyle(color: Colors.red),
        ),
        content: Text(
          'Hệ thống ghi nhận bạn đã rời khỏi màn hình thi $_appLeaveCount lần.\nHành vi này đã được báo cáo cho giảng viên.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tôi đã hiểu'),
          ),
        ],
      ),
    );
  }

  void _handleCameraViolation(int seconds) {
    // ✅ CHẶN VI PHẠM CAMERA NẾU KHÔNG PHẢI EXAM
    if (!_showAiCamera) return;

    setState(() => _cameraViolationCount++);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'CẢNH BÁO: Không thấy khuôn mặt quá 5 giây! (Vi phạm: $_cameraViolationCount/3)',
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );

    if (_cameraViolationCount >= 3) {
      _snack('Vi phạm quá 3 lần. Bài thi tự động nộp!');
      _submit(force: true);
    }
  }

  void _tick() {
    final exp = _attempt.expiresAt;
    if (exp == null) return;
    final remain = exp.difference(DateTime.now()).inSeconds;
    if (remain <= 0) {
      _timer?.cancel();
      if (mounted) setState(() => _secondsLeft = 0);
      _snack('Hết giờ, bài được nộp tự động');

      setState(() => _allowExit = true);
      _submit(force: true);
    } else {
      if (mounted) setState(() => _secondsLeft = remain);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _saveDebounce?.cancel();
    super.dispose();
  }

  bool _locked(int i) => _practice && _confirmed.contains(i);
  bool get _pendingConfirm =>
      _practice && _answers.containsKey(_cur) && !_confirmed.contains(_cur);

  void _selectOption(int optionIdx) {
    if (_locked(_cur)) return;
    setState(() {
      if (_qs[_cur].multiple) {
        final set = _answers.putIfAbsent(_cur, () => <int>{});
        if (!set.remove(optionIdx)) set.add(optionIdx);
        if (set.isEmpty) _answers.remove(_cur);
      } else {
        _answers[_cur] = {optionIdx};
      }
    });
    _scheduleSave();
  }

  void _confirmCurrent() {
    setState(() => _confirmed.add(_cur));
  }

  List<AnswerItem> _toAnswerItems() {
    final items = <AnswerItem>[];
    for (final entry in _answers.entries) {
      final q = _qs[entry.key];
      final ids = entry.value.map((i) => q.options[i].id).toList();
      items.add(AnswerItem(questionId: q.id, optionIds: ids));
    }
    return items;
  }

  void _scheduleSave() {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 500), () => _saveNow());
  }

  Future<void> _saveNow() async {
    try {
      await ref
          .read(quizPlayRepositoryProvider)
          .saveAnswers(_attempt.attemptId, _toAnswerItems());
    } catch (e) {
      debugPrint('[Play] auto-save failed: $e');
    }
  }

  Future<void> _submit({bool force = false}) async {
    if (_submitting) return;

    if (!force && _unanswered > 0) {
      final choice = await _dialogMissingAnswers();
      if (choice == null) return;
      if (choice == -1) {
        // user vẫn nộp
      } else {
        setState(() => _cur = choice);
        return;
      }
    }

    setState(() => _submitting = true);
    _timer?.cancel();
    _saveDebounce?.cancel();

    try {
      final result = await ref
          .read(quizPlayRepositoryProvider)
          .submit(_attempt.attemptId, _toAnswerItems());
      if (!mounted) return;

      final user = ref.read(authControllerProvider).value;
      if (user != null) {
        ref.read(historyRepositoryProvider).recordSubmitted(
          userId: user.id,
          entry: AttemptHistoryEntry(
            attemptId: _attempt.attemptId,
            quizId: widget.quizId ?? 0,
            title: widget.quizTitle ?? 'Bài thi',
            subject: widget.subject,
            status: 'SUBMITTED',
            totalCount: result.totalCount,
            answeredCount: result.totalCount,
            correctCount: result.correctCount,
            score10: result.score10,
            submittedAt: DateTime.now(),
          ),
        );
      }

      setState(() => _allowExit = true);

      context.pushReplacement(
        '/attempts/${_attempt.attemptId}/result',
        extra: QuizResultPage(
          attemptId: _attempt.attemptId,
          initial: result,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _snack('Nộp bài thất bại: $e');
    }
  }

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  void _leave() {
    setState(() => _allowExit = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.canPop() ? context.pop() : context.go('/exam');
    });
  }

  Future<void> _confirmExit() async {
    final percent = (_answers.length * 100 / _total).round();
    final r = await _dialog(
      title: 'Bạn đang hoàn thành $percent%',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _answers.length / _total,
              minHeight: 8,
              color: _accent,
              backgroundColor: const Color(0xFFE2E8F0),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Đã làm ${_answers.length}/$_total câu',
            style: AppTheme.body(size: 13, color: _grey),
          ),
          const SizedBox(height: 12),
          Text(
            'Lưu lại để bạn có thể làm tiếp bất cứ lúc nào.',
            style: AppTheme.body(size: 14, color: const Color(0xFF374151)),
          ),
        ],
      ),
      primary: 'Lưu quá trình và thoát',
      primaryValue: 1,
      secondary: 'Tiếp tục làm bài',
      secondaryValue: 0,
    );
    if (r == 1) {
      _saveDebounce?.cancel();
      await _saveNow();
      if (!mounted) return;
      _snack('Đã lưu quá trình làm bài');
      _timer?.cancel();
      setState(() => _allowExit = true);
      _leave();
    }
  }

  String get _clock {
    final m = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final s = (_secondsLeft % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  bool get _isCurrentCorrect {
    final correct = _qs[_cur].correctIndexes;
    if (correct == null || correct.isEmpty) return false;
    final chosen = _answers[_cur] ?? {};
    return chosen.length == correct.length && chosen.containsAll(correct);
  }

  List<String> get _correctLetters {
    final correct = _qs[_cur].correctIndexes ?? [];
    return correct.map((i) => String.fromCharCode(65 + i)).toList();
  }

  _OptState _optionState(int i) {
    final chosen = _answers[_cur] ?? {};
    if (_locked(_cur)) {
      final correct = _qs[_cur].correctIndexes ?? [];
      if (correct.contains(i)) return _OptState.correct;
      if (chosen.contains(i)) return _OptState.wrong;
      return _OptState.normal;
    }
    return chosen.contains(i) ? _OptState.selected : _OptState.normal;
  }

  @override
  Widget build(BuildContext context) {
    final q = _qs[_cur];
    final flagged = _flags.contains(_cur);
    final isLast = _cur == _total - 1;

    return PopScope(
      canPop: _allowExit,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Không thể thoát khi đang làm bài! Hãy nộp bài trước.',
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      child: Scaffold(
        backgroundColor: kPageBg,
        body: SafeArea(
          child: Stack(
            children: [
              // GIAO DIỆN LÀM BÀI
              Column(
                children: [
                  // TOP BAR
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: IconButton(
                              tooltip: 'Thoát',
                              onPressed: _confirmExit,
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ),
                        ),
                        Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _timed
                                    ? Icons.schedule_rounded
                                    : Icons.all_inclusive_rounded,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _timed ? _clock : 'Luyện tập',
                                style: AppTheme.heading2(
                                  size: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _submitting ? null : () => _submit(),
                              child: Text(
                                'Nộp bài',
                                style: AppTheme.heading(
                                  size: 14,
                                  color: _accent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // PROGRESS
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Câu ${_cur + 1} / $_total',
                              style: AppTheme.body(size: 12, color: _grey),
                            ),
                            Text(
                              'Đã làm ${_answers.length}/$_total',
                              style: AppTheme.body(size: 12, color: _grey),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: _answers.length / _total,
                            minHeight: 6,
                            color: _accent,
                            backgroundColor: const Color(0xFFE2E8F0),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // QUESTION + OPTIONS
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _line),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE0F4FF),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      child: Text(
                                        'Câu ${_cur + 1}${q.multiple ? ' (nhiều đáp án)' : ''}',
                                        style: AppTheme.heading(
                                          size: 12,
                                          color: _accent,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    tooltip: flagged
                                        ? 'Bỏ đánh dấu'
                                        : 'Đánh dấu',
                                    onPressed: () => setState(
                                      () => flagged
                                          ? _flags.remove(_cur)
                                          : _flags.add(_cur),
                                    ),
                                    style: IconButton.styleFrom(
                                      backgroundColor: flagged
                                          ? const Color(0xFFFEF3C7)
                                          : null,
                                    ),
                                    icon: Icon(
                                      flagged
                                          ? Icons.flag_rounded
                                          : Icons.outlined_flag_rounded,
                                      color: flagged ? _amber : _grey,
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    tooltip: 'Thêm',
                                    icon: const Icon(
                                      Icons.more_horiz_rounded,
                                      color: _grey,
                                    ),
                                    onSelected: (_) => _report(),
                                    itemBuilder: (_) => [
                                      PopupMenuItem(
                                        value: 'report',
                                        enabled: !_reported.contains(_cur),
                                        child: Text(
                                          _reported.contains(_cur)
                                              ? 'Đã báo lỗi câu này'
                                              : 'Báo lỗi câu này',
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                q.content,
                                style: AppTheme.heading2(
                                  size: 18,
                                  fontWeight: FontWeight.w700,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        for (var i = 0; i < q.options.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _OptionTile(
                              letter: String.fromCharCode(65 + i),
                              text: q.options[i].content,
                              state: _optionState(i),
                              onTap: _locked(_cur)
                                  ? null
                                  : () => _selectOption(i),
                            ),
                          ),
                        if (_locked(_cur))
                          _Feedback(
                            correct: _isCurrentCorrect,
                            rightLetters: _correctLetters,
                            explanation: q.explanation,
                          ),
                      ],
                    ),
                  ),

                  // BOTTOM BAR
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: _line)),
                    ),
                    child: Row(
                      children: [
                        Badge(
                          label: Text('${_flags.length}'),
                          isLabelVisible: _flags.isNotEmpty,
                          backgroundColor: const Color(0xFFD97706),
                          child: _SquareButton(
                            tooltip: 'Danh sách câu',
                            icon: Icons.grid_view_rounded,
                            onTap: _openGrid,
                          ),
                        ),
                        const SizedBox(width: 10),
                        _SquareButton(
                          tooltip: 'Câu trước',
                          icon: Icons.chevron_left_rounded,
                          onTap: _cur == 0
                              ? null
                              : () => setState(() => _cur--),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 52,
                            child: _pendingConfirm
                                ? FilledButton(
                                    onPressed: _confirmCurrent,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: _accent,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    child: Text(
                                      'Xác nhận đáp án',
                                      style: AppTheme.heading2(
                                        size: 16,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  )
                                : FilledButton(
                                    onPressed: _submitting
                                        ? null
                                        : (isLast
                                              ? () => _submit()
                                              : () => setState(() => _cur++)),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: _accent,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        if (_submitting)
                                          const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        else ...[
                                          Text(
                                            isLast ? 'Nộp bài' : 'Câu sau',
                                            style: AppTheme.heading2(
                                              size: 16,
                                              color: Colors.white,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          if (!isLast) ...[
                                            const SizedBox(width: 6),
                                            const Icon(
                                              Icons.chevron_right_rounded,
                                              color: Colors.white,
                                            ),
                                          ],
                                        ],
                                      ],
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // ✅ WIDGET GIÁM SÁT CAMERA (Chỉ hiện khi mode là EXAM)
              if (_showAiCamera)
                Positioned(
                  top: 60,
                  right: 16,
                  child: kIsWeb
                      ? Container(
                          width: 90,
                          height: 110,
                          decoration: BoxDecoration(
                            color: Colors.black87,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.green, width: 2),
                          ),
                          child: const Center(
                            child: Text(
                              'AI Camera\n(Mobile Only)',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white, fontSize: 10),
                            ),
                          ),
                        )
                      : ProctorCameraWidget(onViolation: _handleCameraViolation),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<int?> _dialogMissingAnswers() async {
    final missing = [
      for (var i = 0; i < _total; i++)
        if (!_answers.containsKey(i)) i,
    ];
    final r = await _dialog(
      title: 'Bạn còn ${missing.length} câu chưa làm',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hãy hoàn thành để không bỏ lỡ điểm, hoặc nộp bài ngay nếu bạn muốn.',
            style: AppTheme.body(size: 14, color: const Color(0xFF374151)),
          ),
          const SizedBox(height: 12),
          Builder(
            builder: (ctx) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final i in missing.take(10))
                  ActionChip(
                    label: Text('Câu ${i + 1}'),
                    labelStyle: AppTheme.body(size: 12, color: _accent),
                    backgroundColor: const Color(0xFFE0F4FF),
                    side: BorderSide.none,
                    shape: const StadiumBorder(),
                    onPressed: () => Navigator.of(ctx).pop(i),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Nộp rồi sẽ không thể sửa lại bài.',
            style: AppTheme.body(size: 12, color: const Color(0xFF92400E)),
          ),
        ],
      ),
      primary: 'Làm tiếp ${missing.length} câu còn lại',
      primaryValue: missing.first,
      secondary: 'Vẫn nộp bài',
      secondaryValue: -1,
    );
    return r;
  }

  Future<int?> _dialog({
    required String title,
    required Widget content,
    required String primary,
    required int primaryValue,
    required String secondary,
    required int secondaryValue,
  }) {
    return showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTheme.heading2(size: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              content,
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(primaryValue),
                style: FilledButton.styleFrom(
                  backgroundColor: _accent,
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  primary,
                  style: AppTheme.heading2(
                    size: 16,
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => Navigator.of(ctx).pop(secondaryValue),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: const StadiumBorder(),
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                child: Text(
                  secondary,
                  style: AppTheme.heading2(
                    size: 16,
                    color: const Color(0xFF374151),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openGrid() {
    // (Giữ nguyên code grid của bạn)
  }

  Future<void> _report() async {
    // (Giữ nguyên code report của bạn)
  }
}

enum _OptState { normal, selected, correct, wrong }

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.letter,
    required this.text,
    required this.state,
    required this.onTap,
  });
  final String letter;
  final String text;
  final _OptState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF16A34A);
    const rose = Color(0xFFE11D48);
    final (bg, edge, circle, circleText) = switch (state) {
      _OptState.selected => (
        const Color(0xFFE0F4FF),
        _accent,
        _accent,
        Colors.white,
      ),
      _OptState.correct => (
        const Color(0xFFDCFCE7),
        green,
        green,
        Colors.white,
      ),
      _OptState.wrong => (const Color(0xFFFFE4E6), rose, rose, Colors.white),
      _OptState.normal => (
        Colors.white,
        _line,
        const Color(0xFFEEF2FF),
        const Color(0xFF3730A3),
      ),
    };
    final emphasized = state != _OptState.normal;
    final tag = switch (state) {
      _OptState.correct => ('Đáp án đúng', const Color(0xFF166534)),
      _OptState.wrong => ('Bạn chọn', const Color(0xFF9F1239)),
      _ => null,
    };

    return Semantics(
      button: true,
      selected: state == _OptState.selected,
      label: 'Đáp án $letter: $text${tag == null ? '' : ', ${tag.$1}'}',
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: edge, width: emphasized ? 1.5 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: circle,
                    ),
                    child: Text(
                      letter,
                      style: AppTheme.heading2(
                        size: 13,
                        color: circleText,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      text,
                      style: AppTheme.body(
                        size: 16,
                        weight: emphasized ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (tag != null)
                    Text(
                      tag.$1,
                      style: AppTheme.heading(
                        size: 12,
                        color: tag.$2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({
    required this.correct,
    required this.rightLetters,
    this.explanation,
  });
  final bool correct;
  final List<String> rightLetters;
  final String? explanation;

  @override
  Widget build(BuildContext context) {
    final ex = explanation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: correct ? const Color(0xFFDCFCE7) : const Color(0xFFFFE4E6),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            correct
                ? 'Chính xác! Bạn làm tốt lắm.'
                : 'Chưa đúng, đáp án đúng là ${rightLetters.join(', ')}.',
            style: AppTheme.heading(
              size: 14,
              color: correct
                  ? const Color(0xFF166534)
                  : const Color(0xFF9F1239),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (ex != null && ex.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFE0F4FF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Giải thích',
                  style: AppTheme.heading(
                    size: 12,
                    color: _accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(ex, style: AppTheme.body(size: 13, height: 1.5)),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SquareButton extends StatelessWidget {
  const _SquareButton({required this.tooltip, required this.icon, this.onTap});
  final String tooltip;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0.4 : 1,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Tooltip(
            message: tooltip,
            child: SizedBox(
              width: 54,
              height: 52,
              child: Icon(icon, color: const Color(0xFF374151)),
            ),
          ),
        ),
      ),
    );
  }
}
