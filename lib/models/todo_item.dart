import 'package:flutter/material.dart';

import 'sub_task.dart';
import 'todo_category.dart';

class TodoItem {
  String title;
  bool isCompleted;
  DateTime date;
  TodoCategory category;
  List<SubTask> subTasks;

  TodoItem({
    required this.title,
    required this.date,
    this.category = TodoCategory.blue,
    this.isCompleted = false,
    List<SubTask>? subTasks,
  }) : subTasks = subTasks ?? [];

  // ================================
  // 완료 수 계산
  // 대표 할 일과 하위 할 일을 각각 1건으로 센다.
  // ================================
  int get totalCount => 1 + subTasks.length;

  int get completedCount =>
      (isCompleted ? 1 : 0) +
      subTasks.where((subTask) => subTask.isCompleted).length;

  // ================================
  // 저장할 수 있는 형태로 변환
  // ================================
  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'isCompleted': isCompleted,
      'date': date.toIso8601String(),
      'category': category.name,
      'subTasks': subTasks.map((subTask) => subTask.toJson()).toList(),
    };
  }

  // ================================
  // 저장된 데이터를 TodoItem으로 복원
  // ================================
  factory TodoItem.fromJson(Map<String, dynamic> json) {
    final dynamic rawSubTasks = json['subTasks'];

    final List<SubTask> loadedSubTasks = rawSubTasks is List
        ? rawSubTasks
              .whereType<Map>()
              .map((item) => SubTask.fromJson(Map<String, dynamic>.from(item)))
              .toList()
        : [];

    return TodoItem(
      title: json['title'] as String? ?? '',

      isCompleted: json['isCompleted'] as bool? ?? false,

      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),

      category: todoCategoryFromString(json['category'] as String?),

      subTasks: loadedSubTasks,
    );
  }
}

// ================================
// 할 일 목록에서 자주 쓰는 계산
// ================================
extension TodoListX on Iterable<TodoItem> {
  /// [date] 와 같은 날의 할 일
  List<TodoItem> onDate(DateTime date) {
    return where((todo) => DateUtils.isSameDay(todo.date, date)).toList();
  }

  int get totalCount => fold(0, (sum, todo) => sum + todo.totalCount);

  int get completedCount => fold(0, (sum, todo) => sum + todo.completedCount);
}
