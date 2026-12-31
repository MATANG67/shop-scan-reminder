import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import '../services/sfx_service.dart';

class GlassPalette {
  final bool isDark;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color cardFill;
  final Color cardFillStrong;
  final Color borderLight;
  final Color specularEdge;
  final Color shadowColor;
  final Color fieldFill;
  final Color fieldBorder;
  final Color handleBar;
  final Color ringTrack;
  final Color dangerText;
  final Color successText;
  final Color sheetSurface;
  final Color chipSurface;

  const GlassPalette._({
    required this.isDark,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.cardFill,
    required this.cardFillStrong,
    required this.borderLight,
    required this.specularEdge,
    required this.shadowColor,
    required this.fieldFill,
    required this.fieldBorder,
    required this.handleBar,
    required this.ringTrack,
    required this.dangerText,
    required this.successText,
    required this.sheetSurface,
    required this.chipSurface,
  });

  static GlassPalette of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (dark) {
      return GlassPalette._(
        isDark: true,
        textPrimary: const Color(0xFFF8FAFC),
        textSecondary: const Color(0xFFCBD5E1),
        textMuted: const Color(0xFF94A3B8),
        cardFill: const Color(0xFF131B2E).withValues(alpha: 0.72),
        cardFillStrong: const Color(0xFF1A243C).withValues(alpha: 0.84),
        borderLight: Colors.white.withValues(alpha: 0.16),
        specularEdge: Colors.white.withValues(alpha: 0.24),
        shadowColor: Colors.black.withValues(alpha: 0.45),
        fieldFill: const Color(0xFF1E293B).withValues(alpha: 0.72),
        fieldBorder: Colors.white.withValues(alpha: 0.18),
        handleBar: Colors.white.withValues(alpha: 0.26),
        ringTrack: Colors.white.withValues(alpha: 0.16),
        dangerText: const Color(0xFFFCA5A5),
        successText: const Color(0xFF6EE7B7),
        sheetSurface: const Color(0xFF0F172A).withValues(alpha: 0.88),
        chipSurface: const Color(0xFF1E293B).withValues(alpha: 0.65),
      );
    }
    return GlassPalette._(
      isDark: false,
      textPrimary: const Color(0xFF0F172A),
      textSecondary: const Color(0xFF334155),
      textMuted: const Color(0xFF475569),
      cardFill: Colors.white.withValues(alpha: 0.60),
      cardFillStrong: Colors.white.withValues(alpha: 0.82),
      borderLight: Colors.white.withValues(alpha: 0.78),
      specularEdge: Colors.white.withValues(alpha: 0.92),
      shadowColor: const Color(0xFF0F172A).withValues(alpha: 0.08),
      fieldFill: Colors.white.withValues(alpha: 0.74),
      fieldBorder: Colors.white.withValues(alpha: 0.90),
      handleBar: Colors.black.withValues(alpha: 0.16),
      ringTrack: Colors.white.withValues(alpha: 0.55),
      dangerText: const Color(0xFF7F1D1D),
      successText: const Color(0xFF065F46),
      sheetSurface: Colors.white.withValues(alpha: 0.86),
      chipSurface: Colors.white.withValues(alpha: 0.58),
    );
  }
}

InputDecoration glassInputDecoration(
  BuildContext context, {
  required String label,
  String? hint,
  String? prefixText,
  String? suffixText,
}) {
  final p = GlassPalette.of(context);
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixText: prefixText,
    suffixText: suffixText,
    filled: true,
    fillColor: p.fieldFill,
    labelStyle: TextStyle(color: p.textMuted, fontWeight: FontWeight.w600),
    hintStyle: TextStyle(color: p.textMuted.withValues(alpha: 0.7)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: p.fieldBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: const BorderSide(color: Color(0xFF007AFF), width: 1.6),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.4),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.6),
    ),
  );
}

Future<T?> showLiquidModalSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  SfxService.instance.playSheetOpen();
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: builder,
  );
}

