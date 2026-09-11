import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

import '../models/pomodoro_state.dart';
import '../theme/app_theme.dart';
import '../widgets/pressable.dart';

class TimerPage extends StatefulWidget {
  /// 앱을 켤 때 저장소에서 복원한 타이머 상태
  final PomodoroState initialState;

  /// 오늘 완료한 세트 수(날짜별로 저장된 값)
  final int completedSetsToday;

  /// 집중 시간이 흐른 만큼(초) 공부 시간에 더한다.
  final ValueChanged<int> onFocusSecondsElapsed;

  /// 세트를 마쳤을 때
  final VoidCallback onSetCompleted;

  /// 타이머 상태와 공부 시간을 저장할 때
  final ValueChanged<PomodoroState> onSave;

  const TimerPage({
    super.key,
    required this.initialState,
    required this.completedSetsToday,
    required this.onFocusSecondsElapsed,
    required this.onSetCompleted,
    required this.onSave,
  });

  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> {
  // 남은 시간은 끝 시각 기준으로 계산하므로, 틱은 화면을 새로 그리는 용도다.
  // 1초보다 짧게 잡아 초가 바뀌는 순간을 놓치지 않게 한다.
  static const Duration _tickInterval = Duration(milliseconds: 200);

  // 실행 중에는 이 간격으로만 저장한다(매초 저장하지 않는다).
  static const Duration _saveInterval = Duration(seconds: 30);

  late PomodoroState _state = widget.initialState;

  Timer? _ticker;

  DateTime _lastSavedAt = clock.now();

  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();

    _lifecycleListener = AppLifecycleListener(
      onStateChange: _onLifecycleChanged,
    );

    // 앱을 끄기 전에 타이머가 돌고 있었다면 이어서 돈다.
    if (_state.isRunning) {
      _startTicker();
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _lifecycleListener.dispose();

    super.dispose();
  }

  // =========================================================
  // 시간 흐름
  // =========================================================

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(_tickInterval, (_) => _tick());
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _tick() {
    if (!mounted) {
      return;
    }

    _catchUp();

    // 이번 단계가 끝나 멈췄으면 바로 저장한다.
    if (!_state.isRunning) {
      _stopTicker();
      _save();
      return;
    }

    if (clock.now().difference(_lastSavedAt) >= _saveInterval) {
      _save();
    }
  }

  /// 지금 시각까지 흐른 시간을 상태와 공부 시간에 반영한다.
  void _catchUp() {
    final PomodoroAdvance result = _state.advance(clock.now());

    if (result.focusSecondsElapsed > 0) {
      widget.onFocusSecondsElapsed(result.focusSecondsElapsed);
    }

    if (result.setCompleted) {
      widget.onSetCompleted();
    }

    if (!identical(result.state, _state)) {
      setState(() {
        _state = result.state;
      });
    }
  }

  void _save() {
    _lastSavedAt = clock.now();
    widget.onSave(_state);
  }

  /// 앱이 화면에서 사라질 때 저장하고, 돌아오면 흐른 시간을 바로 반영한다.
  void _onLifecycleChanged(AppLifecycleState lifecycleState) {
    switch (lifecycleState) {
      case AppLifecycleState.resumed:
        if (_state.isRunning) {
          _tick();
        }
      case AppLifecycleState.hidden ||
          AppLifecycleState.paused ||
          AppLifecycleState.detached:
        _catchUp();
        _save();
      case AppLifecycleState.inactive:
        break;
    }
  }

  // =========================================================
  // 사용자 동작
  // =========================================================

  /// 흐른 시간을 먼저 반영한 뒤 상태를 바꾸고 저장한다.
  void _change(PomodoroState Function(PomodoroState state) change) {
    _catchUp();

    setState(() {
      _state = change(_state);
    });

    if (_state.isRunning) {
      _startTicker();
    } else {
      _stopTicker();
    }

    _save();
  }

  void _startTimer() => _change((state) => state.start(clock.now()));

  void _pauseTimer() => _change((state) => state.pause());

  void _resetTimer() => _change((state) => state.reset());

  // 건너뛰기는 "완료"로 계산하지 않는다.
  void _skipPhase() => _change((state) => state.skip());

  void _startNewSet() => _change((_) => const PomodoroState());

  // =========================================================
  // 시간을 25:00 형태로 변환
  // =========================================================

  String _formatTime(int seconds) {
    final String minuteText = (seconds ~/ 60).toString().padLeft(2, '0');
    final String secondText = (seconds % 60).toString().padLeft(2, '0');

    return '$minuteText:$secondText';
  }

  // =========================================================
  // 화면
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        // 내용이 화면보다 짧으면 위아래 가운데에 두고, 길면 스크롤한다.
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 32,
                ),
                child: Center(
                  child: _state.isSetCompleted
                      ? _buildSetCompletedScreen()
                      : _buildTimerScreen(),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // =========================================================
  // 일반 타이머 화면
  // =========================================================

  Widget _buildTimerScreen() {
    final AppColors colors = context.appColors;

    final bool isFocus = _state.isFocus;
    final bool isRunning = _state.isRunning;
    final bool hasStarted = _state.remainingSeconds < _state.phaseSeconds;

    final String playLabel = isRunning
        ? '일시정지'
        : hasStarted
        ? '이어서'
        : '시작';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          isFocus ? 'FOCUS TIMER' : 'BREAK TIME',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.6,
            color: colors.textMuted,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          isFocus ? '25분 동안 한 가지 일에 집중해보세요.' : '5분 동안 잠시 쉬어가세요.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: colors.text,
          ),
        ),

