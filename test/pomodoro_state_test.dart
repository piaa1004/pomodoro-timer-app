import 'package:flutter_test/flutter_test.dart';

import 'package:pomodoro/models/pomodoro_state.dart';

void main() {
  final DateTime t0 = DateTime(2026, 9, 11, 9);

  DateTime at(int seconds, [int milliseconds = 0]) =>
      t0.add(Duration(seconds: seconds, milliseconds: milliseconds));

  group('시간 흐름', () {
    test('남은 시간은 끝 시각 기준으로 계산한다', () {
      final PomodoroState running = const PomodoroState().start(t0);

      final PomodoroAdvance result = running.advance(at(3));

      expect(result.state.remainingSeconds, PomodoroState.focusSeconds - 3);
      expect(result.focusSecondsElapsed, 3);
      expect(result.state.isRunning, isTrue);
    });

    test('1초가 다 지나기 전에는 줄지 않고, 틱을 놓쳐도 한 번에 맞춘다', () {
      final PomodoroState running = const PomodoroState().start(t0);

      expect(running.advance(at(0, 999)).state, same(running));

      // 틱 없이 10분이 지나도 남은 시간과 공부 시간이 실제 시간과 같다.
      final PomodoroAdvance late = running.advance(at(600));
      expect(late.state.remainingSeconds, PomodoroState.focusSeconds - 600);
      expect(late.focusSecondsElapsed, 600);
    });

    test('집중 시간이 끝나면 완료 1회, 휴식으로 넘어가 멈춘다', () {
      final PomodoroState running = const PomodoroState().start(t0);

      final PomodoroAdvance result = running.advance(
        at(PomodoroState.focusSeconds + 30),
      );

      expect(result.focusSecondsElapsed, PomodoroState.focusSeconds);
      expect(result.state.isFocus, isFalse);
      expect(result.state.remainingSeconds, PomodoroState.breakSeconds);
      expect(result.state.completedFocusCount, 1);
      expect(result.state.isRunning, isFalse);
      expect(result.setCompleted, isFalse);
    });

    test('휴식 시간은 공부 시간에 넣지 않는다', () {
      final PomodoroState onBreak = const PomodoroState(
        isFocus: false,
        remainingSeconds: PomodoroState.breakSeconds,
        completedFocusCount: 1,
      ).start(t0);

      final PomodoroAdvance result = onBreak.advance(
        at(PomodoroState.breakSeconds),
      );

      expect(result.focusSecondsElapsed, 0);
      expect(result.state.isFocus, isTrue);
      expect(result.state.completedFocusCount, 1);
    });

    test('마지막 집중을 끝내면 세트 완료', () {
      final PomodoroState running = const PomodoroState(
        remainingSeconds: 10,
        completedFocusCount: PomodoroState.focusesPerSet - 1,
      ).start(t0);

      final PomodoroAdvance result = running.advance(at(10));

      expect(result.setCompleted, isTrue);
      expect(result.state.isSetCompleted, isTrue);
      expect(result.state.completedFocusCount, PomodoroState.focusesPerSet);
      expect(result.state.start(at(11)).isRunning, isFalse);
    });
  });

  group('사용자 동작', () {
    test('일시정지하면 시간이 더 흐르지 않는다', () {
      final PomodoroState paused = const PomodoroState()
          .start(t0)
          .advance(at(5))
          .state
          .pause();

      expect(paused.isRunning, isFalse);
      expect(paused.advance(at(60)).state, same(paused));
      expect(paused.remainingSeconds, PomodoroState.focusSeconds - 5);
    });

    test('다음 단계로 건너뛰면 완료 횟수에 넣지 않는다', () {
      final PomodoroState skipped = const PomodoroState().skip();

      expect(skipped.isFocus, isFalse);
      expect(skipped.completedFocusCount, 0);
      expect(skipped.skip().isFocus, isTrue);
    });

    test('초기화하면 지금 단계의 처음 시간으로 돌아가고 멈춘다', () {
      final PomodoroState reset = const PomodoroState()
          .start(t0)
          .advance(at(90))
          .state
          .reset();

      expect(reset.remainingSeconds, PomodoroState.focusSeconds);
      expect(reset.isRunning, isFalse);
    });
  });

  group('저장 · 복원', () {
    test('실행 중인 상태도 그대로 되살린다', () {
      final PomodoroState running = const PomodoroState(
        isFocus: false,
        remainingSeconds: 120,
        completedFocusCount: 2,
      ).start(t0);

      final PomodoroState restored = PomodoroState.fromJson(running.toJson());

      expect(restored.isFocus, isFalse);
      expect(restored.remainingSeconds, 120);
      expect(restored.completedFocusCount, 2);
      expect(restored.endsAt, running.endsAt);
    });

    test('범위를 벗어난 값은 맞는 범위로 고친다', () {
      final PomodoroState restored = PomodoroState.fromJson({
        'isFocus': true,
        'remainingSeconds': 99999,
        'completedFocusCount': 9,
      });

      expect(restored.remainingSeconds, PomodoroState.focusSeconds);
      expect(restored.completedFocusCount, PomodoroState.focusesPerSet - 1);
      expect(restored.isRunning, isFalse);
    });
  });
}
