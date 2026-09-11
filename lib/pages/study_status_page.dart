import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../models/todo_category.dart';
import '../models/todo_item.dart';
import '../theme/app_theme.dart';
import '../utils/date_format.dart';
import '../widgets/date_navigator.dart';
import '../widgets/progress_bar.dart';

class StudyStatusPage extends StatefulWidget {
  final List<TodoItem> todos;

  final Map<String, int> studySecondsByDate;

  final Map<String, int> completedSetsByDate;

  const StudyStatusPage({
    super.key,
    required this.todos,
    required this.studySecondsByDate,
    required this.completedSetsByDate,
  });

  @override
  State<StudyStatusPage> createState() => _StudyStatusPageState();
}

class _StudyStatusPageState extends State<StudyStatusPage> {
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());

  List<TodoItem> get _selectedTodos => widget.todos.onDate(_selectedDate);

  bool get _isToday => DateUtils.isSameDay(_selectedDate, DateTime.now());

  void _changeDate(DateTime date) {
    setState(() {
      _selectedDate = DateUtils.dateOnly(date);
    });
  }

  int get _studySeconds =>
      widget.studySecondsByDate[dateKey(_selectedDate)] ?? 0;

  int get _completedSets =>
      widget.completedSetsByDate[dateKey(_selectedDate)] ?? 0;

  /// 0 인 단위는 적지 않고, 1시간이 넘으면 초는 뺀다.
  /// 예: 1시간 15분 · 1시간 · 15분 3초 · 15분 · 3초
  String _formatStudyTime(int seconds) {
    final int hours = seconds ~/ 3600;
    final int minutes = (seconds % 3600) ~/ 60;
    final int remainSeconds = seconds % 60;

    if (hours > 0) {
      return minutes > 0 ? '$hours시간 $minutes분' : '$hours시간';
    }

    if (minutes > 0) {
      return remainSeconds > 0 ? '$minutes분 $remainSeconds초' : '$minutes분';
    }

    return '$remainSeconds초';
  }

  List<TodoItem> _todosOf(TodoCategory category) =>
      _selectedTodos.where((todo) => todo.category == category).toList();

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;
    final List<TodoItem> selectedTodos = _selectedTodos;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '공부 현황',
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
                  DateNavigator(
                    selectedDate: _selectedDate,
                    onDateChanged: _changeDate,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildStudyTimeCard(),
              const SizedBox(height: 16),
              _buildCompletionCard(colors, selectedTodos),
              if (selectedTodos.isNotEmpty) ...[
                const SizedBox(height: 16),
                _buildCategoryCard(colors),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// 총 공부 시간: 앱 기본색(인디고) 그라데이션 카드
  Widget _buildStudyTimeCard() {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF312E81), Color(0xFF3730A3)]
              : const [Color(0xFF4F46E5), Color(0xFF6366F1)],
        ),
        boxShadow: isDark ? null : AppShadows.glow(const Color(0xFF4F46E5)),
      ),
      child: Stack(
        children: [
          // 오른쪽 위 은은한 빛
          Positioned(
            right: -24,
            top: -24,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                width: 128,
                height: 128,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.schedule,
                      size: 15,
                      color: Color(0xFFE0E7FF),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _isToday
                          ? '오늘 총 공부 시간'
                          : '${formatMonthDay(_selectedDate)} 총 공부 시간',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFE0E7FF),
                      ),
                    ),
                    const Spacer(),
                    if (_completedSets > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '뽀모도로 $_completedSets세트',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  _formatStudyTime(_studySeconds),
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: Colors.white,
                    fontFeatures: tabularFigures,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '뽀모도로 집중 시간이 실제로 진행된 시간만 기록됩니다.',
                  style: TextStyle(fontSize: 12, color: Color(0xFFC7D2FE)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletionCard(AppColors colors, List<TodoItem> todos) {
    final int total = todos.totalCount;
    final int completed = todos.completedCount;
    final double progress = total == 0 ? 0 : completed / total;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                '할 일 완료율',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: colors.textStrong,
                ),
              ),
              const Spacer(),
              Text(
                '${(progress * 100).round()}%',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: colors.brand,
                  fontFeatures: tabularFigures,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildCountTile(colors, '전체', total),
              const SizedBox(width: 10),
              _buildCountTile(colors, '완료', completed, highlight: true),
              const SizedBox(width: 10),
              _buildCountTile(colors, '남음', total - completed),
            ],
          ),
          const SizedBox(height: 16),
          ProgressBar(value: progress),
        ],
      ),
    );
  }

  Widget _buildCountTile(
    AppColors colors,
    String title,
    int count, {
    bool highlight = false,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: highlight ? colors.brandSoft : colors.tile,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: highlight ? colors.brand : colors.textStrong,
                fontFeatures: tabularFigures,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: highlight ? colors.brand : colors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryCard(AppColors colors) {
    final List<TodoCategory> categories = TodoCategory.values
        .where((category) => _todosOf(category).isNotEmpty)
        .toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '색상별 완료율',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: colors.textStrong,
            ),
          ),
          const SizedBox(height: 16),
          for (int i = 0; i < categories.length; i++) ...[
            if (i > 0) const SizedBox(height: 16),
            _buildCategoryRow(colors, categories[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildCategoryRow(AppColors colors, TodoCategory category) {
    final List<TodoItem> todos = _todosOf(category);
    final int total = todos.totalCount;
    final int completed = todos.completedCount;
    final double progress = total == 0 ? 0 : completed / total;
    final Color color = getTodoCategoryColor(category);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            // 색만으로 구분하지 않도록 이름도 적는다.
            Text(
              getTodoCategoryName(category),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: colors.text,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '($completed/$total)',
              style: TextStyle(
                fontSize: 12,
                color: colors.textMuted,
                fontFeatures: tabularFigures,
              ),
            ),
            const Spacer(),
            Text(
              '${(progress * 100).round()}%',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: colors.textStrong,
                fontFeatures: tabularFigures,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ProgressBar(value: progress, color: color),
      ],
    );
  }
}
