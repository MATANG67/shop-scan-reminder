import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/product.dart';
import '../models/storage_item.dart';
import '../services/invoice_repository.dart';
import '../services/note_repository.dart';
import '../services/notification_service.dart';
import '../services/product_repository.dart';
import '../services/sfx_service.dart';
import '../services/shop_ops_repository.dart';
import '../services/shop_pulse_service.dart';
import '../services/storage_repository.dart';
import '../services/theme_controller.dart';
import '../services/udhar_repository.dart';
import '../services/voice_note_repository.dart';
import '../theme/liquid_glass.dart';
import 'add_product_sheet.dart';
import 'billing_screen.dart';
import 'business_hub_screen.dart';
import 'reminder_settings_sheet.dart';
import 'scan_product_screen.dart';
import 'storage_screen.dart';
import 'udhar_screen.dart';

class HomeScreen extends StatefulWidget {
  final ProductRepository repository;
  final List<Product>? initialProducts;

  const HomeScreen({
    super.key,
    required this.repository,
    this.initialProducts,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _storageRepo = StorageRepository();
  final _udharRepo = UdharRepository();
  final _invoiceRepo = InvoiceRepository();
  final _opsRepo = ShopOpsRepository();
  final _noteRepo = NoteRepository();
  final _voiceRepo = VoiceNoteRepository();

  int _tabIndex = 0;
  List<Product> _products = [];
  List<StorageItem> _storageItems = [];
  String _selectedTag = 'All';
  String _searchQuery = '';
  bool _loading = true;
  StreamSubscription<String>? _tapSub;

  @override
  void initState() {
    super.initState();
    ShopPulseService.instance.load();
    if (widget.initialProducts != null) {
      _products = List.of(widget.initialProducts!);
      _loading = false;
      _loadStorageOnly();
    } else {
      _loadProducts();
    }
    _tapSub = NotificationService.instance.onProductTap.listen(_openById);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pending = NotificationService.instance.pendingTapProductId;
      if (pending != null) {
        NotificationService.instance.pendingTapProductId = null;
        _openById(pending);
      }
    });
  }

  @override
  void dispose() {
    _tapSub?.cancel();
    super.dispose();
  }

  Future<void> _loadStorageOnly() async {
    final storage = await _storageRepo.loadItems();
    if (mounted) setState(() => _storageItems = storage);
  }

  Future<void> _loadProducts() async {
    final items = await widget.repository.loadProducts();
    final storage = await _storageRepo.loadItems();
    if (mounted) {
      setState(() {
        _products = items;
        _storageItems = storage;
        _loading = false;
      });
    }
  }

  StorageItem? _findLinkedStorage(Product product) {
    if (product.storageItemId != null && product.storageItemId!.isNotEmpty) {
      for (final s in _storageItems) {
        if (s.id == product.storageItemId) return s;
      }
    }
    final normalized = product.name.trim().toLowerCase();
    for (final s in _storageItems) {
      if (s.name.trim().toLowerCase() == normalized) return s;
    }
    return null;
  }

  Future<void> _openById(String id) async {
    final idx = _products.indexWhere((p) => p.id == id);
    if (idx < 0 || !mounted) return;
    await _openScanner(_products[idx]);
  }

  Future<void> _openScanner(Product product) async {
    await Navigator.of(context).push(
      buildLiquidPageRoute<void>(
        ScanProductScreen(
          product: product,
          repository: widget.repository,
        ),
      ),
    );
    await _loadProducts();
  }

  Future<void> _openAddOrEdit([Product? existing]) async {
    final tags = _products
        .map((p) => p.tag.trim())
        .where((t) => t.isNotEmpty)
        .toSet()
        .toList();

    await showLiquidModalSheet<void>(
      context: context,
      builder: (_) => AddProductSheet(
        existing: existing,
        existingTags: tags,
        onSave: (p) async {
          await widget.repository.saveProduct(p);
          SfxService.instance.playSuccess();
          await _loadProducts();
        },
        onDelete: (id) async {
          await widget.repository.deleteProduct(id);
          await NotificationService.instance.cancelForProduct(id);
          SfxService.instance.playDelete();
          await _loadProducts();
        },
      ),
    );
  }

