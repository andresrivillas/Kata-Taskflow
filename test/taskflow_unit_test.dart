import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskflow/core/network/supabase_config.dart';
import 'package:taskflow/features/tasks/domain/entities/task_model.dart';
import 'package:taskflow/features/tasks/domain/repositories/task_repository.dart';
import 'package:taskflow/features/tasks/presentation/providers/tasks_provider.dart';

// Mock class for TaskRepository using Mocktail
class MockTaskRepository extends Mock implements TaskRepository {}

void main() {
  group('SupabaseConfig Unit Tests', () {
    test('normalizes REST URL and reads publishable key from env content', () {
      final config = SupabaseConfig.fromEnvContent('''
SUPABASE_URL=https://example.supabase.co/rest/v1/
SUPABASE_PUBLISHABLE_KEY=sb_publishable_test
SUPABASE_START_IN_LOCAL_ONLY=false
''');

      expect(config.url, 'https://example.supabase.co');
      expect(config.publishableKey, 'sb_publishable_test');
      expect(config.startInLocalOnly, isFalse);
      expect(config.isConfigured, isTrue);
    });
  });

  group('TaskModel Unit Tests', () {
    test('JSON serialization & deserialization matches perfectly', () {
      final date = DateTime(2026, 12, 25);
      final task = TaskModel(
        id: 'test-id-123',
        title: 'Complete Mobile Project',
        description: 'Implement Clean Architecture',
        dueDate: date,
        category: 'Work',
        priority: TaskPriority.high,
        isCompleted: false,
      );

      final json = task.toJson();
      expect(json['id'], 'test-id-123');
      expect(json['title'], 'Complete Mobile Project');
      expect(json['due_date'], date.toIso8601String());
      expect(json['priority'], 'high');
      expect(json['is_completed'], false);
      expect(json['sync_state'], 'synced');

      final deserialized = TaskModel.fromJson(json);
      expect(deserialized.id, task.id);
      expect(deserialized.title, task.title);
      expect(deserialized.dueDate, task.dueDate);
      expect(deserialized.priority, task.priority);
      expect(deserialized.isCompleted, task.isCompleted);
      expect(deserialized.syncState, task.syncState);
    });

    test('isOverdue correctly evaluates past and future deadlines', () {
      final pastDate = DateTime.now().subtract(const Duration(days: 2));
      final futureDate = DateTime.now().add(const Duration(days: 2));

      final overdueTask = TaskModel(
        id: '1',
        title: 'Overdue Task',
        description: '',
        dueDate: pastDate,
        category: 'Personal',
        priority: TaskPriority.low,
        isCompleted: false,
      );

      final futureTask = TaskModel(
        id: '2',
        title: 'Future Task',
        description: '',
        dueDate: futureDate,
        category: 'Personal',
        priority: TaskPriority.low,
        isCompleted: false,
      );

      final completedPastTask = overdueTask.copyWith(isCompleted: true);

      expect(overdueTask.isOverdue, isTrue);
      expect(futureTask.isOverdue, isFalse);
      expect(
        completedPastTask.isOverdue,
        isFalse,
      ); // Completed tasks are never overdue
    });

    test('copyWith properly overrides values while preserving others', () {
      final task = TaskModel(
        id: '1',
        title: 'Original Title',
        description: 'Original Desc',
        dueDate: DateTime.now(),
        category: 'Work',
        priority: TaskPriority.medium,
        isCompleted: false,
      );

      final updated = task.copyWith(title: 'New Title', isCompleted: true);

      expect(updated.id, task.id);
      expect(updated.title, 'New Title');
      expect(updated.description, task.description);
      expect(updated.isCompleted, isTrue);
      expect(updated.priority, task.priority);
    });
  });

  group('TasksNotifier State Management Unit Tests', () {
    late MockTaskRepository mockRepo;
    late TasksNotifier notifier;

    final mockTasks = [
      TaskModel(
        id: 'a',
        title: 'Task A',
        description: 'Description A',
        dueDate: DateTime.now().add(const Duration(days: 1)),
        category: 'Work',
        priority: TaskPriority.medium,
        isCompleted: false,
      ),
      TaskModel(
        id: 'b',
        title: 'Task B',
        description: 'Description B',
        dueDate: DateTime.now().add(const Duration(days: 2)),
        category: 'Personal',
        priority: TaskPriority.high,
        isCompleted: true,
      ),
    ];

    setUp(() {
      mockRepo = MockTaskRepository();

      // Setup mock behaviors
      when(() => mockRepo.getTasks()).thenAnswer((_) async => mockTasks);
      when(() => mockRepo.createTask(any())).thenAnswer((_) async {});
      when(() => mockRepo.updateTask(any())).thenAnswer((_) async {});
      when(() => mockRepo.deleteTask(any())).thenAnswer((_) async {});

      notifier = TasksNotifier(mockRepo);
    });

    // Simple registration helper for mocktail parameter matching
    setUpAll(() {
      registerFallbackValue(
        TaskModel(
          id: '',
          title: '',
          description: '',
          dueDate: DateTime.now(),
          category: '',
          priority: TaskPriority.medium,
          isCompleted: false,
        ),
      );
    });

    test('Initial loading fetches all tasks from repository', () async {
      // Trigger load
      await notifier.loadTasks();

      expect(notifier.state.isLoading, isFalse);
      expect(notifier.state.tasks.length, 2);
      expect(notifier.state.totalTasksCount, 2);
      expect(notifier.state.completedTasksCount, 1);
      expect(notifier.state.pendingTasksCount, 1);
      expect(notifier.state.completionRate, 0.5);
    });

    test(
      'Filtering status and category matches computed lists correctly',
      () async {
        await notifier.loadTasks();

        // Filter by completed status only
        notifier.updateStatusFilter('Completed');
        expect(notifier.state.filteredTasks.length, 1);
        expect(notifier.state.filteredTasks.first.id, 'b');

        // Filter by personal category
        notifier.updateCategoryFilter('Personal');
        notifier.updateStatusFilter('All');
        expect(notifier.state.filteredTasks.length, 1);
        expect(notifier.state.filteredTasks.first.category, 'Personal');

        // Reset filters
        notifier.resetFilters();
        expect(notifier.state.filteredTasks.length, 2);
      },
    );

    test(
      'Optimistic task additions instantly update the local state tree',
      () async {
        await notifier.loadTasks();

        final futureDate = DateTime.now().add(const Duration(days: 3));

        // Trigger creation
        await notifier.addTask(
          title: 'Optimistic Create',
          description: 'Lag free',
          dueDate: futureDate,
          category: 'Work',
          priority: TaskPriority.high,
        );

        // Verify task repository was invoked
        verify(() => mockRepo.createTask(any())).called(1);
      },
    );
  });
}
