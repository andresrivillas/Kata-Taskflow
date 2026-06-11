import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskflow/core/network/supabase_config.dart';
import 'package:taskflow/core/theme.dart';
import 'package:taskflow/core/network/supabase_manager.dart';
import 'package:taskflow/features/auth/presentation/providers/auth_provider.dart';
import 'package:taskflow/features/auth/presentation/screens/login_screen.dart';
import 'package:taskflow/features/profile_settings/presentation/providers/settings_provider.dart';
import 'package:taskflow/features/profile_settings/presentation/screens/profile_screen.dart';
import 'package:taskflow/features/tasks/presentation/providers/tasks_provider.dart';
import 'package:taskflow/features/tasks/presentation/screens/dashboard_screen.dart';
import 'package:taskflow/features/tasks/presentation/screens/task_list_screen.dart';
import 'package:taskflow/features/tasks/presentation/screens/task_form_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  final tasksBox = await Hive.openBox('tasks_box');

  final prefs = await SharedPreferences.getInstance();
  final supabaseConfig = await SupabaseConfig.loadFromEnvAsset();

  await SupabaseManager.instance.initialize(
    supabaseConfig.url,
    supabaseConfig.publishableKey,
  );

  runApp(
    ProviderScope(
      overrides: [
        supabaseConfigProvider.overrideWithValue(supabaseConfig),
        sharedPreferencesProvider.overrideWithValue(prefs),
        tasksBoxProvider.overrideWithValue(tasksBox),
      ],
      child: const MainApp(),
    ),
  );
}

class MainApp extends ConsumerWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final authState = ref.watch(authProvider);

    return MaterialApp(
      title: 'TaskFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(colorSchemeSeed: settings.colorSchemeSeed),
      darkTheme: AppTheme.darkTheme(colorSchemeSeed: settings.colorSchemeSeed),
      themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: _buildHome(authState, settings.colorSchemeSeed),
    );
  }

  Widget _buildHome(AuthState authState, Color primary) {
    switch (authState.status) {
      case AuthStatus.initial:
      case AuthStatus.checkingSession:
        return Scaffold(
          body: Center(
            child: CircularProgressIndicator(color: primary),
          ),
        );
      case AuthStatus.loading:
        return authState.user == null
            ? const LoginScreen()
            : const MainNavigationContainer();
      case AuthStatus.authenticated:
        return const MainNavigationContainer();
      case AuthStatus.unauthenticated:
      case AuthStatus.error:
        return const LoginScreen();
    }
  }
}

class MainNavigationContainer extends StatefulWidget {
  const MainNavigationContainer({super.key});

  @override
  State<MainNavigationContainer> createState() =>
      _MainNavigationContainerState();
}

class _MainNavigationContainerState extends State<MainNavigationContainer> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final screens = [
      DashboardScreen(
        onViewAllTasks: () {
          setState(() {
            _selectedIndex = 1;
          });
        },
      ),
      const TaskListScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: (isDark ? AppTheme.darkBorder : AppTheme.lightBorder)
                  .withValues(alpha: 0.5),
              width: 1,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            setState(() {
              _selectedIndex = index;
            });
          },
          backgroundColor: isDark
              ? AppTheme.darkBackground
              : AppTheme.lightBackground,
          indicatorColor: primary.withValues(alpha: 0.15),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(
                Icons.dashboard_rounded,
                color: primary,
              ),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: const Icon(Icons.playlist_add_check_rounded),
              selectedIcon: Icon(
                Icons.task_alt_rounded,
                color: primary,
              ),
              label: 'Tasks',
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: Icon(
                Icons.settings_rounded,
                color: primary,
              ),
              label: 'Settings',
            ),
          ],
        ),
      ),
      floatingActionButton: _selectedIndex != 2
          ? FloatingActionButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TaskFormScreen()),
                );
              },
              backgroundColor: primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.add_rounded, size: 28),
            )
          : null,
    );
  }
}
