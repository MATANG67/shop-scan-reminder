import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../services/message_templates.dart';
import '../services/nano_banana_service.dart';
import '../services/sfx_service.dart';
import '../theme/liquid_glass.dart';

class NanoBananaStudioSheet extends StatefulWidget {
  final String? initialPrompt;
  final String? shareCaption;

  const NanoBananaStudioSheet({
    super.key,
    this.initialPrompt,
    this.shareCaption,
  });

  @override
  State<NanoBananaStudioSheet> createState() => _NanoBananaStudioSheetState();
}

class _NanoBananaStudioSheetState extends State<NanoBananaStudioSheet> {
  late final TextEditingController _promptController;
  bool _generating = false;
  File? _generatedImage;
  String? _error;

  @override
  void initState() {
    super.initState();
    _promptController = TextEditingController(
      text: widget.initialPrompt ??
          MessageTemplates.nanoBananaPresets.first.prompt,
    );
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    if (_generating) return;
    setState(() {
      _generating = true;
      _error = null;
    });

    try {
      final result =
          await NanoBananaService.instance.generateImage(_promptController.text);
      SfxService.instance.playSuccess();
      if (mounted) {
        setState(() {
          _generatedImage = result.imageFile;
          _generating = false;
        });
      }
    } catch (e) {
      SfxService.instance.playScanError();
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
          _generating = false;
        });
      }
    }
  }

  Future<void> _shareImage() async {
    final file = _generatedImage;
    if (file == null || !await file.exists()) return;
    SfxService.instance.playSuccess();
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: widget.shareCaption?.trim().isNotEmpty == true
            ? widget.shareCaption!.trim()
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    return LiquidSheetContainer(
      child: SingleChildScrollView(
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
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  color: Color(0xFF007AFF),
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'AI Poster Studio',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: p.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1).withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'BETA',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: p.isDark
                          ? const Color(0xFFA5B4FC)
                          : const Color(0xFF4338CA),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Pick a readymade prompt or write your own, then share directly to WhatsApp.',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: p.textMuted,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: MessageTemplates.nanoBananaPresets.length,
                separatorBuilder: (c, i) => const SizedBox(width: 8),
                itemBuilder: (c, i) {
                  final preset = MessageTemplates.nanoBananaPresets[i];
                  final selected =
                      _promptController.text.trim() == preset.prompt;
                  return Center(
                    child: LiquidGlassPill(
                      label: preset.label,
                      selected: selected,
                      onTap: () {
                        setState(() {
                          _promptController.text = preset.prompt;
                        });
                      },
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _promptController,
              maxLines: 3,
              style: TextStyle(color: p.textPrimary),
              onChanged: (_) => setState(() {}),
              decoration: glassInputDecoration(
                context,
                label: 'Custom Image Prompt',
                hint: 'Describe your offer, campaign, or reminder poster...',
              ),
            ),
            const SizedBox(height: 12),
            BouncyButton(
              onPressed: _generating ? null : _generate,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_generating)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  else
                    const Icon(
                      Icons.auto_awesome,
                      color: Colors.white,
                      size: 18,
                    ),
                  const SizedBox(width: 8),
                  Text(
                    _generating ? 'Generating Poster...' : 'Generate Image',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              LiquidGlassCard(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _error!,
                  style: TextStyle(
                    color: p.dangerText,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
            if (_generatedImage != null) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Image.file(
                  _generatedImage!,
                  height: 240,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 12),
              BouncyButton(
                onPressed: _shareImage,
                tintColor: const Color(0xFF10B981),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.send_rounded, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Send on WhatsApp / Apps',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
