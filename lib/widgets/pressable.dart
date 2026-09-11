import 'package:flutter/material.dart';

/// 누르고 있는 동안 살짝 작아졌다가 떼면 돌아오는 효과.
/// 탭 처리는 안쪽 버튼이 그대로 맡는다.
class Pressable extends StatefulWidget {
  final Widget child;

  /// 눌렀을 때 크기 (1 이 원래 크기)
  final double scale;

  const Pressable({super.key, required this.child, this.scale = 0.92});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed == value) {
      return;
    }

    setState(() {
      _isPressed = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _isPressed ? widget.scale : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
