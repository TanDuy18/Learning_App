import 'package:go_router/go_router.dart';

import 'package:flutter/material.dart';

import '../../features/auth/presentation/login_page.dart';

import 'package:eduquiz/features/auth/presentation/splash_page.dart';
import 'package:eduquiz/features/onboarding/presentation/onboarding_page.dart';
import 'package:eduquiz/features/home/presentation/home_page.dart';
import 'package:eduquiz/features/exam/presentation/exam_page.dart';
import 'package:eduquiz/features/exam/presentation/exam_detail_page.dart';
import 'package:eduquiz/features/exam/widgets/exam_card.dart'; // cần cho ExamItem
import 'package:eduquiz/features/exam/presentation/exam_play_page.dart';
import 'package:eduquiz/features/exam/presentation/quiz_result_page.dart';

import '../../features/exam/data/quiz_play_repository.dart';

import 'package:eduquiz/core/router/main_shell.dart';
import 'package:eduquiz/features/profile/presentation/profile_page.dart';
import 'package:eduquiz/features/class/widgets/class_router_page.dart';
import 'package:eduquiz/features/class/presentation/create_class_page.dart';
import 'package:eduquiz/features/class/presentation/class_detail_page.dart';
import 'package:eduquiz/features/class/presentation/create_assignment_page.dart';
import 'package:eduquiz/features/class/presentation/select_quiz_page.dart';
import 'package:eduquiz/features/class/presentation/import_quiz_page.dart';

final appRouter = GoRouter(
  initialLocation: '/splash', // trước đây có thể là '/onboarding' hoặc '/login'
  routes: [
    GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingPage()),
    GoRoute(path: '/splash', builder: (_, __) => const SplashPage()),
    GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
    // Phải đặt TRƯỚC '/exams/:id', nếu không 'mine' bị hiểu là một id.
    GoRoute(
      path: '/exams/:id',
      builder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');
        if (id == null) {
          return const Scaffold(
            body: Center(child: Text('Đường dẫn không hợp lệ')),
          );
        }
        final extra = state.extra;
        return ExamDetailPage(
          examId: id,
          initial: extra is ExamItem ? extra : null,
        );
      },
    ),
    GoRoute(
      path: '/exams/:id/play',
      builder: (context, state) {
        final attempt = state.extra as PlayAttempt?;
        if (attempt == null) {
          return const Scaffold(
            body: Center(child: Text('Thiếu dữ liệu làm bài')),
          );
        }
        return ExamPlayPage(attempt: attempt);
      },
    ),
    GoRoute(
      path: '/attempts/:id/result',
      builder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');
        if (id == null) {
          return const Scaffold(
            body: Center(child: Text('Đường dẫn không hợp lệ')),
          );
        }
        final initial = state.extra as PlayResult?;
        return QuizResultPage(attemptId: id, initial: initial);
      },
    ),

    GoRoute(
      path: '/classes/create',
      builder: (_, __) => const CreateClassPage(),
    ),
    GoRoute(
      path: '/classes/detail/:id', // Lấy ID lớp
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return ClassDetailPage(classId: id);
      },
    ),
    // Thêm vào appRouter:
    GoRoute(
      path: '/classes/:id/assign',
      builder: (context, state) => CreateAssignmentPage(classId: state.pathParameters['id']!),
      routes: [
        GoRoute(
          path: 'select-quiz',
          builder: (context, state) => SelectQuizPage(classId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: 'import-quiz',
          builder: (context, state) => ImportQuizPage(classId: state.pathParameters['id']!),
        ),
      ],
    ),
    // ==========================================
    // 3. CÁC ROUTE CÓ BOTTOM NAV (Dùng StatefulShellRoute)
    // ==========================================
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        // Trả về MainShell chứa navigationShell và AppBottomNav
        return MainShell(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/home', builder: (_, __) => const HomePage()),
          ],
        ),

        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/class',
              builder: (_, __) => const ClassRouterPage(),
            ),
          ],
        ),

        StatefulShellBranch(
          routes: [
            GoRoute(path: '/exam', builder: (_, __) => const ExamsPage()),
          ],
        ),

        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/history',
              builder: (_, __) =>
                  const Scaffold(body: Center(child: Text('Lịch sử'))),
            ),
          ],
        ),

        StatefulShellBranch(
          routes: [
            GoRoute(path: '/profile', builder: (_, __) => const ProfilePage()),
          ],
        ),
      ],
    ),
  ],
);
