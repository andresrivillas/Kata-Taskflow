import 'package:intl/intl.dart';

enum TaskPriority { low, medium, high }

enum SyncState { synced, pendingCreate, pendingUpdate, pendingDelete }

class TaskModel {
  final String id;
  final String title;
  final String description;
  final DateTime dueDate;
  final String category;
  final TaskPriority priority;
  final bool isCompleted;
  final SyncState syncState;
  final String? userId;

  const TaskModel({
    required this.id,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.category,
    required this.priority,
    required this.isCompleted,
    this.syncState = SyncState.synced,
    this.userId,
  });

  TaskModel copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dueDate,
    String? category,
    TaskPriority? priority,
    bool? isCompleted,
    SyncState? syncState,
    String? userId,
  }) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      isCompleted: isCompleted ?? this.isCompleted,
      syncState: syncState ?? this.syncState,
      userId: userId ?? this.userId,
    );
  }

  Map<String, dynamic> toJson() {
    final json = {
      'id': id,
      'title': title,
      'description': description,
      'due_date': dueDate.toIso8601String(),
      'category': category,
      'priority': priority.name,
      'is_completed': isCompleted,
      'sync_state': syncState.name,
    };
    if (userId != null) {
      json['user_id'] = userId!;
    }
    return json;
  }

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      dueDate: json['due_date'] != null
          ? DateTime.parse(json['due_date'] as String)
          : DateTime.now(),
      category: json['category'] as String? ?? 'Others',
      priority: _parsePriority(json['priority'] as String?),
      isCompleted: json['is_completed'] as bool? ?? false,
      syncState: _parseSyncState(json['sync_state'] as String?),
      userId: json['user_id'] as String?,
    );
  }

  static TaskPriority _parsePriority(String? value) {
    if (value == null) return TaskPriority.medium;
    return TaskPriority.values.firstWhere(
      (e) => e.name.toLowerCase() == value.toLowerCase(),
      orElse: () => TaskPriority.medium,
    );
  }

  static SyncState _parseSyncState(String? value) {
    if (value == null) return SyncState.synced;
    return SyncState.values.firstWhere(
      (e) => e.name.toLowerCase() == value.toLowerCase(),
      orElse: () => SyncState.synced,
    );
  }

  String get formattedDueDate {
    return DateFormat('MMM dd, yyyy').format(dueDate);
  }

  bool get isOverdue {
    if (isCompleted) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final taskDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
    return taskDay.isBefore(today);
  }
}
