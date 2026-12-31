import 'package:flutter/material.dart';
import '../services/pin_security_service.dart';
import '../services/sfx_service.dart';
import '../theme/liquid_glass.dart';

class PinLockScreen extends StatefulWidget {
  final PinSecurityService securityService;
  final VoidCallback onUnlocked;

  const PinLockScreen({
    super.key,
    required this.securityService,
    required this.onUnlocked,
  });

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  String _entered = '';
  bool _error = false;

  Future<void> _onDigit(String d) async {
    if (_entered.length >= 4) return;
    setState(() {
      _error = false;
      _entered += d;
    });
    if (_entered.length == 4) {
      final ok = await widget.securityService.verifyPin(_entered);
      if (ok) {
        SfxService.instance.playSuccess();
        widget.onUnlocked();
      } else if (mounted) {
        SfxService.instance.playScanError();
        setState(() {
          _error = true;
          _entered = '';
        });
      }
    }
  }

  void _onBackspace() {
    if (_entered.isEmpty) return;
    setState(() {
      _error = false;
      _entered = _entered.substring(0, _entered.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: LiquidGlassCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 44,
                      color: Color(0xFF007AFF),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Shop Security Lock',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _error ? 'Wrong PIN, try again' : 'Enter 4-digit shop PIN',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: _error ? const Color(0xFFEF4444) : p.textMuted,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(4, (i) {
                        final filled = i < _entered.length;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: filled
                                ? (_error
                                    ? const Color(0xFFEF4444)
                                    : const Color(0xFF007AFF))
                                : p.chipSurface,
                            border: Border.all(
                              color: const Color(0xFF007AFF)
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: 240,
                      child: Wrap(
                        spacing: 16,
                        runSpacing: 14,
                        alignment: WrapAlignment.center,
                        children: [
                          for (final d in [
                            '1',
                            '2',
                            '3',
                            '4',
                            '5',
                            '6',
                            '7',
                            '8',
                            '9',
                          ])
                            _PinKey(label: d, onTap: () => _onDigit(d)),
                          const SizedBox(width: 64, height: 56),
                          _PinKey(label: '0', onTap: () => _onDigit('0')),
                          SizedBox(
                            width: 64,
                            height: 56,
                            child: BouncyButton(
                              onPressed: _onBackspace,
                              tintColor: const Color(0xFF64748B),
                              padding: EdgeInsets.zero,
                              child: const Center(
                                child: Icon(
                                  Icons.backspace_outlined,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinKey extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PinKey({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    return SizedBox(
      width: 64,
      height: 56,
      child: BouncyButton(
        onPressed: onTap,
        isGlassContainer: false,
        borderRadius: 18,
        child: LiquidGlassCard(
          borderRadius: 18,
          padding: EdgeInsets.zero,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
