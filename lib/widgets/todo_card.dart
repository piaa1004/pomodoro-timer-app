import 'package:flutter/material.dart';

import '../models/todo_category.dart';
import '../models/todo_item.dart';
import '../theme/app_theme.dart';

class TodoCard extends StatefulWidget {
  final TodoItem todo;

  final VoidCallback onToggleTodo;
  final VoidCallback onDeleteTodo;
  final VoidCallback onAddSubTask;

  final ValueChanged<int> onToggleSubTask;
  final ValueChanged<int> onDeleteSubTask;

  const TodoCard({
    super.key,
    required this.todo,
    required this.onToggleTodo,
    required this.onDeleteTodo,
    required this.onAddSubTask,
    required this.onToggleSubTask,
    required this.onDeleteSubTask,
  });

  @override
  State<TodoCard> createState() => _TodoCardState();
}

class _TodoCardState extends State<TodoCard> {
  bool _isExpanded = false;

  TodoItem get _todo => widget.todo;

  void _toggleExpanded() {
    setState(() {
      _isExpanded = !_isExpanded;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;
    final Color categoryColor = getTodoCategoryColor(_todo.category);

    final int completedSubTaskCount = _todo.subTasks
        .where((subTask) => subTask.isCompleted)
        .length;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      decoration: cardDecoration(context, radius: 16, shadow: AppShadows.card),
      // 누를 때 물결이 카드 둥근 모서리 안에만 그려지게 한다.
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            Column(
              children: [
                _buildHeader(colors, completedSubTaskCount),
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  alignment: Alignment.topCenter,
                  child: _isExpanded
                      ? _buildSubTasks(colors)
                      : const SizedBox(width: double.infinity),
                ),
              ],
            ),

            // 왼쪽 색 띠: 분류 색. 색 이름은 읽어 주기용으로 붙인다.
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 4,
              child: Semantics(
                label: '${getTodoCategoryName(_todo.category)} 분류',
                child: ColoredBox(color: categoryColor),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(AppColors colors, int completedSubTaskCount) {
    return InkWell(
      onTap: _toggleExpanded,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
        child: Row(
          children: [
            Checkbox(
              value: _todo.isCompleted,
              onChanged: (_) => widget.onToggleTodo(),
            ),
            const SizedBox(width: 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _todo.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _todo.isCompleted
                          ? colors.textMuted
                          : colors.textStrong,
                      decoration: _todo.isCompleted
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                  ),
                  if (_todo.subTasks.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      '하위 할 일 $completedSubTaskCount / '
                      '${_todo.subTasks.length}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: colors.textMuted,
                        fontFeatures: tabularFigures,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              tooltip: '할 일 삭제',
              onPressed: widget.onDeleteTodo,
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.delete_outline,
                size: 20,
                color: colors.textMuted,
              ),
            ),
            IconButton(
              tooltip: _isExpanded ? '하위 할 일 접기' : '하위 할 일 펼치기',
              onPressed: _toggleExpanded,
              visualDensity: VisualDensity.compact,
              icon: Icon(
                _isExpanded
                    ? Icons.keyboard_arrow_up
                    : Icons.keyboard_arrow_down,
                size: 22,
                color: colors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubTasks(AppColors colors) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 6, 12, 12),
      decoration: BoxDecoration(
        color: colors.tile,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Column(
        children: [
          ...List.generate(_todo.subTasks.length, (subTaskIndex) {
            final subTask = _todo.subTasks[subTaskIndex];

            return Row(
              children: [
                Checkbox(
                  value: subTask.isCompleted,
                  visualDensity: const VisualDensity(
                    horizontal: -3,
                    vertical: -3,
                  ),
                  onChanged: (_) => widget.onToggleSubTask(subTaskIndex),
                ),
                Expanded(
                  child: Text(
                    subTask.title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: subTask.isCompleted
                          ? colors.textMuted
                          : colors.text,
                      decoration: subTask.isCompleted
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: '하위 할 일 삭제',
                  onPressed: () => widget.onDeleteSubTask(subTaskIndex),
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.close, size: 16, color: colors.textMuted),
                ),
              ],
            );
          }),

          const SizedBox(height: 6),

          // 예전과 같이 버튼을 누르면 입력 창이 뜬다.
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: widget.onAddSubTask,
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.brand,
                side: BorderSide(color: colors.track),
                backgroundColor: colors.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                textStyle: const TextStyle(
                  fontFamily: 'Pretendard',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('하위 할 일 추가'),
            ),
          ),
        ],
      ),
    );
  }
}
