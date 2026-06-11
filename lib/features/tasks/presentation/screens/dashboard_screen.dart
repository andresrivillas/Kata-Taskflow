import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taskflow/core/theme.dart';
import 'package:taskflow/core/widgets/glass_card.dart';
import 'package:taskflow/features/auth/presentation/providers/auth_provider.dart';
import 'package:taskflow/features/profile_settings/presentation/providers/settings_provider.dart';
import 'package:taskflow/features/tasks/domain/entities/task_model.dart';
import 'package:taskflow/features/tasks/presentation/providers/tasks_provider.dart';
import 'package:taskflow/features/tasks/presentation/screens/task_form_screen.dart';

class DashboardScreen extends ConsumerWidget {
  final VoidCallback? onViewAllTasks;

  const DashboardScreen({super.key, this.onViewAllTasks});

  String _getGreeting(String userName) {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning, $userName';
    if (hour < 18) return 'Good Afternoon, $userName';
    return 'Good Evening, $userName';
  }

  Color _getPriorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low:
        return AppTheme.secondary;
      case TaskPriority.medium:
        return AppTheme.warning;
      case TaskPriority.high:
        return AppTheme.danger;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final tasksState = ref.watch(tasksProvider);
    final settings = ref.watch(settingsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    final subtitleColor = isDark
        ? AppTheme.darkTextSecondary
        : AppTheme.lightTextSecondary;

    final upcomingTasks = tasksState.tasks.where((t) => !t.isCompleted).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    final limitUpcoming = upcomingTasks.take(3).toList();

    return SafeArea(
      child: Scaffold(
        body: RefreshIndicator(
          onRefresh: () => ref.read(tasksProvider.notifier).sync(),
          color: primary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _getGreeting(user?.name ?? 'User'),
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.5,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Let's make today productive!",
                                style: TextStyle(
                                  color: subtitleColor,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () =>
                              ref.read(tasksProvider.notifier).sync(),
                          icon: Icon(
                            settings.isSupabaseConnected
                                ? Icons.cloud_done_rounded
                                : Icons.cloud_off_rounded,
                            color: settings.isSupabaseConnected
                                ? AppTheme.secondary
                                : AppTheme.warning,
                            size: 26,
                          ),
                          tooltip: settings.isSupabaseConnected
                              ? 'Synced with cloud'
                              : 'Local mode (click to sync)',
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    GlassCard(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          SizedBox(
                            height: 100,
                            width: 100,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                CircularProgressIndicator(
                                  value: tasksState.completionRate,
                                  strokeWidth: 10,
                                  backgroundColor:
                                      (isDark
                                              ? AppTheme.darkBorder
                                              : AppTheme.lightBorder)
                                          .withValues(alpha: 0.4),
                                  color: primary,
                                  strokeCap: StrokeCap.round,
                                ),
                                Center(
                                  child: Text(
                                    '${(tasksState.completionRate * 100).toInt()}%',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Overall Progress',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${tasksState.completedTasksCount} of ${tasksState.totalTasksCount} tasks completed',
                                  style: TextStyle(color: subtitleColor),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    _StatBadge(
                                      label: 'Pending',
                                      count: tasksState.pendingTasksCount,
                                      color: AppTheme.warning,
                                    ),
                                    const SizedBox(width: 8),
                                    _StatBadge(
                                      label: 'Completed',
                                      count: tasksState.completedTasksCount,
                                      color: AppTheme.secondary,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    Text(
                      'Categories Overview',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 90,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children:
                            [
                              'Work',
                              'Personal',
                              'Health',
                              'Shopping',
                              'Others',
                            ].map((cat) {
                              final catTasks = tasksState.tasks
                                  .where((t) => t.category == cat)
                                  .toList();
                              final count = catTasks.length;
                              final doneCount = catTasks
                                  .where((t) => t.isCompleted)
                                  .length;
                              final catRatio = count == 0
                                  ? 0.0
                                  : doneCount / count;

                              IconData catIcon;
                              Color catColor;
                              switch (cat) {
                                case 'Work':
                                  catIcon = Icons.work_outline_rounded;
                                  catColor = primary;
                                  break;
                                case 'Personal':
                                  catIcon = Icons.person_outline_rounded;
                                  catColor = AppTheme.secondary;
                                  break;
                                case 'Health':
                                  catIcon = Icons.favorite_border_rounded;
                                  catColor = AppTheme.danger;
                                  break;
                                case 'Shopping':
                                  catIcon = Icons.shopping_bag_outlined;
                                  catColor = AppTheme.warning;
                                  break;
                                default:
                                  catIcon = Icons.dashboard_customize_outlined;
                                  catColor = AppTheme.info;
                              }

                              return Container(
                                width: 140,
                                margin: const EdgeInsets.only(right: 12),
                                child: GlassCard(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Icon(
                                            catIcon,
                                            color: catColor,
                                            size: 20,
                                          ),
                                          Text(
                                            '$count',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        cat,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      LinearProgressIndicator(
                                        value: catRatio,
                                        backgroundColor:
                                            (isDark
                                                    ? AppTheme.darkBorder
                                                    : AppTheme.lightBorder)
                                                .withValues(alpha: 0.4),
                                        color: catColor,
                                        minHeight: 3,
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                      ),
                    ),
                    const SizedBox(height: 24),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Upcoming Deadlines',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        TextButton(
                          onPressed: onViewAllTasks,
                          child: const Text('View All'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    if (limitUpcoming.isEmpty)
                      GlassCard(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          children: [
                            Icon(
                              Icons.done_all_rounded,
                              size: 48,
                              color: AppTheme.secondary.withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'All caught up!',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'No pending tasks at the moment.',
                              style: TextStyle(
                                fontSize: 12,
                                color: subtitleColor,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...limitUpcoming.map((task) {
                        final priorityColor = _getPriorityColor(task.priority);
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: IconButton(
                              icon: const Icon(Icons.circle_outlined),
                              onPressed: () => ref
                                  .read(tasksProvider.notifier)
                                  .toggleTaskCompletion(task.id),
                            ),
                            title: Text(
                              task.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              'Due: ${task.formattedDueDate} • ${task.category}',
                              style: TextStyle(
                                fontSize: 12,
                                color: subtitleColor,
                              ),
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: priorityColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                task.priority.name.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: priorityColor,
                                ),
                              ),
                            ),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      TaskFormScreen(editTask: task),
                                ),
                              );
                            },
                          ),
                        );
                      }),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _StatBadge({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 6),
          Text(
            '$count $label',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
