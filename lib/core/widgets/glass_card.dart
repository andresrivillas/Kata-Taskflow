import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:taskflow/core/theme.dart';

class GlassCard extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final double blur;
  final double borderWidth;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? customColor;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.borderRadius = 16.0,
    this.blur = 12.0,
    this.borderWidth = 1.0,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.customColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget current = Container(
      margin: margin,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: customColor != null
                ? BoxDecoration(
                    color: customColor,
                    borderRadius: BorderRadius.circular(borderRadius),
                    border: Border.all(
                      color:
                          (isDark ? AppTheme.darkBorder : AppTheme.lightBorder)
                              .withValues(alpha: 0.3),
                      width: borderWidth,
                    ),
                  )
                : AppTheme.glassDecoration(
                    isDark: isDark,
                    borderRadius: borderRadius,
                    borderWidth: borderWidth,
                  ),
            child: child,
          ),
        ),
      ),
    );

    if (onTap != null) {
      current = GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: current,
      );
    }

    return current;
  }
}
