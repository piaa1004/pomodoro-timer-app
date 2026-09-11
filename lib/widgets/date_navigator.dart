import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/date_format.dart';

/// 이전 날 · 날짜(누르면 달력) · 다음 날을 담은 알약 모양 버튼.
/// 할 일 화면과 공부 현황 화면의 제목 오른쪽에 둔다.
class DateNavigator extends StatelessWidget {
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateChanged;

  const DateNavigator({
    super.key,
    required this.selectedDate,
    required this.onDateChanged,
  });

  Future<void> _pickDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      onDateChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;

    Widget arrow(IconData icon, String tooltip, int days) {
      return IconButton(
        tooltip: tooltip,
        onPressed: () =>
            onDateChanged(DateUtils.addDaysToDate(selectedDate, days)),
        icon: Icon(icon, size: 18, color: colors.textMuted),
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
        padding: EdgeInsets.zero,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.border),
        boxShadow: Theme.of(context).brightness == Brightness.dark
            ? null
            : AppShadows.card,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          arrow(Icons.chevron_left, '이전 날', -1),
          Tooltip(
            message: '달력에서 날짜 고르기',
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => _pickDate(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                child: Text(
                  formatMonthDayWeekday(selectedDate),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colors.text,
                    fontFeatures: tabularFigures,
                  ),
                ),
              ),
            ),
          ),
          arrow(Icons.chevron_right, '다음 날', 1),
        ],
      ),
    );
  }
}
