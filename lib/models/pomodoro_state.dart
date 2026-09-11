/// 뽀모도로 타이머의 상태.
///
/// 화면(TimerPage)과 떨어져 있어서 저장 · 복원 · 테스트를 따로 할 수 있다.
/// 값은 바꾸지 않고, 동작마다 새 상태를 돌려준다.
///
/// 실행 중에는 이번 단계가 끝나는 시각([endsAt])을 기억하고,
/// 남은 시간은 [advance] 를 부를 때마다 "끝 시각 − 지금"으로 다시 계산한다.
/// 그래서 앱이 백그라운드에 있었거나 화면이 느려 틱을 놓쳐도 실제 시간과 어긋나지 않는다.
class PomodoroState {
  /// 집중 시간: 25분
  static const int focusSeconds = 25 * 60;

  /// 짧은 휴식: 5분
  static const int breakSeconds = 5 * 60;

  /// 집중을 이만큼 마치면 1세트
  static const int focusesPerSet = 4;

  /// true = 집중 시간, false = 휴식 시간
  final bool isFocus;

  /// 이번 단계의 남은 시간(초). 실행 중이면 마지막으로 [advance] 한 때의 값이다.
  final int remainingSeconds;

  /// 이번 세트에서 끝까지 마친 집중 횟수 (0 ~ [focusesPerSet])
  final int completedFocusCount;

  /// 집중을 [focusesPerSet]번 마쳐 세트가 끝났는지
  final bool isSetCompleted;

  /// 실행 중일 때 이번 단계가 끝나는 시각. 멈춰 있으면 null.
  final DateTime? endsAt;

  const PomodoroState({
    this.isFocus = true,
    this.remainingSeconds = focusSeconds,
    this.completedFocusCount = 0,
    this.isSetCompleted = false,
    this.endsAt,
  });

  bool get isRunning => endsAt != null;

  int get phaseSeconds => isFocus ? focusSeconds : breakSeconds;

  /// 이번 단계 진행률 (0.0 ~ 1.0)
  double get progress {
    if (isSetCompleted) {
      return 1.0;
    }

    return (1 - remainingSeconds / phaseSeconds).clamp(0.0, 1.0);
  }

  // ================================
  // 시간 흐름 반영
  // ================================

  /// [now] 까지 흐른 시간을 반영한다.
  ///
  /// 이번 단계가 끝났으면 다음 단계로 넘기고 멈춘다(다음 단계는 사용자가 시작한다).
  /// 집중 시간에 흐른 초는 [PomodoroAdvance.focusSecondsElapsed] 로 알려 준다.
  PomodoroAdvance advance(DateTime now) {
    final DateTime? end = endsAt;

    if (end == null) {
      return PomodoroAdvance(this);
    }

    // 남은 밀리초를 초로 올림한다. 1ms 라도 남았으면 1초로 보여 준다.
    final int leftMilliseconds = end.difference(now).inMilliseconds;
    final int leftSeconds = leftMilliseconds <= 0
        ? 0
        : ((leftMilliseconds + 999) ~/ 1000).clamp(0, remainingSeconds);

    if (leftSeconds == remainingSeconds) {
      return PomodoroAdvance(this);
    }

    final int elapsed = remainingSeconds - leftSeconds;
    final int focusElapsed = isFocus ? elapsed : 0;

    if (leftSeconds > 0) {
      return PomodoroAdvance(
        _copy(remainingSeconds: leftSeconds, endsAt: end),
        focusSecondsElapsed: focusElapsed,
      );
    }

    final PomodoroState next = _finishPhase();

    return PomodoroAdvance(
      next,
      focusSecondsElapsed: focusElapsed,
      setCompleted: next.isSetCompleted,
    );
  }

