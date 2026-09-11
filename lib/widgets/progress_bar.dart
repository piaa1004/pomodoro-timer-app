import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 둥근 진행 막대. [value] 는 0.0 ~ 1.0
class ProgressBar extends StatelessWidget {
  final double value;
  final Color? color;
  final double height;

  const ProgressBar({
    super.key,
    required this.value,
    this.color,
    this.height = 8,
  });

  @override
  Widget build(BuildContext context) {
    final AppColors colors = context.appColors;

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: colors.track,
        borderRadius: BorderRadius.circular(height),
      ),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: value.clamp(0.0, 1.0),
        heightFactor: 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            color: color ?? colors.brandButton,
            borderRadius: BorderRadius.circular(height),
          ),
        ),
      ),
    );
  }
}