  Future<void> _openReminderSettings() async {
    await showLiquidModalSheet<void>(
      context: context,
      builder: (_) => ReminderSettingsSheet(
        onBackupRestored: _loadProducts,
      ),
    );
  }

  void _selectTab(int next) {
    if (_tabIndex == next) return;
    setState(() => _tabIndex = next);
    if (next == 0) {
      _loadProducts();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: Stack(
            children: [
              TweenAnimationBuilder<double>(
                key: ValueKey<int>(_tabIndex),
                tween: Tween<double>(begin: 0.96, end: 1.0),
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                builder: (context, scale, child) {
                  final opacity = ((scale - 0.96) / 0.04).clamp(0.45, 1.0);
                  return Opacity(
                    opacity: opacity,
                    child: Transform.scale(scale: scale, child: child),
                  );
                },
                child: IndexedStack(
                  index: _tabIndex,
                  children: [
                    _buildScanTab(),
                    BillingScreen(
                      invoiceRepo: _invoiceRepo,
                      storageRepo: _storageRepo,
                      opsRepo: _opsRepo,
                    ),
                    StorageScreen(
                      repository: _storageRepo,
                      onScanListUpdated: _loadProducts,
                    ),
                    UdharScreen(repository: _udharRepo),
                    BusinessHubScreen(
                      invoiceRepo: _invoiceRepo,
                      opsRepo: _opsRepo,
                      noteRepo: _noteRepo,
                      voiceRepo: _voiceRepo,
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 14,
                child: LiquidGlassCard(
                  borderRadius: 32,
                  blurSigma: 26,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _DockItem(
                        icon: Icons.qr_code_scanner_rounded,
                        label: 'Scan',
                        selected: _tabIndex == 0,
                        onTap: () => _selectTab(0),
                      ),
                      _DockItem(
                        icon: Icons.receipt_long_rounded,
                        label: 'Billing',
                        selected: _tabIndex == 1,
                        onTap: () => _selectTab(1),
                      ),
                      _DockItem(
                        icon: Icons.warehouse_rounded,
                        label: 'Storage',
                        selected: _tabIndex == 2,
                        onTap: () => _selectTab(2),
                      ),
                      _DockItem(
                        icon: Icons.account_balance_wallet_rounded,
                        label: 'Udhar',
                        selected: _tabIndex == 3,
                        onTap: () => _selectTab(3),
                      ),
                      _DockItem(
                        icon: Icons.dashboard_customize_rounded,
                        label: 'Hub',
                        selected: _tabIndex == 4,
                        onTap: () => _selectTab(4),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openDonateSheet() {
    const upiId = 'enterprisesm192@bpunity';
    showLiquidModalSheet<void>(
      context: context,
      builder: (ctx) {
        final p = GlassPalette.of(ctx);
        return LiquidSheetContainer(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: p.handleBar,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.favorite_rounded,
                    color: Color(0xFFFF2D55),
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Support Moneyzment',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: p.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Scan the QR code below with any UPI app to donate.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: p.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(8),
                  child: Image.asset(
                    'assets/images/donate_qr.jpg',
                    width: 240,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: BouncyButton(
                      onPressed: () async {
                        await Clipboard.setData(
                          const ClipboardData(text: upiId),
                        );
                        SfxService.instance.playSuccess();
                        if (!ctx.mounted) return;
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text('UPI ID copied: $upiId'),
                          ),
                        );
                      },
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      tintColor: const Color(0xFF007AFF),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.copy_rounded, color: Colors.white, size: 18),
                          SizedBox(width: 6),
                          Text(
                            'Copy UPI ID',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BouncyButton(
                      onPressed: () async {
                        final uri = Uri.parse(
                          'upi://pay?pa=$upiId&pn=M%20Enterprises&cu=INR',
                        );
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(
                            uri,
                            mode: LaunchMode.externalApplication,
                          );
                        } else if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(
                              content: Text('Scan the QR code in any UPI app'),
                            ),
                          );
                        }
                      },
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      tintColor: const Color(0xFFFF2D55),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.favorite_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Pay via UPI',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _openShopPulseSheet() {
    showLiquidModalSheet<void>(
      context: context,
      builder: (ctx) => AnimatedBuilder(
        animation: ShopPulseService.instance,
        builder: (ctx, _) {
          final p = GlassPalette.of(ctx);
          final pulse = ShopPulseService.instance.snapshot;
          return LiquidSheetContainer(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: p.handleBar,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.local_fire_department_rounded,
                        color: Color(0xFFF59E0B),
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${pulse.streakDays}-Day Shop Streak',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: p.textPrimary,
                            ),
                          ),
                          Text(
                            '${pulse.todayScans} order scans • ${pulse.todayWarehouseScans} warehouse checks today',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: p.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: pulse.goalProgress,
                    minHeight: 10,
                    backgroundColor: p.chipSurface,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF10B981),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Daily Scan Goal: ${pulse.totalToday} / ${pulse.dailyGoal}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: BouncyButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          _selectTab(2);
                        },
                        tintColor: const Color(0xFF10B981),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: const Text(
                          'Warehouse Scan',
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
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          _selectTab(1);
                        },
                        tintColor: const Color(0xFF007AFF),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: const Text(
                          'Fast GST Bill',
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
          );
        },
      ),
    );
  }

  Widget _buildScanTab() {
    final p = GlassPalette.of(context);
    final tags = <String>[
      'All',
      ..._products
          .map((e) => e.tag.trim())
          .where((t) => t.isNotEmpty)
          .toSet(),
    ];
    final filtered = _products.where((e) {
      final tagOk = _selectedTag == 'All' || e.tag.trim() == _selectedTag;
      final q = _searchQuery.trim().toLowerCase();
      final queryOk = q.isEmpty ||
          e.name.toLowerCase().contains(q) ||
          e.tag.toLowerCase().contains(q);
      return tagOk && queryOk;
    }).toList();
    final pendingCount = _products.where((e) => !e.isComplete).length;

    return Stack(
      children: [
        CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
                child: Center(
                  child: AnimatedBuilder(
                    animation: ShopPulseService.instance,
                    builder: (context, _) {
                      final pulse = ShopPulseService.instance.snapshot;
                      return LiquidGlassCard(
                        onTap: _openShopPulseSheet,
                        borderRadius: 999,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.local_fire_department_rounded,
                              color: Color(0xFFF59E0B),
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '${pulse.streakDays}d Streak • ${pulse.totalToday}/${pulse.dailyGoal} Scans Today',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: p.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 16,
                              color: p.textMuted,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                child: LiquidGlassCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          'assets/images/logo.png',
                          width: 40,
                          height: 40,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Moneyzment',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                  color: p.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              pendingCount == 0
                                  ? 'All products scanned!'
                                  : '$pendingCount item${pendingCount == 1 ? '' : 's'} waiting to scan',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: p.textMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      BouncyButton(
                        onPressed: () =>
                            ThemeController.instance.toggleDark(context),
                        padding: const EdgeInsets.all(9),
                        tintColor: p.isDark
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFF1E293B),
                        sfx: AppSfx.togglePop,
                        child: Icon(
                          p.isDark
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 6),
                      BouncyButton(
                        onPressed: _openDonateSheet,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 9,
                        ),
                        tintColor: const Color(0xFFFF2D55),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.favorite_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Donate',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      BouncyButton(
                        onPressed: _openReminderSettings,
                        padding: const EdgeInsets.all(9),
                        tintColor: const Color(0xFF5856D6),
                        child: const Icon(
                          Icons.shield_outlined,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                child: AnimatedBuilder(
                  animation: ShopPulseService.instance,
                  builder: (context, _) {
                    final pulse = ShopPulseService.instance.snapshot;
                    final lowStockCount = _storageItems
                        .where((e) => e.isLowStock || e.isOutOfStock)
                        .length;
                    return LiquidGlassCard(
                      onTap: _openShopPulseSheet,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      borderRadius: 20,
                      child: Row(
                        children: [
                          const Icon(
                            Icons.local_fire_department_rounded,
                            color: Color(0xFFF59E0B),
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${pulse.streakDays}d Streak',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Today: ${pulse.totalToday}/${pulse.dailyGoal} scans • ${pulse.todayProfit >= 0 ? '+' : ''}₹${pulse.todayProfit.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: pulse.todayProfit >= 0
                                    ? p.successText
                                    : p.dangerText,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (lowStockCount > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEF4444)
                                    .withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$lowStockCount low',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: p.dangerText,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                child: LiquidGlassCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  borderRadius: 20,
                  child: TextField(
                    onChanged: (v) => setState(() => _searchQuery = v),
                    style: TextStyle(color: p.textPrimary),
                    decoration: InputDecoration(
                      icon: Icon(Icons.search, color: p.textMuted),
                      hintText: 'Search products or tags...',
                      hintStyle:
                          TextStyle(color: p.textMuted.withValues(alpha: 0.75)),
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ),
            ),
            if (tags.length > 1)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 48,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: tags.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 8),
                    itemBuilder: (_, index) {
                      final t = tags[index];
                      return Center(
                        child: LiquidGlassPill(
                          label: t,
                          selected: _selectedTag == t,
                          onTap: () => setState(() => _selectedTag = t),
                        ),
                      );
                    },
                  ),
                ),
              ),
            if (_loading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (filtered.isEmpty)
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
                            Icons.qr_code_scanner_rounded,
                            size: 48,
                            color: Color(0xFF007AFF),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No products yet',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Tap "+ Add Product" below to add your first shop item with photo, quantity, and tag.',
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
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 150),
                sliver: SliverList.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (_, index) {
                    final product = filtered[index];
                    return _ProductCard(
                      product: product,
                      linkedStorage: _findLinkedStorage(product),
                      onTap: () => _openAddOrEdit(product),
                      onScan: () => _openScanner(product),
                    );
                  },
                ),
              ),
          ],
        ),
        Positioned(
          right: 18,
          bottom: 92,
          child: BouncyButton(
            onPressed: () => _openAddOrEdit(),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add, color: Colors.white),
                SizedBox(width: 6),
                Text(
                  'Add Product',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DockItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DockItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    return BouncyButton(
      onPressed: onTap,
      isGlassContainer: false,
      borderRadius: 22,
      sfx: AppSfx.tabSwitch,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutBack,
        padding: EdgeInsets.symmetric(
          horizontal: selected ? 14 : 11,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: selected
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF007AFF), Color(0xFF5856D6)],
                )
              : null,
          boxShadow: [
            if (selected)
              BoxShadow(
                color: const Color(0xFF007AFF).withValues(alpha: 0.32),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 20,
              color: selected ? Colors.white : p.textMuted,
            ),
            if (selected) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;
  final StorageItem? linkedStorage;
  final VoidCallback onTap;
  final VoidCallback onScan;

  const _ProductCard({
    required this.product,
    this.linkedStorage,
    required this.onTap,
    required this.onScan,
  });

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final hasImage =
        product.imagePath.isNotEmpty && File(product.imagePath).existsSync();
    final stock = linkedStorage;

    return LiquidGlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: 64,
              height: 64,
              color: p.chipSurface,
              child: hasImage
                  ? Image.file(
                      File(product.imagePath),
                      fit: BoxFit.cover,
                      cacheWidth: 160,
                    )
                  : Icon(
                      Icons.inventory_2_rounded,
                      size: 30,
                      color: p.textMuted,
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                if (product.tag.trim().isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF007AFF)
                          .withValues(alpha: p.isDark ? 0.24 : 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      product.tag,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: p.isDark
                            ? const Color(0xFF60A5FA)
                            : const Color(0xFF0051A8),
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                Text(
                  product.isComplete
                      ? 'Scanned ${product.scanned} / ${product.quantity} • Done'
                      : 'Scanned ${product.scanned} • Qty ${product.quantity}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: p.textMuted,
                  ),
                ),
                if (stock != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Storage: ${stock.stockQuantity} left • ₹${stock.sellingPrice.toStringAsFixed(0)} (${stock.profitPerUnit >= 0 ? '+' : ''}₹${stock.profitPerUnit.toStringAsFixed(0)}/pc)',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: stock.isOutOfStock
                          ? p.dangerText
                          : (stock.isLowStock
                              ? const Color(0xFFF59E0B)
                              : p.successText),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          ScanProgressRing(
            scanned: product.scanned,
            quantity: product.quantity,
            size: 50,
          ),
          const SizedBox(width: 10),
          BouncyButton(
            onPressed: onScan,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            tintColor: product.isComplete
                ? const Color(0xFF10B981)
                : const Color(0xFF007AFF),
            child: const Icon(
              Icons.qr_code_scanner,
              color: Colors.white,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}
