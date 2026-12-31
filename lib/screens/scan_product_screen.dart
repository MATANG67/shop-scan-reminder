import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/product.dart';
import '../models/storage_item.dart';
import '../services/image_matcher.dart';
import '../services/notification_service.dart';
import '../services/product_repository.dart';
import '../services/sfx_service.dart';
import '../services/storage_repository.dart';
import '../theme/liquid_glass.dart';

class ScanProductScreen extends StatefulWidget {
  final Product product;
  final ProductRepository repository;

  const ScanProductScreen({
    super.key,
    required this.product,
    required this.repository,
  });

  @override
  State<ScanProductScreen> createState() => _ScanProductScreenState();
}

class _ScanProductScreenState extends State<ScanProductScreen> {
  final _storageRepo = StorageRepository();
  CameraController? _cameraController;
  late Product _product;
  StorageItem? _storageItem;
  bool _permissionDenied = false;
  bool _initializing = true;
  bool _scanning = false;
  MatchResult? _lastResult;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
    _loadStorageAndCamera();
  }

  Future<void> _loadStorageAndCamera() async {
    _storageItem = await _storageRepo.findForProduct(
      storageItemId: _product.storageItemId,
      productName: _product.name,
    );
    await _initCamera();
  }

  bool get _isOutOfStock =>
      _storageItem != null && _product.scanned >= _storageItem!.stockQuantity;

  Future<void> _initCamera() async {
    final status = await Permission.camera.request();
    if (!status.isGranted) {
      if (mounted) {
        setState(() {
          _permissionDenied = true;
          _initializing = false;
        });
      }
      return;
    }

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) {
          setState(() {
            _statusMessage = 'No camera found on this device.';
            _initializing = false;
          });
        }
        return;
      }
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (mounted) {
        setState(() {
          _cameraController = controller;
          _initializing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = 'Camera unavailable: $e';
          _initializing = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _captureAndVerify() async {
    if (_scanning || _product.isComplete || _isOutOfStock) return;
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    setState(() {
      _scanning = true;
      _statusMessage = null;
    });

    try {
      final file = await controller.takePicture();
      final bytes = await File(file.path).readAsBytes();

      final hasRef = _product.imagePath.isNotEmpty &&
          await File(_product.imagePath).exists();
      if (!hasRef) {
        SfxService.instance.playScanError();
        if (!mounted) return;
        setState(() {
          _lastResult = const MatchResult(score: 0.0, isMatch: false);
          _statusMessage =
              'No reference photo saved. Tap "Confirm Match" to count this scan.';
          _scanning = false;
        });
        return;
      }

      final result = await ImageMatcher.compareFiles(_product.imagePath, bytes);
      if (result.isMatch) {
        await _recordVerifiedScan(result);
      } else {
        SfxService.instance.playScanError();
        if (!mounted) return;
        setState(() {
          _lastResult = result;
          _statusMessage =
              'Different product (${result.percentage}% match) — Scan "${_product.name}" again.';
          _scanning = false;
        });
      }
    } catch (e) {
      SfxService.instance.playScanError();
      if (mounted) {
        setState(() {
          _statusMessage = 'Scan error: $e';
          _scanning = false;
        });
      }
    }
  }

  Future<void> _recordVerifiedScan(MatchResult result) async {
    if (_isOutOfStock) {
      SfxService.instance.playScanError();
      if (mounted) {
        setState(() {
          _scanning = false;
          _statusMessage =
              'You are out of stock! You have only ${_storageItem!.stockQuantity} ${_product.name}.';
        });
      }
      return;
    }

    final updated = await widget.repository.incrementScan(_product.id);
    if (updated != null && updated.isComplete) {
      await NotificationService.instance.cancelForProduct(updated.id);
      SfxService.instance.playSuccess();
    } else {
      SfxService.instance.playScanMatch();
    }
    if (!mounted) return;
    setState(() {
      if (updated != null) _product = updated;
      _lastResult = result;
      if (_isOutOfStock) {
        _statusMessage =
            'Stopped at ${_product.scanned}: You are out of stock, you have only ${_storageItem!.stockQuantity} ${_product.name}!';
      } else if (result.isManual) {
        _statusMessage =
            'Manually Confirmed! Scanned ${_product.scanned}/${_product.quantity}';
      } else {
        _statusMessage =
            'Verified (${result.percentage}% match)! Scanned ${_product.scanned}/${_product.quantity}';
      }
      _scanning = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final hasRef =
        _product.imagePath.isNotEmpty && File(_product.imagePath).existsSync();

    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                LiquidGlassCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      BouncyButton(
                        onPressed: () => Navigator.of(context).pop(),
                        padding: const EdgeInsets.all(8),
                        tintColor: const Color(0xFF475569),
                        child: const Icon(
                          Icons.arrow_back_ios_new,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _product.name,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              _storageItem != null
                                  ? 'Storage: ${_storageItem!.stockQuantity} available'
                                  : (_product.tag.trim().isNotEmpty
                                      ? _product.tag
                                      : 'Order scan'),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ScanProgressRing(
                        scanned: _product.scanned,
                        quantity: _product.quantity,
                        size: 50,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: _buildCameraBody(p),
                        ),
                      ),
                      if (hasRef)
                        Positioned(
                          top: 14,
                          right: 14,
                          child: LiquidGlassCard(
                            padding: const EdgeInsets.all(6),
                            borderRadius: 18,
                            child: Column(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.file(
                                    File(_product.imagePath),
                                    width: 68,
                                    height: 68,
                                    fit: BoxFit.cover,
                                    cacheWidth: 160,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Target',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: p.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (_statusMessage != null)
                        Positioned(
                          left: 14,
                          right: 14,
                          bottom: 14,
                          child: LiquidGlassCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            tintColor: _isOutOfStock
                                ? const Color(0xFFEF4444)
                                    .withValues(alpha: 0.30)
                                : (_lastResult?.isMatch == true
                                    ? const Color(0xFF10B981)
                                        .withValues(alpha: 0.28)
                                    : p.cardFillStrong),
                            child: Text(
                              _statusMessage!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (_isOutOfStock)
                  LiquidGlassCard(
                    tintColor: const Color(0xFFEF4444).withValues(alpha: 0.25),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: p.isDark
                              ? const Color(0xFFFCA5A5)
                              : const Color(0xFFB91C1C),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Out of Stock! You have only ${_storageItem!.stockQuantity} ${_product.name} in storage.',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: p.dangerText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (_product.isComplete)
                  LiquidGlassCard(
                    tintColor: const Color(0xFF10B981).withValues(alpha: 0.25),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: p.isDark
                              ? const Color(0xFF6EE7B7)
                              : const Color(0xFF059669),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'All ${_product.quantity} scanned!',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: p.successText,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: BouncyButton(
                          onPressed: _scanning ? null : _captureAndVerify,
                          sfx: AppSfx.tapClick,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _scanning ? Icons.hourglass_top : Icons.camera,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _scanning ? 'Verifying...' : 'Scan & Verify',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_lastResult != null && !_lastResult!.isMatch) ...[
                        const SizedBox(width: 10),
                        BouncyButton(
                          onPressed: () => _recordVerifiedScan(
                            const MatchResult(
                              score: 0.0,
                              isMatch: true,
                              isManual: true,
                            ),
                          ),
                          tintColor: const Color(0xFF10B981),
                          sfx: AppSfx.scanMatch,
                          child: const Text(
                            'Confirm Match',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCameraBody(GlassPalette p) {
    if (_initializing) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_permissionDenied) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: LiquidGlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.camera_alt_outlined,
                  size: 44,
                  color: Color(0xFF007AFF),
                ),
                const SizedBox(height: 12),
                Text(
                  'Camera permission is needed to scan and verify products.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                BouncyButton(
                  onPressed: openAppSettings,
                  child: const Text(
                    'Open App Settings',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return Center(
        child: Text(
          _statusMessage ?? 'Camera not ready',
          style: TextStyle(color: p.textPrimary),
        ),
      );
    }
    return CameraPreview(_cameraController!);
  }
}
