import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class FootprintMark extends StatelessWidget {
  final double size;
  final double opacity;
  final Color? color;

  const FootprintMark({
    super.key,
    this.size = 64,
    this.opacity = 0.4,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final tintColor = color ?? AppTheme.accent;
    return Opacity(
      opacity: opacity,
      child: ColorFiltered(
        colorFilter: ColorFilter.mode(tintColor, BlendMode.srcIn),
        child: Image.asset(
          'assets/icon/icon_mark.png',
          width: size,
          height: size,
        ),
      ),
    );
  }
}
