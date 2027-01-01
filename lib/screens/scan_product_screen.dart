import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';
import '../models/product.dart';
import '../models/shop_ops.dart';
import '../models/storage_item.dart';
import '../services/image_matcher.dart';
import '../services/notification_service.dart';
import '../services/product_repository.dart';
import '../services/sfx_service.dart';
import '../services/shop_ops_repository.dart';
import '../services/shop_pulse_service.dart';
import '../services/storage_repository.dart';
import '../theme/liquid_glass.dart';

class ScanProductScreen extends StatefulWidget {
  final Product? product;
  final ProductRepository? repository;
  final StorageItem? storageItem;
  final StorageRepository? storageRepository;

  const ScanProductScreen({
    super.key,
    required Product this.product,
    required ProductRepository this.repository,
  })  : storageItem = null,
        storageRepository = null;

  const ScanProductScreen.warehouse({
    super.key,
    required StorageItem this.storageItem,
    required StorageRepository this.storageRepository,
  })  : product = null,
        repository = null;

  @override
  State<ScanProductScreen> createState() => _ScanProductScreenState();
}

class _ScanProductScreenState extends State<ScanProductScreen> {
  final _storageRepo = StorageRepository();
  final _opsRepo = ShopOpsRepository();
  CameraController? _cameraController;
  Product? _product;
  StorageItem? _storageItem;
  bool _permissionDenied = false;
  bool _initializing = true;
  bool _scanning = false;
  MatchResult? _lastResult;
  bool _noRefPhoto = false;
  String? _statusMessage;

  bool get _isWarehouseMode => widget.storageItem != null;

  String get _itemName =>
      _isWarehouseMode ? _storageItem!.name : _product!.name;

