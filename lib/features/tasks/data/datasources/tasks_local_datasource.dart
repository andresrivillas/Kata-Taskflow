import 'package:hive/hive.dart';
import 'package:taskflow/features/tasks/domain/entities/task_model.dart';

class TasksLocalDataSource {
  final Box _tasksBox;

  TasksLocalDataSource(this._tasksBox);

  List<TaskModel> getActiveTasks({String? userId}) {
    try {
      final List<TaskModel> tasks = [];
      for (final key in _tasksBox.keys) {
        final raw = _tasksBox.get(key);
        if (raw != null) {
          final Map<String, dynamic> jsonMap = Map<String, dynamic>.from(
            raw as Map,
          );
          final task = TaskModel.fromJson(jsonMap);
          if (_belongsToUser(task, userId) &&
              task.syncState != SyncState.pendingDelete) {
            tasks.add(task);
          }
        }
      }
      return tasks;
    } catch (e) {
      return [];
    }
  }

  List<TaskModel> getAllTasksForSync({String? userId}) {
    try {
      final List<TaskModel> tasks = [];
      for (final key in _tasksBox.keys) {
        final raw = _tasksBox.get(key);
        if (raw != null) {
          final Map<String, dynamic> jsonMap = Map<String, dynamic>.from(
            raw as Map,
          );
          final task = TaskModel.fromJson(jsonMap);
          if (_belongsToUser(task, userId)) {
            tasks.add(task);
          }
        }
      }
      return tasks;
    } catch (e) {
      return [];
    }
  }

  TaskModel? getTask(String id, {String? userId}) {
    final raw = _tasksBox.get(id);
    if (raw == null) return null;
    final Map<String, dynamic> jsonMap = Map<String, dynamic>.from(raw as Map);
    final task = TaskModel.fromJson(jsonMap);
    if (!_belongsToUser(task, userId)) return null;
    return task;
  }

  Future<void> saveTask(TaskModel task) async {
    await _tasksBox.put(task.id, task.toJson());
  }

  Future<void> deleteTaskPermanently(String id) async {
    await _tasksBox.delete(id);
  }

  Future<void> clearAll() async {
    await _tasksBox.clear();
  }

  bool _belongsToUser(TaskModel task, String? userId) {
    if (userId == null) return true;
    return task.userId == userId;
  }
}
