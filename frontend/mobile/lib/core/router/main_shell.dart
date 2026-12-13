import 'package:eduquiz/features/auth/providers/auth_controller.dart';
import 'package:eduquiz/features/home/widgets/bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Lấy avatar từ Riverpod
    final avatar = ref.watch(authControllerProvider).value?.avatarUrl;

    return Scaffold(
      // body này sẽ tự động chuyển đổi giữa các trang (Home, Exams, Assigned...)
      body: navigationShell, 
      
      // Gắn BottomNav ở đây 1 lần duy nhất
      bottomNavigationBar: AppBottomNav(
        currentIndex: navigationShell.currentIndex,
        avatarUrl: avatar,
        onTap: (i) {
          // navigationShell.goBranch là hàm chuẩn của GoRouter để chuyển tab
          // mà không làm mất state của trang đó
          navigationShell.goBranch(
            i,
            initialLocation: i == navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}
