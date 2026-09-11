import 'package:flutter/material.dart';

import '../models/todo_category.dart';
import '../theme/app_theme.dart';
import 'pressable.dart';

/// 할 일 색상을 고르는 작은 팔레트.
/// 고른 색은 바깥 고리와 체크로 표시한다.
/// 색 이름은 길게 누르면 뜨는 말풍선과 화면 읽기로 알린다.
class ColorPalette extends StatelessWidget {
  final TodoCategory selected;

  final ValueChanged<TodoCategory> onSelected;

  const ColorPalette({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final BorderRadius radius = BorderRadius.circular(999);

    // 나타날 때 버튼 쪽(왼쪽 위)에서 살짝 커지며 떠오른다.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, -6 * (1 - t)),
          child: Transform.scale(
            scale: 0.94 + 0.06 * t,
            alignment: Alignment.topLeft,
            child: child,
          ),
        ),
      ),
      // 그림자는 바깥에 두어야 잘리지 않는다.
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          // 아래 카드들과 구분되도록 조금 더 진한 그림자
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.14),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        child: Material(
          color: colors.card,
          shape: StadiumBorder(side: BorderSide(color: colors.border)),
          // 색 둘레 빛이 팔레트 가장자리에서 잘리지 않게 자르지 않는다.
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final TodoCategory category in TodoCategory.values)
                  _buildSwatch(category),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSwatch(TodoCategory category) {
    final bool isSelected = category == selected;
    final Color color = getTodoCategoryColor(category);
    final String name = getTodoCategoryName(category);

    return Tooltip(
      message: name,
      child: Semantics(
        button: true,
        selected: isSelected,
        label: '$name 색상',
        excludeSemantics: true,
        child: Pressable(
          scale: 0.88,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => onSelected(category),
            // 색마다 같은 색 빛이 은은하게 번지고,
            // 고른 색은 바깥 고리 + 틈 + 체크에 빛이 조금 더 퍼진다.
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              width: 30,
              height: 30,
              // 누르기 쉽도록 둘레 여백도 눌리는 영역에 넣는다.
              margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? color.withValues(alpha: 0.5)
                      : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: isSelected ? 0.35 : 0.25),
                      blurRadius: isSelected ? 14 : 10,
                    ),
                  ],
                ),
                child: AnimatedScale(
                  scale: isSelected ? 1 : 0,
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutBack,
                  child: const Icon(
                    Icons.check_rounded,
                    size: 13,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
