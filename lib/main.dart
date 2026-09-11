import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'examples/todo_data.dart';
import 'models/pomodoro_state.dart';
import 'models/todo_item.dart';
import 'pages/home_page.dart';
import 'pages/study_status_page.dart';
import 'pages/timer_page.dart';
import 'theme/app_theme.dart';
import 'utils/date_format.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final SharedPreferences preferences = await SharedPreferences.getInstance();

  runApp(MyApp(preferences: preferences));
}

class MyApp extends StatelessWidget {
  final SharedPreferences preferences;

  const MyApp({super.key, required this.preferences});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,

      title: 'Study Todo',

      // 기기 설정에 따라 밝은 화면 · 어두운 화면을 고른다.
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),

      home: MainPage(preferences: preferences),
    );
  }
}

class MainPage extends StatefulWidget {
  final SharedPreferences preferences;

  const MainPage({super.key, required this.preferences});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  // ================================
  // SharedPreferences 저장 키
  // ================================

  static const String _todoKey = 'todos';

  // 날짜별 공부 시간(초). 예: {"2026-09-11": 3600}
  static const String _studyTimeKey = 'studySecondsByDate';

  // 날짜별 완료한 뽀모도로 세트 수. 예: {"2026-09-11": 2}
  static const String _completedSetsKey = 'completedSetsByDate';

  // 타이머 진행 상태(단계 · 남은 시간 · 완료 횟수 · 끝나는 시각)
  static const String _timerKey = 'pomodoroTimer';

  int _selectedIndex = 0;

  List<TodoItem> _todos = [];

  Map<String, int> _studySecondsByDate = {};

  Map<String, int> _completedSetsByDate = {};

  PomodoroState _timerState = const PomodoroState();

  SharedPreferences get _preferences => widget.preferences;

  @override
  void initState() {
    super.initState();

    _loadTodos();
    _studySecondsByDate = _loadDateCounts(_studyTimeKey);
    _completedSetsByDate = _loadDateCounts(_completedSetsKey);
    _loadTimer();
  }

  // ================================
  // 불러오기
  // ================================

  void _loadTodos() {
    final String? savedJson = _preferences.getString(_todoKey);

    // 한 번도 저장한 적이 없는 경우에만
    // 예시 할 일을 처음 화면에 보여 준다.
    if (savedJson == null) {
      _todos = createTodoExamples();
      _saveTodos();
      return;
    }

    try {
      final dynamic decoded = jsonDecode(savedJson);

      if (decoded is! List) {
        _todos = [];
        return;
      }

      _todos = decoded
          .whereType<Map>()
          .map((item) => TodoItem.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (error) {
      debugPrint('할 일 불러오기 실패: $error');
      _todos = [];
    }
  }

  /// 날짜 키 → 정수 값 형태로 저장한 값을 불러온다.
  Map<String, int> _loadDateCounts(String key) {
    final String? savedJson = _preferences.getString(key);

    if (savedJson == null) {
      return {};
    }

    try {
      final dynamic decoded = jsonDecode(savedJson);

      if (decoded is! Map) {
        return {};
      }

      return decoded.map(
        (date, value) => MapEntry(
          date.toString(),
          value is num ? value.toInt() : int.tryParse(value.toString()) ?? 0,
        ),
      );
    } catch (error) {
      debugPrint('$key 불러오기 실패: $error');
      return {};
    }
  }

  void _loadTimer() {
    final String? savedJson = _preferences.getString(_timerKey);

    if (savedJson == null) {
      return;
    }

    try {
      final dynamic decoded = jsonDecode(savedJson);

      if (decoded is Map) {
        _timerState = PomodoroState.fromJson(
          Map<String, dynamic>.from(decoded),
        );
      }
    } catch (error) {
      debugPrint('타이머 불러오기 실패: $error');
      return;
    }

    // 앱이 꺼져 있던 동안에도 타이머는 돈 것으로 본다.
    // 그 사이 흐른 집중 시간과 끝난 세트를 반영한다.
    final PomodoroAdvance result = _timerState.advance(clock.now());

    if (identical(result.state, _timerState)) {
      return;
    }

    _addTo(_studySecondsByDate, result.focusSecondsElapsed);

    if (result.setCompleted) {
      _addTo(_completedSetsByDate, 1);
    }

    _saveTimerData(result.state);
  }

  // ================================
  // 저장
  // ================================

  Future<void> _saveTodos() async {
    final String jsonString = jsonEncode(
      _todos.map((todo) => todo.toJson()).toList(),
    );

    await _preferences.setString(_todoKey, jsonString);
  }

  /// 타이머 상태 · 공부 시간 · 세트 수를 한 번에 저장한다.
  ///
  /// 셋을 같은 때에 저장하므로, 앱이 갑자기 꺼져도
  /// 다음에 켤 때 "저장한 남은 시간 − 지금 남은 시간"만큼만 공부 시간에 더하면 맞는다.
  Future<void> _saveTimerData(PomodoroState state) async {
    _timerState = state;

    await Future.wait([
      _preferences.setString(_timerKey, jsonEncode(state.toJson())),
      _preferences.setString(_studyTimeKey, jsonEncode(_studySecondsByDate)),
      _preferences.setString(
        _completedSetsKey,
        jsonEncode(_completedSetsByDate),
      ),
    ]);
  }

  // ================================
  // 화면에서 오는 변경
  // ================================

  // HomePage의 할 일이 바뀌면 실행
  void _onTodosChanged() {
    _saveTodos();

    // 공부 현황 화면도 즉시 다시 계산하도록
    // MainPage도 다시 그린다.
    setState(() {});
  }

  void _changePage(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  /// 오늘 날짜 키에 [amount] 를 더한다. 저장은 하지 않는다.
  void _addTo(Map<String, int> countsByDate, int amount) {
    if (amount <= 0) {
      return;
    }

    final String key = dateKey(clock.now());
    countsByDate[key] = (countsByDate[key] ?? 0) + amount;
  }

  // 타이머에서 집중 시간이 흐를 때마다 실행.
  // 화면에만 반영하고, 저장은 TimerPage 가 정한 때(_saveTimerData)에 한다.
  void _onFocusSecondsElapsed(int seconds) {
    setState(() {
      _addTo(_studySecondsByDate, seconds);
    });
  }

  void _onSetCompleted() {
    setState(() {
      _addTo(_completedSetsByDate, 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      HomePage(todos: _todos, onTodosChanged: _onTodosChanged),
      TimerPage(
        initialState: _timerState,
        completedSetsToday: _completedSetsByDate[dateKey(clock.now())] ?? 0,
        onFocusSecondsElapsed: _onFocusSecondsElapsed,
        onSetCompleted: _onSetCompleted,
        onSave: _saveTimerData,
      ),
      StudyStatusPage(
        todos: _todos,
        studySecondsByDate: _studySecondsByDate,
        completedSetsByDate: _completedSetsByDate,
      ),
    ];

    return Scaffold(
      // 태블릿 · 웹처럼 넓은 화면에서는 가운데에 폰 폭 정도로만 보여 준다.
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: IndexedStack(index: _selectedIndex, children: pages),
        ),
      ),
      // 위에 옅은 선 하나만 두른 납작한 탭 막대
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.appColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _changePage,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.check_box_outlined),
              selectedIcon: Icon(Icons.check_box),
              label: '할 일',
            ),
            NavigationDestination(
              icon: Icon(Icons.timer_outlined),
              selectedIcon: Icon(Icons.timer),
              label: '타이머',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: '공부 현황',
            ),
          ],
        ),
      ),
    );
  }
}
