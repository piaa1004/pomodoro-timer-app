import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pomodoro/main.dart';
import 'package:pomodoro/models/pomodoro_state.dart';
import 'package:pomodoro/utils/date_format.dart';

Future<SharedPreferences> pumpApp(
  WidgetTester tester, {
  Map<String, Object> saved = const {},
}) async {
  // 폰 크기 화면으로 맞춘다.
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  // 따로 넘기지 않으면 저장된 값이 없는 첫 실행 상태로 시작한다.
  SharedPreferences.setMockInitialValues(saved);
  final SharedPreferences preferences = await SharedPreferences.getInstance();

  await tester.pumpWidget(MyApp(preferences: preferences));
  await tester.pumpAndSettle();

  return preferences;
}

Map<String, dynamic> readJson(SharedPreferences preferences, String key) {
  return jsonDecode(preferences.getString(key)!) as Map<String, dynamic>;
}

void main() {
  testWidgets('첫 실행에는 예시 할 일 3개가 보인다', (WidgetTester tester) async {
    await pumpApp(tester);

    expect(find.text('오늘 할 일'), findsOneWidget);
    expect(find.text('운동하기'), findsOneWidget);
    expect(find.text('모바일 공부하기'), findsOneWidget);
    expect(find.text('프로젝트 복습하기'), findsOneWidget);

    // 대표 할 일 3개 + 하위 할 일 6개 = 9건, 완료 0건
    expect(find.textContaining('0 / 9'), findsOneWidget);
  });

  testWidgets('대표 할 일을 체크하면 하위 할 일도 함께 완료된다', (WidgetTester tester) async {
    await pumpApp(tester);

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();

    // 대표 할 일 1건 + 하위 할 일 2건
    expect(find.textContaining('3 / 9'), findsOneWidget);
  });

  testWidgets('집중 시간에 타이머가 돈 초만큼 공부 시간이 쌓인다', (WidgetTester tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('타이머'));
    await tester.pumpAndSettle();
    expect(find.text('25:00'), findsOneWidget);

    await tester.tap(find.byTooltip('시작'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('24:57'), findsOneWidget);

    // 일시정지하면 더 줄지 않는다.
    await tester.tap(find.byTooltip('일시정지'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('24:57'), findsOneWidget);

    await tester.tap(find.text('공부 현황'));
    await tester.pumpAndSettle();
    expect(find.text('3초'), findsOneWidget);
  });

  testWidgets('일시정지하면 타이머 상태와 공부 시간을 저장한다', (WidgetTester tester) async {
    final SharedPreferences preferences = await pumpApp(tester);

    await tester.tap(find.text('타이머'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('시작'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.byTooltip('일시정지'));
    await tester.pump();

    final String today = dateKey(clock.now());

    expect(readJson(preferences, 'studySecondsByDate')[today], 5);
    expect(
      readJson(preferences, 'pomodoroTimer')['remainingSeconds'],
      PomodoroState.focusSeconds - 5,
    );
  });

  testWidgets('앱이 꺼져 있던 동안 끝난 세트를 오늘 날짜로 저장한다', (WidgetTester tester) async {
    // 마지막 집중 시간이 60초 남은 채로 돌던 중에 앱이 꺼졌고, 그 뒤로 2분이 지났다.
    final PomodoroState running = const PomodoroState(
      remainingSeconds: 60,
      completedFocusCount: PomodoroState.focusesPerSet - 1,
    ).start(clock.now().subtract(const Duration(minutes: 2)));

    final SharedPreferences preferences = await pumpApp(
      tester,
      saved: {'pomodoroTimer': jsonEncode(running.toJson())},
    );

    final String today = dateKey(clock.now());

    expect(readJson(preferences, 'completedSetsByDate')[today], 1);
    expect(readJson(preferences, 'studySecondsByDate')[today], 60);

    await tester.tap(find.text('타이머'));
    await tester.pumpAndSettle();
    expect(find.text('1세트 완료!'), findsOneWidget);
    expect(find.text('오늘 완료한 세트: 1세트'), findsOneWidget);
  });
}
