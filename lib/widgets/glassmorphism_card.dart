import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:metabolic/theme/app_theme.dart';

class GlassmorphismCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool subtle;
  final Border? border;

  const GlassmorphismCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
    this.subtle = false,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: subtle ? 0.15 : 0.25),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              decoration: subtle
                  ? AppTheme.glassmorphismDecorationSubtle
                  : AppTheme.glassmorphismDecoration.copyWith(
                      border: border ?? AppTheme.glassmorphismDecoration.border,
                    ),
              padding: padding,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
