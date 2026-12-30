import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

class AuroraBackground extends StatelessWidget {
  final Widget child;

  const AuroraBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFE8F1FF),
            Color(0xFFF3EBFF),
            Color(0xFFE6FAFF),
            Color(0xFFFFF0F5),
          ],
          stops: [0.0, 0.35, 0.7, 1.0],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -90,
            left: -60,
            child: _GlowOrb(
              size: 280,
              color: const Color(0xFF60A5FA).withValues(alpha: 0.32),
            ),
          ),
          Positioned(
            top: 140,
            right: -80,
            child: _GlowOrb(
              size: 260,
              color: const Color(0xFFA78BFA).withValues(alpha: 0.28),
            ),
          ),
          Positioned(
            bottom: -70,
            left: 30,
            child: _GlowOrb(
              size: 300,
              color: const Color(0xFF34D399).withValues(alpha: 0.22),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  final double size;
  final Color color;

  const _GlowOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0.0)],
          ),
        ),
      ),
    );
  }
}

class LiquidGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final Color? tintColor;
  final VoidCallback? onTap;
  final double blurSigma;

  const LiquidGlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 26,
    this.tintColor,
    this.onTap,
    this.blurSigma = 22,
  });

  @override
  Widget build(BuildContext context) {
    final fill = tintColor ?? Colors.white.withValues(alpha: 0.56);
    final card = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: padding ?? const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                fill.withValues(alpha: (fill.a * 1.15).clamp(0.0, 0.85)),
                fill.withValues(alpha: (fill.a * 0.72).clamp(0.0, 0.75)),
              ],
            ),
            border: Border.all(
              width: 1.3,
              color: Colors.white.withValues(alpha: 0.72),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.07),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.45),
                blurRadius: 6,
                offset: const Offset(0, -1),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );

    if (onTap == null) return card;
    return BouncyButton(
      onPressed: onTap,
      borderRadius: borderRadius,
      isGlassContainer: false,
      child: card,
    );
  }
}

class BouncyButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final double borderRadius;
  final Color? tintColor;
  final EdgeInsetsGeometry? padding;
  final bool isGlassContainer;

  const BouncyButton({
    super.key,
    required this.child,
    this.onPressed,
    this.borderRadius = 22,
    this.tintColor,
    this.padding,
    this.isGlassContainer = true,
  });

  @override
  State<BouncyButton> createState() => _BouncyButtonState();
}

class _BouncyButtonState extends State<BouncyButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  static const _spring = SpringDescription(
    mass: 1.0,
    stiffness: 460.0,
    damping: 16.0,
  );

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(
      vsync: this,
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    final sim = SpringSimulation(_spring, _controller.value, target, 0.0);
    _controller.animateWith(sim);
  }

  @override
  Widget build(BuildContext context) {
    final content = widget.isGlassContainer
        ? ClipRRect(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                padding: widget.padding ??
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      (widget.tintColor ?? const Color(0xFF007AFF))
                          .withValues(alpha: 0.88),
                      (widget.tintColor ?? const Color(0xFF5856D6))
                          .withValues(alpha: 0.82),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.55),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (widget.tintColor ?? const Color(0xFF007AFF))
                          .withValues(alpha: 0.28),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: widget.child,
              ),
            ),
          )
        : widget.child;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onPressed == null ? null : (_) => _animateTo(0.93),
      onTapUp: widget.onPressed == null
          ? null
          : (_) {
              _animateTo(1.0);
              widget.onPressed?.call();
            },
      onTapCancel: widget.onPressed == null ? null : () => _animateTo(1.0),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final scale = _controller.value.clamp(0.86, 1.08);
          return Transform.scale(scale: scale, child: child);
        },
        child: content,
      ),
    );
  }
}

class LiquidGlassPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Color? accentColor;

  const LiquidGlassPill({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = accentColor ?? const Color(0xFF007AFF);
    return BouncyButton(
      onPressed: onTap,
      isGlassContainer: false,
      borderRadius: 999,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: selected
              ? activeColor.withValues(alpha: 0.88)
              : Colors.white.withValues(alpha: 0.54),
          border: Border.all(
            color: selected
                ? Colors.white.withValues(alpha: 0.7)
                : Colors.white.withValues(alpha: 0.82),
            width: 1.2,
          ),
          boxShadow: [
            if (selected)
              BoxShadow(
                color: activeColor.withValues(alpha: 0.25),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : const Color(0xFF1E293B),
          ),
        ),
      ),
    );
  }
}

class ScanProgressRing extends StatelessWidget {
  final int scanned;
  final int quantity;
  final double size;

  const ScanProgressRing({
    super.key,
    required this.scanned,
    required this.quantity,
    this.size = 56,
  });

  @override
  Widget build(BuildContext context) {
    final progress = quantity > 0 ? (scanned / quantity).clamp(0.0, 1.0) : 0.0;
    final isComplete = scanned >= quantity;
    final color = isComplete
        ? const Color(0xFF10B981)
        : (scanned == 0 ? const Color(0xFFF59E0B) : const Color(0xFF007AFF));

    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: progress),
        duration: const Duration(milliseconds: 520),
        curve: Curves.elasticOut,
        builder: (context, value, _) {
          return Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: size,
                height: size,
                child: CircularProgressIndicator(
                  value: value.clamp(0.0, 1.0),
                  strokeWidth: 5,
                  strokeCap: StrokeCap.round,
                  backgroundColor: Colors.white.withValues(alpha: 0.55),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
              Text(
                '$scanned/$quantity',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
