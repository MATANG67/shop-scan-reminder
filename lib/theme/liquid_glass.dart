import 'dart:math' as math;
import 'dart:ui';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import '../services/sfx_service.dart';

class LiquidGlassShaderCache {
  LiquidGlassShaderCache._();
  static ui.FragmentProgram? _program;
  static bool _attempted = false;

  static Future<ui.FragmentProgram?> load() async {
    if (_attempted) return _program;
    _attempted = true;
    try {
      _program =
          await ui.FragmentProgram.fromAsset('shaders/liquid_glass.frag');
    } catch (_) {
      _program = null;
    }
    return _program;
  }
}

class GlassPalette {
  final bool isDark;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color cardFill;
  final Color cardFillStrong;
  final Color borderLight;
  final Color specularEdge;
  final Color specularSubtle;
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
    required this.specularSubtle,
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
        textSecondary: const Color(0xFFE2E8F0),
        textMuted: const Color(0xFFA5B4FC),
        cardFill: const Color(0xFF0F172A).withValues(alpha: 0.42),
        cardFillStrong: const Color(0xFF162038).withValues(alpha: 0.68),
        borderLight: Colors.white.withValues(alpha: 0.24),
        specularEdge: Colors.white.withValues(alpha: 0.44),
        specularSubtle: Colors.white.withValues(alpha: 0.12),
        shadowColor: Colors.black.withValues(alpha: 0.50),
        fieldFill: const Color(0xFF1E293B).withValues(alpha: 0.52),
        fieldBorder: Colors.white.withValues(alpha: 0.22),
        handleBar: Colors.white.withValues(alpha: 0.30),
        ringTrack: Colors.white.withValues(alpha: 0.18),
        dangerText: const Color(0xFFFCA5A5),
        successText: const Color(0xFF6EE7B7),
        sheetSurface: const Color(0xFF0B1224).withValues(alpha: 0.84),
        chipSurface: Colors.white.withValues(alpha: 0.12),
      );
    }
    return GlassPalette._(
      isDark: false,
      textPrimary: const Color(0xFF0F172A),
      textSecondary: const Color(0xFF1E293B),
      textMuted: const Color(0xFF334155),
      cardFill: Colors.white.withValues(alpha: 0.34),
      cardFillStrong: Colors.white.withValues(alpha: 0.62),
      borderLight: Colors.white.withValues(alpha: 0.72),
      specularEdge: Colors.white.withValues(alpha: 0.88),
      specularSubtle: Colors.white.withValues(alpha: 0.28),
      shadowColor: const Color(0xFF0F172A).withValues(alpha: 0.10),
      fieldFill: Colors.white.withValues(alpha: 0.48),
      fieldBorder: Colors.white.withValues(alpha: 0.78),
      handleBar: Colors.black.withValues(alpha: 0.18),
      ringTrack: Colors.white.withValues(alpha: 0.45),
      dangerText: const Color(0xFF7F1D1D),
      successText: const Color(0xFF065F46),
      sheetSurface: Colors.white.withValues(alpha: 0.78),
      chipSurface: Colors.white.withValues(alpha: 0.36),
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
      borderRadius: BorderRadius.circular(20),
      borderSide: BorderSide(color: p.fieldBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: const BorderSide(color: Color(0xFF007AFF), width: 1.6),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.4),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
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
        borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 34, sigmaY: 34),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: p.isDark
                    ? [
                        const Color(0xFF141E36).withValues(alpha: 0.84),
                        const Color(0xFF0A1020).withValues(alpha: 0.88),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.84),
                        const Color(0xFFECF2FF).withValues(alpha: 0.78),
                      ],
              ),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(36)),
              border: Border.all(color: p.specularEdge, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: p.shadowColor,
                  blurRadius: 34,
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
                  Color(0xFF030718),
                  Color(0xFF0B1538),
                  Color(0xFF1A0F3C),
                  Color(0xFF051A2B),
                ]
              : const [
                  Color(0xFFCDE2FF),
                  Color(0xFFE3D4FF),
                  Color(0xFFC6F4FF),
                  Color(0xFFFFD8EC),
                ],
          stops: const [0.0, 0.34, 0.68, 1.0],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: Stack(
                children: [
                  Positioned(
                    top: -85,
                    left: -55,
                    child: _GlowOrb(
                      size: 340,
                      color: (isDark
                              ? const Color(0xFF2563EB)
                              : const Color(0xFF3B82F6))
                          .withValues(alpha: isDark ? 0.44 : 0.46),
                    ),
                  ),
                  Positioned(
                    top: 120,
                    right: -75,
                    child: _GlowOrb(
                      size: 300,
                      color: (isDark
                              ? const Color(0xFF8B5CF6)
                              : const Color(0xFF9333EA))
                          .withValues(alpha: isDark ? 0.38 : 0.34),
                    ),
                  ),
                  Positioned(
                    top: 320,
                    left: 40,
                    child: _GlowOrb(
                      size: 260,
                      color: (isDark
                              ? const Color(0xFF06B6D4)
                              : const Color(0xFF0EA5E9))
                          .withValues(alpha: isDark ? 0.30 : 0.32),
                    ),
                  ),
                  Positioned(
                    bottom: -70,
                    left: -20,
                    child: _GlowOrb(
                      size: 330,
                      color: (isDark
                              ? const Color(0xFF10B981)
                              : const Color(0xFF34D399))
                          .withValues(alpha: isDark ? 0.30 : 0.34),
                    ),
                  ),
                  Positioned(
                    bottom: 130,
                    right: -20,
                    child: _GlowOrb(
                      size: 260,
                      color: (isDark
                              ? const Color(0xFFEC4899)
                              : const Color(0xFFF43F5E))
                          .withValues(alpha: isDark ? 0.24 : 0.30),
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

class LiquidGlassCard extends StatefulWidget {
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
    this.borderRadius = 28,
    this.tintColor,
    this.onTap,
    this.blurSigma = 26,
  });

  @override
  State<LiquidGlassCard> createState() => _LiquidGlassCardState();
}

class _LiquidGlassCardState extends State<LiquidGlassCard> {
  ui.FragmentProgram? _program;
  Offset _touchNormalized = const Offset(0.25, 0.25);
  double _pressAmount = 0.0;

  @override
  void initState() {
    super.initState();
    LiquidGlassShaderCache.load().then((prog) {
      if (mounted && prog != null) {
        setState(() => _program = prog);
      }
    });
  }

  void _updateTouch(Offset localPos, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    setState(() {
      _touchNormalized = Offset(
        (localPos.dx / size.width).clamp(0.0, 1.0),
        (localPos.dy / size.height).clamp(0.0, 1.0),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final baseFill = widget.tintColor ?? p.cardFill;
    final radius = BorderRadius.circular(widget.borderRadius);

    final card = Listener(
      onPointerDown: (e) {
        final box = context.findRenderObject() as RenderBox?;
        if (box != null) _updateTouch(e.localPosition, box.size);
        setState(() => _pressAmount = 1.0);
      },
      onPointerMove: (e) {
        final box = context.findRenderObject() as RenderBox?;
        if (box != null) _updateTouch(e.localPosition, box.size);
      },
      onPointerUp: (_) => setState(() => _pressAmount = 0.0),
      onPointerCancel: (_) => setState(() => _pressAmount = 0.0),
      child: RepaintBoundary(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: p.shadowColor,
                blurRadius: 26,
                spreadRadius: -3,
                offset: const Offset(0, 12),
              ),
              BoxShadow(
                color: const Color(0xFF38BDF8)
                    .withValues(alpha: p.isDark ? 0.10 : 0.06),
                blurRadius: 16,
                spreadRadius: -6,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: widget.blurSigma,
                sigmaY: widget.blurSigma,
              ),
              child: Stack(
                fit: StackFit.passthrough,
                children: [
                  Container(
                    padding: widget.padding ?? const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          baseFill.withValues(
                            alpha: (baseFill.a * (p.isDark ? 1.25 : 1.35))
                                .clamp(0.0, 0.78),
                          ),
                          baseFill.withValues(
                            alpha: (baseFill.a * (p.isDark ? 0.78 : 0.68))
                                .clamp(0.0, 0.64),
                          ),
                        ],
                      ),
                    ),
                    child: widget.child,
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _LiquidRimPainter(
                          program: _program,
                          borderRadius: widget.borderRadius,
                          touchNormalized: _touchNormalized,
                          pressAmount: _pressAmount,
                          isDark: p.isDark,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.onTap == null) return card;
    return BouncyButton(
      onPressed: widget.onTap,
      borderRadius: widget.borderRadius,
      isGlassContainer: false,
      child: card,
    );
  }
}

class _LiquidRimPainter extends CustomPainter {
  final ui.FragmentProgram? program;
  final double borderRadius;
  final Offset touchNormalized;
  final double pressAmount;
  final bool isDark;

  const _LiquidRimPainter({
    required this.program,
    required this.borderRadius,
    required this.touchNormalized,
    required this.pressAmount,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(borderRadius));

    if (program != null) {
      final shader = program!.fragmentShader();
      shader.setFloat(0, size.width);
      shader.setFloat(1, size.height);
      shader.setFloat(2, touchNormalized.dx);
      shader.setFloat(3, touchNormalized.dy);
      shader.setFloat(4, pressAmount);
      shader.setFloat(5, borderRadius);
      shader.setFloat(6, 0.8);
      canvas.drawRRect(rrect, Paint()..shader = shader);
    } else if (pressAmount > 0) {
      final glareCenter = Offset(
        touchNormalized.dx * size.width,
        touchNormalized.dy * size.height,
      );
      final glarePaint = Paint()
        ..shader = ui.Gradient.radial(
          glareCenter,
          math.max(size.width, size.height) * 0.52,
          [
            Colors.white.withValues(alpha: 0.22 * pressAmount),
            Colors.transparent,
          ],
        );
      canvas.drawRRect(rrect, glarePaint);
    }

    final rimRect = rect.deflate(0.7);
    final rimRRect = RRect.fromRectAndRadius(
      rimRect,
      Radius.circular(math.max(0.0, borderRadius - 0.7)),
    );
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(size.width, size.height),
        [
          Colors.white.withValues(alpha: isDark ? 0.46 : 0.88),
          const Color(0xFF7DD3FC).withValues(alpha: isDark ? 0.26 : 0.42),
          Colors.white.withValues(alpha: isDark ? 0.10 : 0.24),
          Colors.white.withValues(alpha: isDark ? 0.24 : 0.46),
        ],
        const [0.0, 0.25, 0.68, 1.0],
      );
    canvas.drawRRect(rimRRect, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _LiquidRimPainter old) =>
      old.program != program ||
      old.touchNormalized != touchNormalized ||
      old.pressAmount != pressAmount ||
      old.isDark != isDark;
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
    this.borderRadius = 999,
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
    final disabled = widget.onPressed == null;
    final tint = widget.tintColor ?? const Color(0xFF007AFF);

    final content = widget.isGlassContainer
        ? RepaintBoundary(
            child: Opacity(
              opacity: disabled ? 0.45 : 1.0,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    padding: widget.padding ??
                        const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(widget.borderRadius),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          tint.withValues(alpha: 0.88),
                          tint.withValues(alpha: 0.72),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white
                            .withValues(alpha: p.isDark ? 0.36 : 0.70),
                        width: 1.3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: tint.withValues(alpha: p.isDark ? 0.42 : 0.30),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: widget.child,
                  ),
                ),
              ),
            ),
          )
        : Opacity(opacity: disabled ? 0.45 : 1.0, child: widget.child);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: disabled ? null : (_) => _animateTo(0.92),
      onTapUp: disabled
          ? null
          : (_) {
              _animateTo(1.0);
              if (widget.enableSound) {
                SfxService.instance.play(widget.sfx ?? AppSfx.tapClick);
              }
              widget.onPressed?.call();
            },
      onTapCancel: disabled ? null : () => _animateTo(1.0),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final scale = _controller.value.clamp(0.86, 1.09);
          final stretchX = scale + (1.0 - scale) * 0.24;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values(stretchX, scale, 1.0),
            child: child,
          );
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
                ? Colors.white.withValues(alpha: p.isDark ? 0.45 : 0.78)
                : p.specularEdge,
            width: 1.25,
          ),
          boxShadow: [
            if (selected)
              BoxShadow(
                color: activeColor.withValues(alpha: 0.30),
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
