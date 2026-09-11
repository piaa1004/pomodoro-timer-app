import 'package:flutter/material.dart';

enum TodoCategory { blue, green, yellow, purple, red }

Color getTodoCategoryColor(TodoCategory category) {
  switch (category) {
    case TodoCategory.blue:
      return const Color(0xFF0EA5E9);

    case TodoCategory.green:
      return const Color(0xFF10B981);

    case TodoCategory.yellow:
      return const Color(0xFFF59E0B);

    case TodoCategory.purple:
      return const Color(0xFF8B5CF6);

    case TodoCategory.red:
      return const Color(0xFFF43F5E);
  }
}

String getTodoCategoryName(TodoCategory category) {
  switch (category) {
    case TodoCategory.blue:
      return '파랑';

    case TodoCategory.green:
      return '초록';

    case TodoCategory.yellow:
      return '노랑';

    case TodoCategory.purple:
      return '보라';

    case TodoCategory.red:
      return '빨강';
  }
}

// ================================
// 저장된 문자열을 TodoCategory로 복원
// ================================
TodoCategory todoCategoryFromString(String? value) {
  return TodoCategory.values.firstWhere(
    (category) => category.name == value,
    orElse: () => TodoCategory.blue,
  );
}
