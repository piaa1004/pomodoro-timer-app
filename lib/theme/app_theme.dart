import 'package:flutter/material.dart';

/// 앱 전체의 색 · 그림자 · 글씨체.
///
/// 화면에서는 색을 직접 적지 않고 `context.appColors` 에서 가져온다.
/// 밝은 화면과 어두운 화면의 값을 여기서만 정하면 된다.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  /// 화면 바탕
  final Color background;

  /// 카드 · 입력창 바탕
  final Color card;

  /// 카드 테두리
  final Color border;

  /// 진행 막대 · 원형 타이머의 빈 부분
  final Color track;

  /// 카드 안의 옅은 칸(숫자 타일 · 펼친 하위 할 일)
  final Color tile;

  /// 제목 · 큰 숫자
  final Color textStrong;

  /// 본문
  final Color text;

  /// 보조 설명 (흰 바탕에서도 4.5:1 이상)
  final Color textMuted;

  /// 강조 글자 · 아이콘 · 진행 막대
  final Color brand;

  /// 채운 버튼 바탕
  final Color brandButton;

  /// 강조 배지 · 타일 바탕
  final Color brandSoft;

  /// 일시정지 배지
  final Color warning;
  final Color warningSoft;

  /// 휴식 배지 · 휴식 안내
  final Color success;
  final Color successSoft;

  const AppColors({
    required this.background,
    required this.card,
    required this.border,
    required this.track,
    required this.tile,
    required this.textStrong,
    required this.text,
    required this.textMuted,
    required this.brand,
    required this.brandButton,
    required this.brandSoft,
    required this.warning,
    required this.warningSoft,
    required this.success,
    required this.successSoft,
  });

  static const AppColors light = AppColors(
    background: Color(0xFFF8F9FA),
    card: Colors.white,
    border: Color(0xFFF1F5F9),
    track: Color(0xFFE2E8F0),
    tile: Color(0xFFF8FAFC),
    textStrong: Color(0xFF0F172A),
    text: Color(0xFF334155),
    textMuted: Color(0xFF64748B),
    brand: Color(0xFF4F46E5),
    brandButton: Color(0xFF4F46E5),
    brandSoft: Color(0xFFEEF2FF),
    warning: Color(0xFFB45309),
    warningSoft: Color(0xFFFFFBEB),
    success: Color(0xFF047857),
    successSoft: Color(0xFFECFDF5),
  );

  static const AppColors dark = AppColors(
    background: Color(0xFF0B1120),
    card: Color(0xFF151E2E),
    border: Color(0xFF243044),
    track: Color(0xFF2A3649),
    tile: Color(0xFF1B2638),
    textStrong: Color(0xFFF1F5F9),
    text: Color(0xFFCBD5E1),
    textMuted: Color(0xFF94A3B8),
    brand: Color(0xFFA5B4FC),
    brandButton: Color(0xFF6366F1),
    brandSoft: Color(0xFF26245A),
    warning: Color(0xFFFCD34D),
    warningSoft: Color(0xFF3B2F12),
    success: Color(0xFF6EE7B7),
    successSoft: Color(0xFF0F3027),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) {
      return this;
    }

    return t < 0.5 ? this : other;
  }
}

extension AppColorsX on BuildContext {
  AppColors get appColors => Theme.of(this).extension<AppColors>()!;
}

/// 카드 그림자
class AppShadows {
  AppShadows._();

  /// 큰 카드
  static const List<BoxShadow> soft = [
    BoxShadow(
      color: Color(0x0A0F172A),
      blurRadius: 20,
      spreadRadius: -2,
      offset: Offset(0, 4),
    ),
  ];

  /// 작은 카드 · 알약 버튼
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x080F172A),
      blurRadius: 12,
      spreadRadius: -2,
      offset: Offset(0, 2),
    ),
  ];

  /// 재생 버튼 빛
  static List<BoxShadow> glow(Color color) => [
    BoxShadow(
      color: color.withValues(alpha: 0.35),
      blurRadius: 24,
      spreadRadius: -4,
      offset: const Offset(0, 8),
    ),
  ];
}

/// 흰 카드 모양
BoxDecoration cardDecoration(
  BuildContext context, {
  double radius = 24,
  List<BoxShadow> shadow = AppShadows.soft,
}) {
  final AppColors colors = context.appColors;

  return BoxDecoration(
    color: colors.card,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: colors.border),
    boxShadow: Theme.of(context).brightness == Brightness.dark ? null : shadow,
  );
}

class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(Brightness.light, AppColors.light);

  static ThemeData dark() => _build(Brightness.dark, AppColors.dark);

  static ThemeData _build(Brightness brightness, AppColors colors) {
    final ColorScheme scheme =
        ColorScheme.fromSeed(
          seedColor: colors.brandButton,
          brightness: brightness,
        ).copyWith(
          primary: colors.brandButton,
          onPrimary: Colors.white,
          surface: colors.background,
          onSurface: colors.textStrong,
          onSurfaceVariant: colors.textMuted,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      // assets/fonts 의 Pretendard (SIL Open Font License)
      fontFamily: 'Pretendard',
      scaffoldBackgroundColor: colors.background,
      extensions: [colors],

      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: BorderSide(
          color: brightness == Brightness.dark
              ? const Color(0xFF475569)
              : const Color(0xFFCBD5E1),
          width: 1.5,
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        elevation: 0,
        backgroundColor: colors.card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? colors.brand
                : colors.textMuted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: 'Pretendard',
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? colors.brand
                : colors.textMuted,
          ),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF0F172A),
        contentTextStyle: const TextStyle(
          fontFamily: 'Pretendard',
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
        actionTextColor: const Color(0xFFA5B4FC),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

/// 숫자 폭을 고정해 값이 바뀌어도 글자가 좌우로 흔들리지 않게 한다.
const List<FontFeature> tabularFigures = [FontFeature.tabularFigures()];
