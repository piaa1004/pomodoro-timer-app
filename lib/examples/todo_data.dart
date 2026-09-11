import '../models/sub_task.dart';
import '../models/todo_category.dart';
import '../models/todo_item.dart';

List<TodoItem> createTodoExamples() {
  final DateTime today = DateTime.now();

  return [
    TodoItem(
      title: '운동하기',
      date: today,
      category: TodoCategory.green,

      subTasks: [
        SubTask(title: '랫풀다운 10회'),
        SubTask(title: '수영 1시간'),
      ],
    ),

    TodoItem(
      title: '모바일 공부하기',
      date: today,
      category: TodoCategory.blue,

      subTasks: [
        SubTask(title: 'Flutter 1회'),
        SubTask(title: 'Dart Part 1'),
      ],
    ),

    TodoItem(
      title: '프로젝트 복습하기',
      date: today,
      category: TodoCategory.purple,

      subTasks: [
        SubTask(title: '오늘 수업 코드 복습'),
        SubTask(title: '모르는 내용 정리'),
      ],
    ),
  ];
}
