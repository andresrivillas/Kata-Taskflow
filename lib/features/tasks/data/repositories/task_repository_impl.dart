import 'package:taskflow/core/network/supabase_manager.dart';
import 'package:taskflow/features/tasks/data/datasources/tasks_local_datasource.dart';
import 'package:taskflow/features/tasks/data/datasources/tasks_remote_datasource.dart';
import 'package:taskflow/features/tasks/domain/entities/task_model.dart';
import 'package:taskflow/features/tasks/domain/repositories/task_repository.dart';

class TaskRepositoryImpl implements TaskRepository {
  final TasksLocalDataSource localDataSource;
  final TasksRemoteDataSource remoteDataSource;
  final bool isLocalOnlyMode;

  TaskRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.isLocalOnlyMode,
  });

  bool get _isLocalOnly => isLocalOnlyMode;
  String? get _currentUserId => SupabaseManager.instance.currentUserId;

  @override
  Future<List<TaskModel>> getTasks() async {
    final currentUserId = _currentUserId;
    if (currentUserId == null) return [];

    final localTasks = localDataSource.getActiveTasks(userId: currentUserId);

    if (_isLocalOnly) {
      return localTasks;
    }

    try {
      final remoteTasks = await remoteDataSource.fetchTasks(currentUserId);

      for (final remote in remoteTasks) {
        final scopedRemote = remote.copyWith(userId: currentUserId);
        final local = localDataSource.getTask(remote.id, userId: currentUserId);
        if (local == null) {
          await localDataSource.saveTask(
            scopedRemote.copyWith(syncState: SyncState.synced),
          );
        } else {
          if (local.syncState == SyncState.synced) {
            await localDataSource.saveTask(
              scopedRemote.copyWith(syncState: SyncState.synced),
            );
          }
        }
      }

      return localDataSource.getActiveTasks(userId: currentUserId);
    } catch (_) {
      return localTasks;
    }
  }

  @override
  Future<void> createTask(TaskModel task) async {
    final currentUserId = _currentUserId;
    if (currentUserId == null) return;

    final scopedTask = task.copyWith(userId: currentUserId);

    if (_isLocalOnly) {
      await localDataSource.saveTask(
        scopedTask.copyWith(syncState: SyncState.synced),
      );
      return;
    }

    final pendingTask = scopedTask.copyWith(syncState: SyncState.pendingCreate);
    await localDataSource.saveTask(pendingTask);

    try {
      await remoteDataSource.upsertTask(pendingTask, currentUserId);
      await localDataSource.saveTask(
        scopedTask.copyWith(syncState: SyncState.synced),
      );
    } catch (_) {}
  }

  @override
  Future<void> updateTask(TaskModel task) async {
    final currentUserId = _currentUserId;
    if (currentUserId == null) return;

    final scopedTask = task.copyWith(userId: currentUserId);
    final local = localDataSource.getTask(scopedTask.id, userId: currentUserId);
    final syncState = (local?.syncState == SyncState.pendingCreate)
        ? SyncState.pendingCreate
        : SyncState.pendingUpdate;

    if (_isLocalOnly) {
      await localDataSource.saveTask(
        scopedTask.copyWith(syncState: SyncState.synced),
      );
      return;
    }

    final pendingTask = scopedTask.copyWith(syncState: syncState);
    await localDataSource.saveTask(pendingTask);

    try {
      await remoteDataSource.upsertTask(pendingTask, currentUserId);
      await localDataSource.saveTask(
        scopedTask.copyWith(syncState: SyncState.synced),
      );
    } catch (_) {}
  }

  @override
  Future<void> deleteTask(String taskId) async {
    final currentUserId = _currentUserId;
    if (currentUserId == null) return;

    final local = localDataSource.getTask(taskId, userId: currentUserId);
    if (local == null) return;

    if (_isLocalOnly) {
      await localDataSource.deleteTaskPermanently(taskId);
      return;
    }

    if (local.syncState == SyncState.pendingCreate) {
      await localDataSource.deleteTaskPermanently(taskId);
      return;
    }

    final softDeletedTask = local.copyWith(syncState: SyncState.pendingDelete);
    await localDataSource.saveTask(softDeletedTask);

    try {
      await remoteDataSource.deleteTask(taskId, currentUserId);
      await localDataSource.deleteTaskPermanently(taskId);
    } catch (_) {}
  }

  @override
  Future<void> syncTasks() async {
    final currentUserId = _currentUserId;
    if (_isLocalOnly || currentUserId == null) return;

    final allTasks = localDataSource.getAllTasksForSync(userId: currentUserId);

    try {
      for (final task in allTasks) {
        if (task.syncState == SyncState.pendingCreate ||
            task.syncState == SyncState.pendingUpdate) {
          await remoteDataSource.upsertTask(task, currentUserId);
          await localDataSource.saveTask(
            task.copyWith(syncState: SyncState.synced),
          );
        } else if (task.syncState == SyncState.pendingDelete) {
          await remoteDataSource.deleteTask(task.id, currentUserId);
          await localDataSource.deleteTaskPermanently(task.id);
        }
      }

      final remoteTasks = await remoteDataSource.fetchTasks(currentUserId);
      for (final remote in remoteTasks) {
        await localDataSource.saveTask(
          remote.copyWith(userId: currentUserId, syncState: SyncState.synced),
        );
      }
    } catch (_) {}
  }
}
