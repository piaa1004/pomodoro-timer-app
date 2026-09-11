import 'package:flutter/material.dart';

import '../models/sub_task.dart';
import '../models/todo_category.dart';
import '../models/todo_item.dart';
import '../theme/app_theme.dart';
import '../utils/date_format.dart';
import '../widgets/color_palette.dart';
import '../widgets/date_navigator.dart';
import '../widgets/pressable.dart';
import '../widgets/progress_bar.dart';
import '../widgets/todo_card.dart';

class HomePage extends StatefulWidget {
  final List<TodoItem> todos;
  final VoidCallback onTodosChanged;

  const HomePage({
    super.key,
    required this.todos,
    required this.onTodosChanged,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _controller = TextEditingController();

  final GlobalKey _colorButtonKey = GlobalKey();

  bool _isInputFocused = false;

  OverlayEntry? _colorOverlay;

  TodoCategory _selectedCategory = TodoCategory.blue;

  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());

  List<TodoItem> get _todos => widget.todos;

  // 선택한 날짜의 할 일만 가져오기
  List<TodoItem> get _selectedTodos => _todos.onDate(_selectedDate);

  bool get _isToday => DateUtils.isSameDay(_selectedDate, DateTime.now());

  void _changeDate(DateTime date) {
    setState(() {
      _selectedDate = DateUtils.dateOnly(date);
    });
  }

  void _notifyChanged() {
    widget.onTodosChanged();
  }

  // ================================
  // 할 일 바꾸기
  // ================================

  void _addTodo() {
    final String input = _controller.text.trim();

    if (input.isEmpty) {
      return;
    }

    setState(() {
      _todos.add(
        TodoItem(
          title: input,
          // 현재 선택한 날짜로 저장
          date: _selectedDate,
          category: _selectedCategory,
        ),
      );
    });

    _notifyChanged();

    _controller.clear();

    FocusScope.of(context).unfocus();
  }

  void _toggleTodo(TodoItem todo) {
    setState(() {
      final bool newValue = !todo.isCompleted;

      todo.isCompleted = newValue;

      for (final SubTask subTask in todo.subTasks) {
        subTask.isCompleted = newValue;
      }
    });

    _notifyChanged();
  }

  void _toggleSubTask(TodoItem todo, int subTaskIndex) {
    setState(() {
      final SubTask subTask = todo.subTasks[subTaskIndex];

      subTask.isCompleted = !subTask.isCompleted;

      todo.isCompleted = todo.subTasks.every((item) => item.isCompleted);
    });

    _notifyChanged();
  }

  void _deleteTodo(TodoItem todo) {
    final int index = _todos.indexOf(todo);

    setState(() {
      _todos.remove(todo);
    });

    _notifyChanged();

    // 실수로 지웠을 때 바로 되돌릴 수 있게 한다.
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('삭제함 · ${todo.title}'),
        action: SnackBarAction(
          label: '되돌리기',
          onPressed: () {
            if (!mounted) {
              return;
            }

            setState(() {
              _todos.insert(index.clamp(0, _todos.length), todo);
            });

            _notifyChanged();
          },
        ),
      ),
    );
  }

  void _deleteSubTask(TodoItem todo, int subTaskIndex) {
    setState(() {
      todo.subTasks.removeAt(subTaskIndex);

      if (todo.subTasks.isEmpty) {
        todo.isCompleted = false;
        return;
      }

      todo.isCompleted = todo.subTasks.every((item) => item.isCompleted);
    });

    _notifyChanged();
  }

  Future<void> _addSubTask(TodoItem todo) async {
    String subTaskInput = '';

    final String? result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('${todo.title}의 하위 할 일'),
          content: TextField(
            autofocus: true,
            decoration: const InputDecoration(
              labelText: '하위 할 일을 입력하세요',
              hintText: '예: Flutter 복습',
              border: OutlineInputBorder(),
            ),
            onChanged: (value) {
              subTaskInput = value;
            },
            onSubmitted: (value) {
              final String text = value.trim();

              if (text.isEmpty) {
                return;
              }

              Navigator.of(dialogContext).pop(text);
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('취소'),
            ),
            ElevatedButton(
              onPressed: () {
                final String text = subTaskInput.trim();

                if (text.isEmpty) {
                  return;
                }

                Navigator.of(dialogContext).pop(text);
              },
              child: const Text('추가'),
            ),
          ],
        );
      },
    );

    // 다이얼로그가 닫히는 애니메이션과
    // Overlay 정리가 끝난 뒤 목록을 갱신한다.
    await Future<void>.delayed(const Duration(milliseconds: 300));

    if (!mounted) {
      return;
    }

    if (result == null || result.isEmpty) {
      return;
    }

    setState(() {
      todo.subTasks.add(SubTask(title: result));

      todo.isCompleted = false;
    });

    _notifyChanged();
  }

  // ================================
  // 색상 고르기
  // ================================

  void _showColorPopup() {
    _hideColorPopup();

    final BuildContext? buttonContext = _colorButtonKey.currentContext;

    if (buttonContext == null) {
      return;
    }

    final RenderBox buttonBox = buttonContext.findRenderObject() as RenderBox;
    final Offset buttonPosition = buttonBox.localToGlobal(Offset.zero);
    final Size buttonSize = buttonBox.size;

    _colorOverlay = OverlayEntry(
      builder: (overlayContext) {
        return Stack(
          children: [
            // 바깥을 누르면 닫힌다. 화면은 어둡게 하지 않는다.
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _hideColorPopup,
              ),
            ),

            // 색상 버튼 바로 아래, 버튼 왼쪽 끝에 맞춘다.
            Positioned(
              top: buttonPosition.dy + buttonSize.height + 10,
              left: buttonPosition.dx - 8,
              child: ColorPalette(
                selected: _selectedCategory,
                onSelected: (category) {
                  setState(() {
                    _selectedCategory = category;
                  });

                  _hideColorPopup();
                },
              ),
            ),
          ],
        );
      },
    );

    Overlay.of(context).insert(_colorOverlay!);
  }

  void _hideColorPopup() {
    _colorOverlay?.remove();
    _colorOverlay = null;
  }

  @override
  void dispose() {
    _hideColorPopup();
    _controller.dispose();
    super.dispose();
  }

  // ================================
  // 화면
  // ================================

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;
    final List<TodoItem> selectedTodos = _selectedTodos;

    return Scaffold(
      body: SafeArea(
        // 머리 · 입력창 · 달성률도 목록과 함께 스크롤한다.
        // 가로 화면처럼 높이가 낮아도 목록이 좁은 칸에 갇히지 않는다.
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(colors),
                    const SizedBox(height: 16),
                    _buildInputBar(colors),
                    const SizedBox(height: 16),
                    _buildProgressCard(colors, selectedTodos),
                  ],
                ),
              ),
            ),
            if (selectedTodos.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  child: Center(
                    child: Text(
                      _isToday
                          ? '오늘 등록된 할 일이 없습니다.'
                          : '${formatMonthDay(_selectedDate)}에 등록된 할 일이 없습니다.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: colors.textMuted),
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                sliver: SliverList.builder(
                  itemCount: selectedTodos.length,
                  itemBuilder: (context, index) {
                    final TodoItem todo = selectedTodos[index];

                    return TodoCard(
                      key: ObjectKey(todo),
                      todo: todo,
                      onToggleTodo: () => _toggleTodo(todo),
                      onDeleteTodo: () => _deleteTodo(todo),
                      onAddSubTask: () => _addSubTask(todo),
                      onToggleSubTask: (subTaskIndex) =>
                          _toggleSubTask(todo, subTaskIndex),
                      onDeleteSubTask: (subTaskIndex) =>
                          _deleteSubTask(todo, subTaskIndex),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(AppColors colors) {
    return Row(
      children: [
        Expanded(
          child: Text(
            _isToday ? '오늘 할 일' : '할 일',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: colors.textStrong,
            ),
          ),
        ),
        if (!_isToday)
          TextButton(
            onPressed: () => _changeDate(DateTime.now()),
            style: TextButton.styleFrom(
              foregroundColor: colors.brand,
              visualDensity: VisualDensity.compact,
            ),
            child: const Text('오늘'),
          ),
        DateNavigator(selectedDate: _selectedDate, onDateChanged: _changeDate),
      ],
    );
  }

  /// 색상 버튼 · 입력칸 · 추가 버튼을 한 줄에 둔 입력창
  Widget _buildInputBar(AppColors colors) {
    final BoxDecoration card = cardDecoration(context, radius: 16);

    // 입력 중이면 테두리와 바깥 빛으로 표시한다.
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (hasFocus) {
        setState(() {
          _isInputFocused = hasFocus;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
        decoration: card.copyWith(
          border: Border.all(
            color: _isInputFocused ? colors.brandButton : colors.border,
          ),
          boxShadow: [
            ...?card.boxShadow,
            if (_isInputFocused)
              BoxShadow(
                color: colors.brandButton.withValues(alpha: 0.18),
                spreadRadius: 3,
              ),
          ],
        ),
        child: Row(
          children: [
            Tooltip(
              message: '색상 고르기 · 지금 ${getTodoCategoryName(_selectedCategory)}',
              child: Pressable(
                scale: 0.88,
                child: InkWell(
                  key: _colorButtonKey,
                  customBorder: const CircleBorder(),
                  onTap: _showColorPopup,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.tile,
                      shape: BoxShape.circle,
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: getTodoCategoryColor(_selectedCategory),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _controller,
                onSubmitted: (_) => _addTodo(),
                style: TextStyle(fontSize: 14, color: colors.textStrong),
                decoration: InputDecoration.collapsed(
                  hintText: '새로운 할 일을 입력하세요',
                  hintStyle: TextStyle(fontSize: 14, color: colors.textMuted),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Tooltip(
              message: '할 일 추가',
              child: Pressable(
                scale: 0.88,
                child: Material(
                  color: colors.brandButton,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _addTodo,
                    child: const SizedBox(
                      width: 36,
                      height: 36,
                      child: Icon(Icons.add, size: 20, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressCard(AppColors colors, List<TodoItem> todos) {
    final int total = todos.totalCount;
    final int completed = todos.completedCount;
    final double progress = total == 0 ? 0 : completed / total;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: cardDecoration(context, radius: 16, shadow: AppShadows.card),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                _isToday ? '오늘의 달성률' : '${formatMonthDay(_selectedDate)} 달성률',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.text,
                ),
              ),
              const Spacer(),
              Text(
                '완료 $completed / $total (${(progress * 100).round()}%)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: colors.brand,
                  fontFeatures: tabularFigures,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ProgressBar(value: progress, height: 6),
        ],
      ),
    );
  }
}
