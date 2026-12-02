import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/config/app_theme.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/home/presentation/pages/admin_shell_page.dart';
import 'features/home/presentation/pages/student_shell_page.dart';

class UnsaacCharlasApp extends ConsumerWidget {
  const UnsaacCharlasApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    Widget home;
    if (!authState.isInitialized) {
      home = const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    } else if (authState.user == null) {
      home = const LoginPage();
    } else if (authState.user!.isAdmin) {
      home = const AdminShellPage();
    } else {
      home = const StudentShellPage();
    }

    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: home,
    );
  }
}
