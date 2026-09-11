// 날짜를 문자열로 바꾸는 함수를 한곳에 모은다.
// 날짜 비교와 날짜 이동은 Flutter 의 DateUtils(isSameDay · dateOnly · addDaysToDate)를 쓴다.

/// 날짜별 값을 저장할 때 쓰는 키. 예: 2026-09-11
String dateKey(DateTime date) {
  final String month = date.month.toString().padLeft(2, '0');
  final String day = date.day.toString().padLeft(2, '0');

  return '${date.year}-$month-$day';
}

/// 화면에 보여 줄 날짜. 예: 2026년 9월 11일
String formatKoreanDate(DateTime date) {
  return '${date.year}년 ${date.month}월 ${date.day}일';
}

/// 화면에 보여 줄 월 · 일. 예: 9월 11일
String formatMonthDay(DateTime date) {
  return '${date.month}월 ${date.day}일';
}

const List<String> _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

/// 월 · 일 · 요일. 예: 12월 15일 (화)
String formatMonthDayWeekday(DateTime date) {
  return '${formatMonthDay(date)} (${_weekdays[date.weekday - 1]})';
}
