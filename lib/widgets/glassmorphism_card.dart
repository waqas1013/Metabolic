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
    final baseDecoration = subtle
        ? AppTheme.glassmorphismDecorationSubtle
        : AppTheme.glassmorphismDecoration.copyWith(
            border: border ?? AppTheme.glassmorphismDecoration.border,
          );

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: baseDecoration.copyWith(
          boxShadow: [
            BoxShadow(
              color: AppTheme.textPrimary.withValues(alpha: subtle ? 0.025 : 0.055),
              blurRadius: subtle ? 10 : 18,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(subtle ? 16 : 20),
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}
