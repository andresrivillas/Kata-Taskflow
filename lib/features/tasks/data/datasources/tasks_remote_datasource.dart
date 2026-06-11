import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:taskflow/core/network/supabase_manager.dart';
import 'package:taskflow/features/tasks/domain/entities/task_model.dart';

class TasksRemoteDataSource {
  SupabaseClient? get _client => SupabaseManager.instance.client;

  bool get _isRemoteActive => _client != null;

  Future<List<TaskModel>> fetchTasks(String userId) async {
    if (!_isRemoteActive) return [];

    try {
      final List<dynamic> response = await _client!
          .from('tasks')
          .select()
          .eq('user_id', userId);

      return response
          .map(
            (item) =>
                TaskModel.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList();
    } catch (e) {
      throw Exception('Remote fetch tasks failed: $e');
    }
  }

  Future<void> upsertTask(TaskModel task, String userId) async {
    if (!_isRemoteActive) return;

    try {
      final Map<String, dynamic> json = task.toJson();
      json['user_id'] = userId;
      json.remove('sync_state');

      await _client!.from('tasks').upsert(json);
    } catch (e) {
      throw Exception('Remote upsert task failed: $e');
    }
  }

  Future<void> deleteTask(String taskId, String userId) async {
    if (!_isRemoteActive) return;

    try {
      await _client!
          .from('tasks')
          .delete()
          .eq('id', taskId)
          .eq('user_id', userId);
    } catch (e) {
      throw Exception('Remote delete task failed: $e');
    }
  }
}
