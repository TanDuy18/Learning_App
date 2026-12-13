import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/quiz_play_repository.dart';

class QuizResultPage extends ConsumerStatefulWidget {
  const QuizResultPage({super.key, required this.attemptId, this.initial});
  final int attemptId;
  final PlayResult? initial;

  @override
  ConsumerState<QuizResultPage> createState() => _QuizResultPageState();
}

class _QuizResultPageState extends ConsumerState<QuizResultPage> {
  late final Future<PlayResult> _future = widget.initial != null
      ? Future.value(widget.initial!)
      : ref.read(quizPlayRepositoryProvider).result(widget.attemptId);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PlayResult>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final r = snap.data;
        if (r == null) {
          return const Scaffold(body: Center(child: Text('Chưa có kết quả')));
        }
        return Scaffold(
          appBar: AppBar(title: Text('Kết quả ${r.score10}/10')),
          body: ListView(
            children: [
              for (final q in r.questions)
                ListTile(
                  title: Text(q.content),
                  subtitle: Text(
                    (q.correct == true ||
                            (q.selectedOptionIds.isNotEmpty &&
                                q.selectedOptionIds.toSet().length ==
                                    q.correctOptionIds.toSet().length &&
                                q.selectedOptionIds
                                    .toSet()
                                    .containsAll(q.correctOptionIds)))
                        ? 'Đúng'
                        : 'Sai',
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
