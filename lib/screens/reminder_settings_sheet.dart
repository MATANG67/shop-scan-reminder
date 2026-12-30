import 'dart:io';
import 'dart:ui';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../services/background_reminder_worker.dart';
import '../services/backup_service.dart';
import '../services/notification_service.dart';
import '../services/pin_security_service.dart';
import '../theme/liquid_glass.dart';

class ReminderSettingsSheet extends StatefulWidget {
  final VoidCallback? onBackupRestored;

  const ReminderSettingsSheet({super.key, this.onBackupRestored});

  @override
  State<ReminderSettingsSheet> createState() => _ReminderSettingsSheetState();
}

class _ReminderSettingsSheetState extends State<ReminderSettingsSheet> {
  final _pinService = PinSecurityService();
  final _pinController = TextEditingController();
  bool _enabled = true;
  int _intervalMinutes = 10;
  bool _pinEnabled = false;
  bool _loading = true;
  bool _busyBackup = false;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final enabled = await BackgroundReminderWorker.isEnabled();
    final interval = await BackgroundReminderWorker.getIntervalMinutes();
    final pinEnabled = await _pinService.isPinEnabled();
    if (mounted) {
      setState(() {
        _enabled = enabled;
        _intervalMinutes = interval;
        _pinEnabled = pinEnabled;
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

  Future<void> _savePin() async {
    final pin = _pinController.text.trim();
    if (pin.length != 4 || int.tryParse(pin) == null) {
      setState(() => _feedback = 'Enter a 4-digit number for Shop PIN.');
      return;
    }
    await _pinService.setPin(pin);
    _pinController.clear();
    if (mounted) {
      setState(() {
        _pinEnabled = true;
        _feedback = '4-digit Shop Security PIN enabled!';
      });
    }
  }

  Future<void> _exportZip() async {
    if (_busyBackup) return;
    setState(() {
      _busyBackup = true;
      _feedback = 'Creating backup ZIP...';
    });
    try {
      final zipFile = await BackupService.exportBackupZipFile();
      await Share.shareXFiles(
        [XFile(zipFile.path)],
        subject: 'Shop Scan Backup ZIP',
        text:
            'Shop Scan Reminder backup ZIP. Import this file on your new phone in Settings -> Backup & Restore.',
      );
      if (mounted) {
        setState(() {
          _busyBackup = false;
          _feedback = 'Backup ZIP ready! Save or send it to your new phone.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busyBackup = false;
          _feedback = 'Export failed: $e';
        });
      }
    }
  }

  Future<void> _importZip() async {
    if (_busyBackup) return;
    setState(() {
      _busyBackup = true;
      _feedback = 'Select backup .zip file...';
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zip'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) {
        if (mounted) setState(() => _busyBackup = false);
        return;
      }
      final picked = result.files.first;
      final bytes = picked.bytes ??
          (picked.path != null ? await File(picked.path!).readAsBytes() : null);
      if (bytes == null || bytes.isEmpty) {
        if (mounted) {
          setState(() {
            _busyBackup = false;
            _feedback = 'Could not read selected ZIP file.';
          });
        }
        return;
      }
      final restored = await BackupService.importBackupZipBytes(bytes);
      widget.onBackupRestored?.call();
      if (mounted) {
        setState(() {
          _busyBackup = false;
          _feedback =
              'Restored ${restored.keysCount} data sets & ${restored.filesCount} media files!';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busyBackup = false;
          _feedback = 'Import failed: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.86),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(32)),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.88),
                width: 1.4,
              ),
            ),
            child: _loading
                ? const SizedBox(
                    height: 160,
                    child: Center(child: CircularProgressIndicator()),
                  )
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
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
                          'Settings, Security & Backup',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 14),
                        LiquidGlassCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.devices_rounded,
                                      color: Color(0xFF007AFF)),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Transfer to Another Device (ZIP)',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14.5,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Export all products, storage, Udhar, bills, notes, voice & QR into a ZIP file, then import on your new phone.',
                                style: TextStyle(
                                    fontSize: 12, color: Color(0xFF475569)),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: BouncyButton(
                                      onPressed:
                                          _busyBackup ? null : _exportZip,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 10),
                                      child: const Text(
                                        'Export ZIP',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: BouncyButton(
                                      onPressed:
                                          _busyBackup ? null : _importZip,
                                      tintColor: const Color(0xFF10B981),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 10),
                                      child: const Text(
                                        'Import ZIP',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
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
                        const SizedBox(height: 12),
                        const Text(
                          'Reminder Frequency (5 min – 2 hr)',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF334155),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: BackgroundReminderWorker
                              .supportedIntervalsMinutes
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
                        const SizedBox(height: 14),
                        BouncyButton(
                          onPressed: _sendNow,
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.notifications_active,
                                  color: Colors.white),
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
                        const SizedBox(height: 16),
                        LiquidGlassCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.lock_outline_rounded,
                                      color: Color(0xFF007AFF)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _pinEnabled
                                          ? 'Shop PIN Lock: Enabled'
                                          : 'Shop PIN Lock: Off',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14.5,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                  ),
                                  if (_pinEnabled)
                                    TextButton(
                                      onPressed: () async {
                                        await _pinService.clearPin();
                                        if (mounted) {
                                          setState(() {
                                            _pinEnabled = false;
                                            _feedback = 'Shop PIN disabled.';
                                          });
                                        }
                                      },
                                      child: const Text('Disable'),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _pinController,
                                      maxLength: 4,
                                      obscureText: true,
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(
                                        hintText: '4-digit PIN',
                                        counterText: '',
                                        isDense: true,
                                        filled: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  BouncyButton(
                                    onPressed: _savePin,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    child: Text(
                                      _pinEnabled ? 'Change PIN' : 'Set PIN',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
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
        ),
      ),
    );
  }
}
