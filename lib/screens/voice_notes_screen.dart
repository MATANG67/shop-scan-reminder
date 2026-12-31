import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';
import '../models/voice_note.dart';
import '../services/sfx_service.dart';
import '../services/voice_note_repository.dart';
import '../theme/liquid_glass.dart';

class VoiceNotesScreen extends StatefulWidget {
  final VoiceNoteRepository repository;

  const VoiceNotesScreen({super.key, required this.repository});

  @override
  State<VoiceNotesScreen> createState() => _VoiceNotesScreenState();
}

class _VoiceNotesScreenState extends State<VoiceNotesScreen> {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();

  List<VoiceNote> _notes = [];
  bool _loading = true;
  bool _recording = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;
  String? _playingId;
  String? _status;
  StreamSubscription<void>? _playerCompleteSub;

  @override
  void initState() {
    super.initState();
    _load();
    _playerCompleteSub = _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingId = null);
    });
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _playerCompleteSub?.cancel();
    _recorder.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final list = await widget.repository.loadNotes();
    if (mounted) {
      setState(() {
        _notes = list;
        _loading = false;
      });
    }
  }

  Future<void> _toggleRecording() async {
    if (_recording) {
      _recordTimer?.cancel();
      final path = await _recorder.stop();
      final duration = _recordSeconds;
      setState(() {
        _recording = false;
        _recordSeconds = 0;
      });
      if (path != null && path.isNotEmpty) {
        final note = VoiceNote(
          id: const Uuid().v4(),
          title: 'Shop Voice #${_notes.length + 1}',
          filePath: path,
          durationSeconds: duration,
        );
        await widget.repository.saveNote(note);
        SfxService.instance.playSuccess();
        await _load();
      }
      return;
    }

    final perm = await Permission.microphone.request();
    if (!perm.isGranted) {
      SfxService.instance.playScanError();
      if (mounted) {
        setState(() {
          _status = 'Microphone permission needed to record voice notes.';
        });
      }
      return;
    }

    final dir = await getApplicationDocumentsDirectory();
    final voiceDir = Directory('${dir.path}/voice_notes');
    if (!await voiceDir.exists()) await voiceDir.create(recursive: true);
    final filePath = '${voiceDir.path}/${const Uuid().v4()}.m4a';

    await _recorder.start(const RecordConfig(), path: filePath);
    SfxService.instance.playToggle();
    _recordTimer?.cancel();
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _recordSeconds++);
    });
    setState(() {
      _recording = true;
      _recordSeconds = 0;
      _status = null;
    });
  }

  Future<void> _togglePlay(VoiceNote note) async {
    if (_playingId == note.id) {
      await _player.stop();
      setState(() => _playingId = null);
      return;
    }
    if (!File(note.filePath).existsSync()) {
      SfxService.instance.playScanError();
      setState(() => _status = 'Audio file not found.');
      return;
    }
    await _player.stop();
    await _player.play(DeviceFileSource(note.filePath));
    setState(() => _playingId = note.id);
  }

  String _formatDuration(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: LiquidGlassCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Voice Notes',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Quick voice memos for stock & orders',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      BouncyButton(
                        onPressed: _toggleRecording,
                        tintColor: _recording
                            ? const Color(0xFFEF4444)
                            : const Color(0xFF007AFF),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _recording ? Icons.stop_rounded : Icons.mic,
                              color: Colors.white,
                              size: 20,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _recording
                                  ? 'Stop ${_formatDuration(_recordSeconds)}'
                                  : 'Record',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (_status != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _status!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFEF4444),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (_loading)
          const SliverFillRemaining(
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_notes.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: LiquidGlassCard(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.graphic_eq_rounded,
                        size: 48,
                        color: Color(0xFF007AFF),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No voice notes yet',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tap Record to save quick hands-free shop reminders.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: p.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
            sliver: SliverList.separated(
              itemCount: _notes.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final note = _notes[index];
                final playing = _playingId == note.id;
                return LiquidGlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      BouncyButton(
                        onPressed: () => _togglePlay(note),
                        padding: const EdgeInsets.all(12),
                        tintColor: playing
                            ? const Color(0xFF10B981)
                            : const Color(0xFF007AFF),
                        child: Icon(
                          playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              note.title,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Duration ${_formatDuration(note.durationSeconds)}',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () async {
                          if (_playingId == note.id) {
                            await _player.stop();
                            _playingId = null;
                          }
                          await widget.repository.deleteNote(note.id);
                          SfxService.instance.playDelete();
                          await _load();
                        },
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Color(0xFFEF4444),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
