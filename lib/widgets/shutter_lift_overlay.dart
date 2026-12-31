import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/sfx_service.dart';
import '../theme/liquid_glass.dart';

class ShutterLiftOverlay extends StatefulWidget {
  final Widget child;
  final bool enabled;

  const ShutterLiftOverlay({
    super.key,
    required this.child,
    this.enabled = true,
  });

  @override
  State<ShutterLiftOverlay> createState() => _ShutterLiftOverlayState();
}

class _ShutterLiftOverlayState extends State<ShutterLiftOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;
  late final Animation<double> _logoScale;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _slide = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(0, -1.08),
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInBack,
    ));
    _fade = Tween<double>(begin: 1.0, end: 0.0).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.55, 1.0, curve: Curves.easeOut),
    ));
    _logoScale = Tween<double>(begin: 1.0, end: 0.90).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));

    if (!widget.enabled) {
      _dismissed = true;
    } else {
      Future.delayed(const Duration(milliseconds: 620), _liftShutter);
    }
  }

  Future<void> _liftShutter() async {
    if (!mounted || _dismissed) return;
    SfxService.instance.playShutterOpen();
    await _controller.forward();
    if (mounted) {
      setState(() => _dismissed = true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning 👋🏻';
    if (hour < 17) return 'Good Afternoon 👋🏻';
    return 'Good Evening 👋🏻';
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return widget.child;
    final p = GlassPalette.of(context);

    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: GestureDetector(
            onTap: _liftShutter,
            child: FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: ClipRRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: p.isDark
                              ? [
                                  const Color(0xFF0A1124).withValues(alpha: 0.96),
                                  const Color(0xFF151232).withValues(alpha: 0.94),
                                  const Color(0xFF070D19).withValues(alpha: 0.92),
                                ]
                              : [
                                  const Color(0xFFE0EEFF).withValues(alpha: 0.95),
                                  const Color(0xFFF3EBFF).withValues(alpha: 0.93),
                                  Colors.white.withValues(alpha: 0.90),
                                ],
                        ),
                      ),
                      child: SafeArea(
                        child: ScaleTransition(
                          scale: _logoScale,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0.78, end: 1.0),
                                duration: const Duration(milliseconds: 520),
                                curve: Curves.elasticOut,
                                builder: (context, s, child) =>
                                    Transform.scale(scale: s, child: child),
                                child: Container(
                                  width: 118,
                                  height: 118,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(30),
                                    border: Border.all(
                                      color: p.specularEdge,
                                      width: 1.6,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF007AFF)
                                            .withValues(alpha: 0.28),
                                        blurRadius: 30,
                                        offset: const Offset(0, 12),
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(30),
                                    child: Image.asset(
                                      'assets/images/logo.png',
                                      fit: BoxFit.cover,
                                      errorBuilder: (c, e, s) => const Icon(
                                        Icons.storefront_rounded,
                                        size: 64,
                                        color: Color(0xFF007AFF),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 22),
                              Text(
                                'Moneyzment',
                                style: TextStyle(
                                  fontSize: 34,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.9,
                                  color: p.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _greeting(),
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w600,
                                  color: p.textMuted,
                                ),
                              ),
                              const SizedBox(height: 30),
                              Container(
                                width: 58,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: p.handleBar,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
