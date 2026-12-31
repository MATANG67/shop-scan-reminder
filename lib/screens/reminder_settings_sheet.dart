import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../services/background_reminder_worker.dart';
import '../services/backup_service.dart';
import '../services/notification_service.dart';
import '../services/pin_security_service.dart';
import '../services/sfx_service.dart';
import '../services/theme_controller.dart';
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
  bool _sfxEnabled = SfxService.instance.isEnabled;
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
    await SfxService.instance.init();
    if (mounted) {
      setState(() {
        _enabled = enabled;
        _intervalMinutes = interval;
        _pinEnabled = pinEnabled;
        _sfxEnabled = SfxService.instance.isEnabled;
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
      SfxService.instance.playScanError();
      setState(() {
        _feedback =
            'Notification permission denied. Enable notifications in Android Settings.';
      });
      return;
    }
    final count = await BackgroundReminderWorker.sendRemindersNow();
    SfxService.instance.playSuccess();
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
      SfxService.instance.playScanError();
      setState(() => _feedback = 'Enter a 4-digit number for Shop PIN.');
      return;
    }
    await _pinService.setPin(pin);
    _pinController.clear();
    SfxService.instance.playSuccess();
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
      SfxService.instance.playSuccess();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(zipFile.path)],
          subject: 'Moneyzment Backup ZIP',
          text:
              'Moneyzment backup ZIP. Import this file on your new phone in Settings -> Backup & Restore.',
        ),
      );
      if (mounted) {
        setState(() {
          _busyBackup = false;
          _feedback = 'Backup ZIP ready! Save or send it to your new phone.';
        });
      }
    } catch (e) {
      SfxService.instance.playScanError();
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
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['zip'],
      );
      if (picked == null) {
        if (mounted) setState(() => _busyBackup = false);
        return;
      }
      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) {
        SfxService.instance.playScanError();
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
      SfxService.instance.playSuccess();
      if (mounted) {
        setState(() {
          _busyBackup = false;
          _feedback =
              'Restored ${restored.keysCount} data sets & ${restored.filesCount} media files!';
        });
      }
    } catch (e) {
      SfxService.instance.playScanError();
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
    final p = GlassPalette.of(context);
    return LiquidSheetContainer(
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
                        color: p.handleBar,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Settings, Theme & Backup',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  LiquidGlassCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.palette_outlined,
                              color: Color(0xFF007AFF),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Appearance & Sound Effects',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                                color: p.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        AnimatedBuilder(
                          animation: ThemeController.instance,
                          builder: (context, _) {
                            final mode = ThemeController.instance.mode;
                            return Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                LiquidGlassPill(
                                  label: '☀️ Light',
                                  selected: mode == ThemeMode.light,
                                  onTap: () => ThemeController.instance
                                      .setMode(ThemeMode.light),
                                ),
                                LiquidGlassPill(
                                  label: '🌙 Dark Glass',
                                  selected: mode == ThemeMode.dark,
                                  onTap: () => ThemeController.instance
                                      .setMode(ThemeMode.dark),
                                ),
                                LiquidGlassPill(
                                  label: '📱 Auto',
                                  selected: mode == ThemeMode.system,
                                  onTap: () => ThemeController.instance
                                      .setMode(ThemeMode.system),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 6),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'UI Sound Effects',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            'Crisp click, shutter opening & scan alerts',
                            style: TextStyle(fontSize: 12, color: p.textMuted),
                          ),
                          value: _sfxEnabled,
                          onChanged: (val) async {
                            setState(() => _sfxEnabled = val);
                            await SfxService.instance.setEnabled(val);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  LiquidGlassCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.devices_rounded,
                              color: Color(0xFF007AFF),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Transfer to Another Device (ZIP)',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                  color: p.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Export all products, storage, Udhar, bills, notes, voice & QR into a ZIP file, then import on your new phone.',
                          style: TextStyle(fontSize: 12, color: p.textMuted),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: BouncyButton(
                                onPressed: _busyBackup ? null : _exportZip,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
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
                                onPressed: _busyBackup ? null : _importZip,
                                tintColor: const Color(0xFF10B981),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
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
                      title: Text(
                        'Auto Scan Reminders',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'Notify when any product is unscanned or partial',
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                      value: _enabled,
                      onChanged: (val) async {
                        SfxService.instance.playToggle();
                        setState(() => _enabled = val);
                        await BackgroundReminderWorker.setEnabled(val);
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Reminder Frequency (5 min – 2 hr)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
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
                  const SizedBox(height: 14),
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
                  const SizedBox(height: 16),
                  LiquidGlassCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.lock_outline_rounded,
                              color: Color(0xFF007AFF),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _pinEnabled
                                    ? 'Shop PIN Lock: Enabled'
                                    : 'Shop PIN Lock: Off',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                  color: p.textPrimary,
                                ),
                              ),
                            ),
                            if (_pinEnabled)
                              TextButton(
                                onPressed: () async {
                                  SfxService.instance.playDelete();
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
                                style: TextStyle(color: p.textPrimary),
                                decoration: glassInputDecoration(
                                  context,
                                  label: '4-digit PIN',
                                ).copyWith(counterText: '', isDense: true),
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
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
