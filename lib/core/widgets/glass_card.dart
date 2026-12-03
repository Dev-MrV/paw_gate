import 'dart:ui';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A premium glassmorphic card used across Paws Gate AI feature screens.
/// Renders a frosted-glass surface with a subtle gradient overlay, sharp
/// border accent, and configurable blur depth.
class GlassCard extends StatelessWidget {
  /// Child widget rendered inside the glass surface.
  final Widget child;

  /// External padding around the card.
  final EdgeInsetsGeometry? margin;

  /// Internal padding inside the card.
  final EdgeInsetsGeometry padding;

  /// Corner border radius.
  final double borderRadius;

  /// Blur sigma applied to the backdrop.
  final double blurSigma;

  /// Background color of the glass layer (should have low opacity).
  final Color? backgroundColor;

  /// Border color accent.
  final Color? borderColor;

  /// Optional gradient overlay on top of the blur.
  final Gradient? gradient;

  /// Optional box shadow for elevation depth.
  final List<BoxShadow>? boxShadow;

  const GlassCard({
    super.key,
    required this.child,
    this.margin,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 20,
    this.blurSigma = 12,
    this.backgroundColor,
    this.borderColor,
    this.gradient,
    this.boxShadow,
  });

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? Colors.white.withValues(alpha: 0.08);
    final border = borderColor ?? Colors.white.withValues(alpha: 0.2);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: boxShadow ??
            [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 24,
                spreadRadius: -4,
                offset: const Offset(0, 8),
              ),
            ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              gradient: gradient ??
                  LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.14),
                      Colors.white.withValues(alpha: 0.04),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(color: border, width: 1.0),
              color: bg,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// A dark-tinted glassmorphic card — ideal for use on light backgrounds.
class DarkGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double blurSigma;

  const DarkGlassCard({
    super.key,
    required this.child,
    this.margin,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 20,
    this.blurSigma = 16,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      margin: margin,
      padding: padding,
      borderRadius: borderRadius,
      blurSigma: blurSigma,
      backgroundColor: AppTheme.primaryCharcoal.withValues(alpha: 0.65),
      borderColor: Colors.white.withValues(alpha: 0.12),
      gradient: LinearGradient(
        colors: [
          AppTheme.primaryCharcoal.withValues(alpha: 0.75),
          const Color(0xFF1E293B).withValues(alpha: 0.55),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.35),
          blurRadius: 32,
          spreadRadius: -6,
          offset: const Offset(0, 12),
        ),
      ],
      child: child,
    );
  }
}