        const SizedBox(height: 20),

        _buildRing(colors, isFocus: isFocus, isRunning: isRunning),

        const SizedBox(height: 20),

        // =====================================================
        // 초기화 · 시작/일시정지 · 다음 단계
        // =====================================================
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildRoundButton(
              colors,
              icon: Icons.replay,
              tooltip: '초기화',
              onPressed: _resetTimer,
            ),
            const SizedBox(width: 24),
            Tooltip(
              message: playLabel,
              child: Pressable(
                scale: 0.95,
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: AppShadows.glow(colors.brandButton),
                  ),
                  child: Material(
                    color: colors.brandButton,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: isRunning ? _pauseTimer : _startTimer,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        transitionBuilder: (child, animation) =>
                            ScaleTransition(scale: animation, child: child),
                        child: Icon(
                          isRunning
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          key: ValueKey(isRunning),
                          size: 34,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 24),
            _buildRoundButton(
              colors,
              icon: Icons.skip_next_rounded,
              tooltip: '다음 단계',
              onPressed: _skipPhase,
            ),
          ],
        ),

        const SizedBox(height: 28),

        _buildSetCard(colors),
      ],
    );
  }

  /// 원형 진행 표시와 가운데 시간
  Widget _buildRing(
    AppColors colors, {
    required bool isFocus,
    required bool isRunning,
  }) {
    final bool hasStarted = _state.remainingSeconds < _state.phaseSeconds;

    // 상태 배지: 진행 중 / 일시정지 / 시작 전
    final (String label, Color background, Color foreground) = isRunning
        ? isFocus
              ? ('집중 중', colors.brandSoft, colors.brand)
              : ('휴식 중', colors.successSoft, colors.success)
        : hasStarted
        ? ('일시정지', colors.warningSoft, colors.warning)
        : ('시작 전', colors.tile, colors.textMuted);

    return SizedBox(
      width: 260,
      height: 260,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 돌고 있을 때만 은은한 빛
          AnimatedOpacity(
            opacity: isRunning ? 1 : 0,
            duration: const Duration(milliseconds: 400),
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: colors.brandButton.withValues(alpha: 0.10),
                    blurRadius: 60,
                    spreadRadius: 10,
                  ),
                ],
              ),
            ),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(end: _state.progress),
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
            builder: (context, progress, _) => CustomPaint(
              size: const Size(260, 260),
              painter: _RingPainter(
                progress: progress,
                trackColor: colors.track,
                colors: isFocus
                    ? const [Color(0xFF6366F1), Color(0xFF4F46E5)]
                    : const [Color(0xFF34D399), Color(0xFF059669)],
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: foreground,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _formatTime(_state.remainingSeconds),
                // 숫자 폭을 고정해 초가 바뀌어도 글자가 흔들리지 않는다.
                style: TextStyle(
                  fontSize: 54,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                  color: colors.textStrong,
                  fontFeatures: tabularFigures,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isFocus ? '목표 25분' : '휴식 5분',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: colors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoundButton(
    AppColors colors, {
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: Pressable(
        scale: 0.9,
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: Theme.of(context).brightness == Brightness.dark
                ? null
                : AppShadows.card,
          ),
          child: Material(
            color: colors.card,
            shape: CircleBorder(side: BorderSide(color: colors.border)),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPressed,
              child: Icon(icon, size: 22, color: colors.textMuted),
            ),
          ),
        ),
      ),
    );
  }

  /// 뽀모도로 세트 진행 카드
  Widget _buildSetCard(AppColors colors) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 폭이 좁으면 "오늘 N세트 완료"는 다음 줄로 내린다.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 6,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '뽀모도로 세트',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: colors.textStrong,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.tile,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: colors.border),
                    ),
                    child: Text(
                      '${_state.completedFocusCount} / '
                      '${PomodoroState.focusesPerSet}회',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colors.text,
                        fontFeatures: tabularFigures,
                      ),
                    ),
                  ),
                ],
              ),
              // 오늘 완료한 세트가 있을 때만 표시
              if (widget.completedSetsToday > 0)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.local_fire_department_rounded,
                      size: 16,
                      color: colors.brand,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '오늘 ${widget.completedSetsToday}세트 완료',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.brand,
                      ),
                    ),
                  ],
                ),
            ],
          ),

          const SizedBox(height: 14),

          // 집중 횟수 막대 4칸
          Row(
            children: List.generate(PomodoroState.focusesPerSet, (index) {
              final bool isCompleted = index < _state.completedFocusCount;

              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  height: 8,
                  margin: EdgeInsets.only(
                    right: index == PomodoroState.focusesPerSet - 1 ? 0 : 10,
                  ),
                  decoration: BoxDecoration(
                    color: isCompleted ? colors.brandButton : colors.track,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              );
            }),
          ),

          const SizedBox(height: 14),

          Text(
            '집중 4회를 마치면 1세트가 끝나요.\n'
            '세트를 마친 뒤에는 10~30분 푹 쉬어 주세요.',
            style: TextStyle(
              fontSize: 12,
              color: colors.textMuted,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // 1세트 완료 화면
  // =========================================================

  Widget _buildSetCompletedScreen() {
    final AppColors colors = context.appColors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            color: colors.brandSoft,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.celebration_rounded, size: 48, color: colors.brand),
        ),

        const SizedBox(height: 20),

        Text(
          '1세트 완료!',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: colors.textStrong,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          '25분 집중을 4회 완료했어요.',
          style: TextStyle(fontSize: 15, color: colors.text),
        ),

        const SizedBox(height: 24),

        // 모두 채운 집중 횟수 막대
        Row(
          children: List.generate(PomodoroState.focusesPerSet, (index) {
            return Expanded(
              child: Container(
                height: 8,
                margin: EdgeInsets.only(
                  right: index == PomodoroState.focusesPerSet - 1 ? 0 : 10,
                ),
                decoration: BoxDecoration(
                  color: colors.brandButton,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            );
          }),
        ),

        const SizedBox(height: 24),

        // =====================================================
        // 긴 휴식 안내
        // =====================================================
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: colors.successSoft,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              Icon(Icons.self_improvement, size: 40, color: colors.success),
              const SizedBox(height: 10),
              Text(
                '지금은 긴 휴식 시간이에요',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: colors.textStrong,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '10~30분 정도 충분히 쉬어주세요.\n'
                '잠시 일어나 스트레칭을 하거나 물 한 잔을 마셔도 좋아요.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: colors.text, height: 1.5),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        Text(
          '오늘 완료한 세트: ${widget.completedSetsToday}세트',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: colors.brand,
          ),
        ),

        const SizedBox(height: 24),

        // =====================================================
        // 새 세트 시작
        // =====================================================
        SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton.icon(
            onPressed: _startNewSet,
            style: FilledButton.styleFrom(
              backgroundColor: colors.brandButton,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              textStyle: const TextStyle(
                fontFamily: 'Pretendard',
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            icon: const Icon(Icons.restart_alt),
            label: const Text('새 세트 시작'),
          ),
        ),

        const SizedBox(height: 12),
      ],
    );
  }
}

/// 원형 타이머의 빈 고리와 진행 호
class _RingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final List<Color> colors;

  const _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.colors,
  });

  static const double _strokeWidth = 10;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final double radius = (size.shortestSide - _strokeWidth) / 2 - 8;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth
        ..color = trackColor,
    );

    if (progress <= 0) {
      return;
    }

    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.colors != colors;
  }
}