  String get _refImagePath =>
      _isWarehouseMode ? _storageItem!.imagePath : _product!.imagePath;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
    _storageItem = widget.storageItem;
    _loadStorageAndCamera();
  }

  Future<void> _loadStorageAndCamera() async {
    if (!_isWarehouseMode && _product != null) {
      _storageItem = await _storageRepo.findForProduct(
        storageItemId: _product!.storageItemId,
        productName: _product!.name,
      );
    }
    await _initCamera();
  }

  bool get _isOutOfStock =>
      !_isWarehouseMode &&
      _storageItem != null &&
      _storageItem!.stockQuantity <= 0;

  bool get _isOrderComplete =>
      !_isWarehouseMode && _product != null && _product!.isComplete;

  bool get _canConfirmManual {
    if (_noRefPhoto) return true;
    final res = _lastResult;
    if (res == null || res.isMatch) return false;
    return ImageMatcher.canManualConfirm(res);
  }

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
    if (_scanning || _isOrderComplete || _isOutOfStock) return;
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    SfxService.instance.playCameraShutter();
    setState(() {
      _scanning = true;
      _noRefPhoto = false;
      _statusMessage = null;
    });

    try {
      final file = await controller.takePicture();
      final bytes = await File(file.path).readAsBytes();

      final refPath = _refImagePath;
      final hasRef = refPath.isNotEmpty && await File(refPath).exists();
      if (!hasRef) {
        SfxService.instance.playScanError();
        if (!mounted) return;
        setState(() {
          _noRefPhoto = true;
          _lastResult = const MatchResult(score: 0.0, isMatch: false);
          _statusMessage =
              'No reference photo saved. Tap "Confirm Match" to count this scan.';
          _scanning = false;
        });
        return;
      }

      final result = await ImageMatcher.compareFiles(refPath, bytes);
      if (result.isMatch) {
        await _recordVerifiedScan(result);
      } else {
        SfxService.instance.playScanError();
        if (!mounted) return;
        final pct = result.percentage;
        setState(() {
          _lastResult = result;
          if (pct < ImageMatcher.minManualConfirmPercentage) {
            _statusMessage =
                'Rejected ($pct% < 35%): Not "$_itemName". Confirm Match is disabled.';
          } else {
            _statusMessage =
                'Partial match ($pct%) — Scan "$_itemName" clearer or tap Confirm Match.';
          }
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
    if (_isWarehouseMode) {
      final current = _storageItem!;
      final nextStock = current.stockQuantity + 1;
      final updated = current.copyWith(stockQuantity: nextStock);
      await (widget.storageRepository ?? _storageRepo).saveItem(updated);
      await ShopPulseService.instance.recordScan(isWarehouse: true);
      SfxService.instance.playScanMatch();
      if (!mounted) return;
      setState(() {
        _storageItem = updated;
        _lastResult = result;
        _noRefPhoto = false;
        _statusMessage = result.isManual
            ? 'Warehouse Stock Confirmed! In Storage: $nextStock'
            : 'Warehouse Verified (${result.percentage}% match)! Stock: $nextStock';
        _scanning = false;
      });
      return;
    }

    // Refresh linked storage item before decrementing
    final latestStorage = await _storageRepo.findForProduct(
      storageItemId: _product!.storageItemId,
      productName: _product!.name,
    );
    if (latestStorage != null) {
      _storageItem = latestStorage;
    }

    if (_storageItem != null && _storageItem!.stockQuantity <= 0) {
      SfxService.instance.playScanError();
      if (mounted) {
        setState(() {
          _scanning = false;
          _statusMessage =
              'Out of stock! 0 ${_storageItem!.name} left in Storage.';
        });
      }
      return;
    }

    final updated = await widget.repository!.incrementScan(_product!.id);
    double profitDelta = 0.0;
    StorageItem? updatedStorage;
    if (_storageItem != null) {
      final current = _storageItem!;
      final nextStock = (current.stockQuantity - 1).clamp(0, 999999);
      updatedStorage = current.copyWith(stockQuantity: nextStock);
      await _storageRepo.saveItem(updatedStorage);
      _storageItem = updatedStorage;
      profitDelta = current.profitPerUnit;
      await _opsRepo.recordScanSale(
        ScanSaleRecord(
          id: const Uuid().v4(),
          productId: _product!.id,
          storageItemId: current.id,
          productName: _product!.name,
          quantity: 1,
          costPrice: current.costPrice,
          sellingPrice: current.sellingPrice,
          gstRate: current.gstRate,
        ),
      );
    }

    await ShopPulseService.instance.recordScan(
      isWarehouse: false,
      profitDelta: profitDelta,
    );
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
      _noRefPhoto = false;
      final stockNote = updatedStorage != null
          ? ' • Storage: ${updatedStorage.stockQuantity} left'
          : '';
      final profitNote = updatedStorage != null && profitDelta != 0
          ? ' • ${profitDelta >= 0 ? '+' : ''}₹${profitDelta.toStringAsFixed(0)} profit'
          : '';
      if (_isOutOfStock) {
        _statusMessage =
            'Scanned ${_product!.scanned}/${_product!.quantity}$stockNote (Now out of stock!)';
      } else if (result.isManual) {
        _statusMessage =
            'Confirmed! Scanned ${_product!.scanned}/${_product!.quantity}$stockNote$profitNote';
      } else {
        _statusMessage =
            'Verified (${result.percentage}% match)! Scanned ${_product!.scanned}/${_product!.quantity}$stockNote$profitNote';
      }
      _scanning = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final refPath = _refImagePath;
    final hasRef = refPath.isNotEmpty && File(refPath).existsSync();
    final showConfirmSlot = _lastResult != null && !_lastResult!.isMatch;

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
                              _itemName,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              _isWarehouseMode
                                  ? 'Warehouse Scan • Stock: ${_storageItem!.stockQuantity}'
                                  : (_storageItem != null
                                      ? 'Storage: ${_storageItem!.stockQuantity} available'
                                      : (_product!.tag.trim().isNotEmpty
                                          ? _product!.tag
                                          : 'Order scan')),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_isWarehouseMode)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF10B981).withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${_storageItem!.stockQuantity} pcs',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: p.successText,
                            ),
                          ),
                        )
                      else
                        ScanProgressRing(
                          scanned: _product!.scanned,
                          quantity: _product!.quantity,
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
                      if (!_initializing &&
                          !_permissionDenied &&
                          _cameraController != null)
                        IgnorePointer(
                          child: Center(
                            child: Container(
                              width: 210,
                              height: 210,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.55),
                                  width: 2,
                                ),
                              ),
                            ),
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
                                    File(refPath),
                                    width: 68,
                                    height: 68,
                                    fit: BoxFit.cover,
                                    cacheWidth: 160,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _isWarehouseMode ? 'Warehouse' : 'Target',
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
                            tintColor: _isOutOfStock ||
                                    (_lastResult != null &&
                                        !_lastResult!.isMatch)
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
                            'Out of Stock! You have only ${_storageItem!.stockQuantity} ${_product!.name} in storage.',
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
                else if (_isOrderComplete)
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
                          'All ${_product!.quantity} scanned!',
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
                                _scanning
                                    ? 'Verifying...'
                                    : (_isWarehouseMode
                                        ? 'Scan Stock (+1)'
                                        : 'Scan & Verify'),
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
                      if (showConfirmSlot) ...[
                        const SizedBox(width: 10),
                        BouncyButton(
                          onPressed: _canConfirmManual
                              ? () => _recordVerifiedScan(
                                    const MatchResult(
                                      score: 0.0,
                                      isMatch: true,
                                      isManual: true,
                                    ),
                                  )
                              : null,
                          tintColor: _canConfirmManual
                              ? const Color(0xFF10B981)
                              : const Color(0xFF64748B),
                          sfx: AppSfx.scanMatch,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!_canConfirmManual) ...[
                                const Icon(
                                  Icons.block,
                                  color: Colors.white,
                                  size: 16,
                                ),
                                const SizedBox(width: 5),
                              ],
                              Text(
                                _canConfirmManual
                                    ? 'Confirm Match'
                                    : 'Disabled (<35%)',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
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