PageRoute<T> buildLiquidPageRoute<T>(Widget page) {
  SfxService.instance.playSheetOpen();
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 340),
    reverseTransitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (c, a, b) => page,
    transitionsBuilder: (c, anim, secondary, child) {
      final curved = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class LiquidSheetContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const LiquidSheetContainer({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 28),
  });

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: p.isDark
                    ? [
                        const Color(0xFF162038).withValues(alpha: 0.90),
                        const Color(0xFF0B1120).withValues(alpha: 0.92),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.90),
                        const Color(0xFFF1F5FF).withValues(alpha: 0.86),
                      ],
              ),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(34)),
              border: Border.all(color: p.specularEdge, width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: p.shadowColor,
                  blurRadius: 32,
                  offset: const Offset(0, -10),
                ),
              ],
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class AuroraBackground extends StatelessWidget {
  final Widget child;

  const AuroraBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [
                  Color(0xFF040712),
                  Color(0xFF0B132B),
                  Color(0xFF150E2E),
                  Color(0xFF071622),
                ]
              : const [
                  Color(0xFFE8F1FF),
                  Color(0xFFF3EBFF),
                  Color(0xFFE6FAFF),
                  Color(0xFFFFF0F5),
                ],
          stops: const [0.0, 0.35, 0.72, 1.0],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: Stack(
                children: [
                  Positioned(
                    top: -90,
                    left: -60,
                    child: _GlowOrb(
                      size: 310,
                      color: (isDark
                              ? const Color(0xFF2563EB)
                              : const Color(0xFF60A5FA))
                          .withValues(alpha: isDark ? 0.34 : 0.32),
                    ),
                  ),
                  Positioned(
                    top: 150,
                    right: -85,
                    child: _GlowOrb(
                      size: 280,
                      color: (isDark
                              ? const Color(0xFF7C3AED)
                              : const Color(0xFFA78BFA))
                          .withValues(alpha: isDark ? 0.30 : 0.28),
                    ),
                  ),
                  Positioned(
                    bottom: -80,
                    left: 24,
                    child: _GlowOrb(
                      size: 320,
                      color: (isDark
                              ? const Color(0xFF059669)
                              : const Color(0xFF34D399))
                          .withValues(alpha: isDark ? 0.24 : 0.22),
                    ),
                  ),
                  Positioned(
                    bottom: 180,
                    right: 20,
                    child: _GlowOrb(
                      size: 210,
                      color: (isDark
                              ? const Color(0xFF0EA5E9)
                              : const Color(0xFFF472B6))
                          .withValues(alpha: isDark ? 0.16 : 0.18),
                    ),
                  ),
                ],
              ),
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
    final p = GlassPalette.of(context);
    final baseFill = tintColor ?? p.cardFill;
    final card = RepaintBoundary(
      child: ClipRRect(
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
                  baseFill.withValues(
                    alpha: (baseFill.a * (p.isDark ? 1.18 : 1.15))
                        .clamp(0.0, 0.88),
                  ),
                  baseFill.withValues(
                    alpha: (baseFill.a * (p.isDark ? 0.85 : 0.72))
                        .clamp(0.0, 0.78),
                  ),
                ],
              ),
              border: Border.all(
                width: 1.35,
                color: p.specularEdge,
              ),
              boxShadow: [
                BoxShadow(
                  color: p.shadowColor,
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: Colors.white.withValues(alpha: p.isDark ? 0.08 : 0.45),
                  blurRadius: 6,
                  offset: const Offset(0, -1),
                ),
              ],
            ),
            child: child,
          ),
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
  final bool enableSound;
  final AppSfx? sfx;

  const BouncyButton({
    super.key,
    required this.child,
    this.onPressed,
    this.borderRadius = 22,
    this.tintColor,
    this.padding,
    this.isGlassContainer = true,
    this.enableSound = true,
    this.sfx,
  });

  @override
  State<BouncyButton> createState() => _BouncyButtonState();
}

class _BouncyButtonState extends State<BouncyButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  static const _spring = SpringDescription(
    mass: 0.9,
    stiffness: 580.0,
    damping: 14.5,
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
    final p = GlassPalette.of(context);
    final content = widget.isGlassContainer
        ? RepaintBoundary(
            child: ClipRRect(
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
                            .withValues(alpha: 0.90),
                        (widget.tintColor ?? const Color(0xFF5856D6))
                            .withValues(alpha: 0.80),
                      ],
                    ),
                    border: Border.all(
                      color:
                          Colors.white.withValues(alpha: p.isDark ? 0.32 : 0.62),
                      width: 1.25,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (widget.tintColor ?? const Color(0xFF007AFF))
                            .withValues(alpha: p.isDark ? 0.38 : 0.28),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: widget.child,
                ),
              ),
            ),
          )
        : widget.child;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onPressed == null ? null : (_) => _animateTo(0.92),
      onTapUp: widget.onPressed == null
          ? null
          : (_) {
              _animateTo(1.0);
              if (widget.enableSound) {
                SfxService.instance.play(widget.sfx ?? AppSfx.tapClick);
              }
              widget.onPressed?.call();
            },
      onTapCancel: widget.onPressed == null ? null : () => _animateTo(1.0),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final scale = _controller.value.clamp(0.86, 1.09);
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
    final p = GlassPalette.of(context);
    final activeColor = accentColor ?? const Color(0xFF007AFF);
    return BouncyButton(
      onPressed: onTap,
      isGlassContainer: false,
      borderRadius: 999,
      sfx: AppSfx.togglePop,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: selected ? activeColor.withValues(alpha: 0.90) : p.chipSurface,
          border: Border.all(
            color: selected
                ? Colors.white.withValues(alpha: p.isDark ? 0.35 : 0.72)
                : p.specularEdge,
            width: 1.2,
          ),
          boxShadow: [
            if (selected)
              BoxShadow(
                color: activeColor.withValues(alpha: 0.28),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : p.textSecondary,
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
    final p = GlassPalette.of(context);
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
                  backgroundColor: p.ringTrack,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
              Text(
                '$scanned/$quantity',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