  PomodoroState _finishPhase() {
    // 휴식이 끝나면 다시 집중 시간
    if (!isFocus) {
      return PomodoroState(completedFocusCount: completedFocusCount);
    }

    final int count = completedFocusCount + 1;

    // 마지막 집중을 끝냈으면 세트 완료
    if (count >= focusesPerSet) {
      return const PomodoroState(
        remainingSeconds: 0,
        completedFocusCount: focusesPerSet,
        isSetCompleted: true,
      );
    }

    return PomodoroState(
      isFocus: false,
      remainingSeconds: breakSeconds,
      completedFocusCount: count,
    );
  }

  // ================================
  // 사용자 동작
  //
  // 실행 중에 부를 때는 먼저 advance 로 흐른 시간을 반영해야
  // 그 사이의 공부 시간을 잃지 않는다.
  // ================================

  PomodoroState start(DateTime now) {
    if (isRunning || isSetCompleted || remainingSeconds <= 0) {
      return this;
    }

    return _copy(endsAt: now.add(Duration(seconds: remainingSeconds)));
  }

  PomodoroState pause() => _copy();

  /// 지금 단계를 처음 시간으로 되돌리고 멈춘다.
  PomodoroState reset() => _copy(remainingSeconds: phaseSeconds);

  /// 다음 단계로 건너뛴다. 건너뛴 집중 시간은 완료 횟수에 넣지 않는다.
  PomodoroState skip() {
    if (isSetCompleted) {
      return this;
    }

    if (isFocus) {
      return PomodoroState(
        isFocus: false,
        remainingSeconds: breakSeconds,
        completedFocusCount: completedFocusCount,
      );
    }

    return PomodoroState(completedFocusCount: completedFocusCount);
  }

  /// [endsAt] 을 넘기지 않으면 멈춘 상태가 된다.
  PomodoroState _copy({int? remainingSeconds, DateTime? endsAt}) {
    return PomodoroState(
      isFocus: isFocus,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      completedFocusCount: completedFocusCount,
      isSetCompleted: isSetCompleted,
      endsAt: endsAt,
    );
  }

  // ================================
  // 저장 · 복원
  // ================================

  Map<String, dynamic> toJson() {
    return {
      'isFocus': isFocus,
      'remainingSeconds': remainingSeconds,
      'completedFocusCount': completedFocusCount,
      'isSetCompleted': isSetCompleted,
      'endsAtMs': endsAt?.millisecondsSinceEpoch,
    };
  }

  /// 저장된 값이 범위를 벗어나면 맞는 범위로 고쳐서 복원한다.
  factory PomodoroState.fromJson(Map<String, dynamic> json) {
    final bool isFocus = json['isFocus'] as bool? ?? true;
    final bool isSetCompleted = json['isSetCompleted'] as bool? ?? false;
    final int phaseSeconds = isFocus ? focusSeconds : breakSeconds;

    final int remaining =
        (json['remainingSeconds'] as num?)?.toInt() ?? phaseSeconds;
    final int count = (json['completedFocusCount'] as num?)?.toInt() ?? 0;
    final int? endsAtMs = (json['endsAtMs'] as num?)?.toInt();

    if (isSetCompleted) {
      return const PomodoroState(
        remainingSeconds: 0,
        completedFocusCount: focusesPerSet,
        isSetCompleted: true,
      );
    }

    // 세트가 끝나지 않았는데 남은 시간이 0 이하면 시작할 수 없으니 처음 시간으로 둔다.
    final int safeRemaining = remaining <= 0
        ? phaseSeconds
        : remaining.clamp(1, phaseSeconds);

    return PomodoroState(
      isFocus: isFocus,
      remainingSeconds: safeRemaining,
      completedFocusCount: count.clamp(0, focusesPerSet - 1),
      endsAt: endsAtMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(endsAtMs),
    );
  }
}

/// [PomodoroState.advance] 의 결과.
class PomodoroAdvance {
  final PomodoroState state;

  /// 이번에 반영한 시간 가운데 집중 시간으로 흐른 초
  final int focusSecondsElapsed;

  /// 이번에 세트를 마쳤는지
  final bool setCompleted;

  const PomodoroAdvance(
    this.state, {
    this.focusSecondsElapsed = 0,
    this.setCompleted = false,
  });
}
