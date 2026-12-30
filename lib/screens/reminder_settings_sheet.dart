import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/background_reminder_worker.dart';
import '../services/notification_service.dart';
import '../theme/liquid_glass.dart';

class ReminderSettingsSheet extends StatefulWidget {
  const ReminderSettingsSheet({super.key});

  @override
  State<ReminderSettingsSheet> createState() => _ReminderSettingsSheetState();
}

class _ReminderSettingsSheetState extends State<ReminderSettingsSheet> {
  bool _enabled = true;
  int _intervalMinutes = 30;
  bool _loading = true;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final enabled = await BackgroundReminderWorker.isEnabled();
    final interval = await BackgroundReminderWorker.getIntervalMinutes();
    if (mounted) {
      setState(() {
        _enabled = enabled;
        _intervalMinutes = interval;
        _loading = false;
      });
    }
  }

  String _formatInterval(int min) {
    if (min < 60) return '$min min';
    final hrs = min ~/ 60;
    return hrs == 1 ? '1 hr' : '$hrs hr';
  }

  Future<void> _sendNow() async {
    final granted = await NotificationService.instance.requestPermission();
    if (!granted && mounted) {
      setState(() {
        _feedback =
            'Notification permission denied. Enable notifications in Android Settings.';
      });
      return;
    }
    final count = await BackgroundReminderWorker.sendRemindersNow();
    if (mounted) {
      setState(() {
        _feedback = count == 0
            ? 'All products are fully scanned — nothing to remind!'
            : 'Sent $count reminder notification${count == 1 ? '' : 's'}!';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.8),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.85),
              width: 1.4,
            ),
          ),
          child: _loading
              ? const SizedBox(
                  height: 160,
                  child: Center(child: CircularProgressIndicator()),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Reminder Settings',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 14),
                    LiquidGlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Auto Scan Reminders',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        subtitle: const Text(
                          'Notify when any product is unscanned or partial',
                          style: TextStyle(fontSize: 12),
                        ),
                        value: _enabled,
                        onChanged: (val) async {
                          setState(() => _enabled = val);
                          await BackgroundReminderWorker.setEnabled(val);
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Reminder Frequency',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: BackgroundReminderWorker.supportedIntervalsMinutes
                          .map(
                            (min) => LiquidGlassPill(
                              label: _formatInterval(min),
                              selected: _intervalMinutes == min,
                              onTap: () async {
                                setState(() => _intervalMinutes = min);
                                await BackgroundReminderWorker
                                    .setIntervalMinutes(min);
                              },
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 18),
                    BouncyButton(
                      onPressed: _sendNow,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.notifications_active, color: Colors.white),
                          SizedBox(width: 8),
                          Text(
                            'Send Reminder Now',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_feedback != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _feedback!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
