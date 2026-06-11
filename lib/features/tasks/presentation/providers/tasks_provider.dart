import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taskflow/features/auth/presentation/providers/auth_provider.dart';
import 'package:taskflow/features/profile_settings/presentation/providers/settings_provider.dart';
import 'package:taskflow/features/tasks/data/datasources/tasks_local_datasource.dart';
import 'package:taskflow/features/tasks/data/datasources/tasks_remote_datasource.dart';
import 'package:taskflow/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:taskflow/features/tasks/domain/entities/task_model.dart';
import 'package:taskflow/features/tasks/domain/repositories/task_repository.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

class TasksState {
  final List<TaskModel> tasks;
  final bool isLoading;
  final String? errorMessage;

  final String searchQuery;
  final String selectedCategory;
  final String selectedStatus;
  final String selectedPriority;

  const TasksState({
    this.tasks = const [],
    this.isLoading = false,
    this.errorMessage,
    this.searchQuery = '',
    this.selectedCategory = 'All',
    this.selectedStatus = 'All',
    this.selectedPriority = 'All',
  });

  TasksState copyWith({
    List<TaskModel>? tasks,
    bool? isLoading,
    String? errorMessage,
    String? searchQuery,
    String? selectedCategory,
    String? selectedStatus,
    String? selectedPriority,
  }) {
    return TasksState(
      tasks: tasks ?? this.tasks,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      selectedStatus: selectedStatus ?? this.selectedStatus,
      selectedPriority: selectedPriority ?? this.selectedPriority,
    );
  }

  List<TaskModel> get filteredTasks {
    return tasks.where((task) {
      if (searchQuery.isNotEmpty) {
        final query = searchQuery.toLowerCase();
        final matchTitle = task.title.toLowerCase().contains(query);
        final matchDesc = task.description.toLowerCase().contains(query);
        if (!matchTitle && !matchDesc) return false;
      }

      if (selectedCategory != 'All') {
        if (task.category.toLowerCase() != selectedCategory.toLowerCase()) {
          return false;
        }
      }

      if (selectedStatus != 'All') {
        final isCompletedFilter = selectedStatus == 'Completed';
        if (task.isCompleted != isCompletedFilter) return false;
      }

      if (selectedPriority != 'All') {
        if (task.priority.name.toLowerCase() !=
            selectedPriority.toLowerCase()) {
          return false;
        }
      }

      return true;
    }).toList()..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  }

  int get totalTasksCount => tasks.length;
  int get completedTasksCount => tasks.where((t) => t.isCompleted).length;
  int get pendingTasksCount => tasks.where((t) => !t.isCompleted).length;

  double get completionRate {
    if (totalTasksCount == 0) return 0.0;
    return completedTasksCount / totalTasksCount;
  }

  Map<String, int> get categoryTaskCounts {
    final Map<String, int> counts = {};
    for (final task in tasks) {
      counts[task.category] = (counts[task.category] ?? 0) + 1;
    }
    return counts;
  }
}

class TasksNotifier extends StateNotifier<TasksState> {
  final TaskRepository _repository;

  TasksNotifier(this._repository) : super(const TasksState()) {
    loadTasks();
  }

  Future<void> loadTasks() async {
    state = state.copyWith(isLoading: true);
    try {
      final list = await _repository.getTasks();
      state = state.copyWith(tasks: list, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> addTask({
    required String title,
    required String description,
    required DateTime dueDate,
    required String category,
    required TaskPriority priority,
  }) async {
    final newTask = TaskModel(
      id: const Uuid().v4(),
      title: title,
      description: description,
      dueDate: dueDate,
      category: category,
      priority: priority,
      isCompleted: false,
    );

    final updatedList = List<TaskModel>.from(state.tasks)..add(newTask);
    state = state.copyWith(tasks: updatedList);

    await _repository.createTask(newTask);
    await loadTasks();
  }

  Future<void> restoreTask(TaskModel task) async {
    final restoredTask = task.copyWith(syncState: SyncState.synced);
    state = state.copyWith(tasks: [...state.tasks, restoredTask]);

    await _repository.createTask(restoredTask);
    await loadTasks();
  }

  Future<void> editTask(TaskModel updatedTask) async {
    final updatedList = state.tasks
        .map((t) => t.id == updatedTask.id ? updatedTask : t)
        .toList();
    state = state.copyWith(tasks: updatedList);

    await _repository.updateTask(updatedTask);
    await loadTasks();
  }

  Future<void> toggleTaskCompletion(String taskId) async {
    TaskModel? task;
    for (final candidate in state.tasks) {
      if (candidate.id == taskId) {
        task = candidate;
        break;
      }
    }
    if (task == null) return;

    final toggled = task.copyWith(isCompleted: !task.isCompleted);

    final updatedList = state.tasks
        .map((t) => t.id == taskId ? toggled : t)
        .toList();
    state = state.copyWith(tasks: updatedList);

    await _repository.updateTask(toggled);
    await loadTasks();
  }

  Future<void> deleteTask(String taskId) async {
    final updatedList = state.tasks.where((t) => t.id != taskId).toList();
    state = state.copyWith(tasks: updatedList);

    await _repository.deleteTask(taskId);
    await loadTasks();
  }

  Future<void> sync() async {
    state = state.copyWith(isLoading: true);
    await _repository.syncTasks();
    await loadTasks();
  }

  void updateSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void updateCategoryFilter(String category) {
    state = state.copyWith(selectedCategory: category);
  }

  void updateStatusFilter(String status) {
    state = state.copyWith(selectedStatus: status);
  }

  void updatePriorityFilter(String priority) {
    state = state.copyWith(selectedPriority: priority);
  }

  void resetFilters() {
    state = state.copyWith(
      searchQuery: '',
      selectedCategory: 'All',
      selectedStatus: 'All',
      selectedPriority: 'All',
    );
  }
}

final tasksBoxProvider = Provider<Box>((ref) {
  throw UnimplementedError('Initialize Hive Tasks Box in main.dart first!');
});

final tasksLocalDataSourceProvider = Provider<TasksLocalDataSource>((ref) {
  final box = ref.watch(tasksBoxProvider);
  return TasksLocalDataSource(box);
});

final tasksRemoteDataSourceProvider = Provider<TasksRemoteDataSource>((ref) {
  return TasksRemoteDataSource();
});

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  final local = ref.watch(tasksLocalDataSourceProvider);
  final remote = ref.watch(tasksRemoteDataSourceProvider);
  final settings = ref.watch(settingsProvider);
  return TaskRepositoryImpl(
    localDataSource: local,
    remoteDataSource: remote,
    isLocalOnlyMode: settings.isLocalOnlyMode,
  );
});

final StateNotifierProvider<TasksNotifier, TasksState> tasksProvider =
    StateNotifierProvider<TasksNotifier, TasksState>((ref) {
      final repo = ref.watch(taskRepositoryProvider);

      ref.listen(authProvider, (previous, next) {
        if (next.status == AuthStatus.authenticated ||
            next.status == AuthStatus.unauthenticated) {
          ref.read(tasksProvider.notifier).loadTasks();
        }
      });

      return TasksNotifier(repo);
    });
