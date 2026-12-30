import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/product.dart';
import '../services/invoice_repository.dart';
import '../services/note_repository.dart';
import '../services/notification_service.dart';
import '../services/product_repository.dart';
import '../services/shop_ops_repository.dart';
import '../services/storage_repository.dart';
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
  String _selectedTag = 'All';
  String _searchQuery = '';
  bool _loading = true;
  StreamSubscription<String>? _tapSub;

  @override
  void initState() {
    super.initState();
    if (widget.initialProducts != null) {
      _products = List.of(widget.initialProducts!);
      _loading = false;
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

  Future<void> _loadProducts() async {
    final items = await widget.repository.loadProducts();
    if (mounted) {
      setState(() {
        _products = items;
        _loading = false;
      });
    }
  }

  Future<void> _openById(String id) async {
    final idx = _products.indexWhere((p) => p.id == id);
    if (idx < 0 || !mounted) return;
    await _openScanner(_products[idx]);
  }

  Future<void> _openScanner(Product product) async {
    await Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 360),
        pageBuilder: (c, a, b) => ScanProductScreen(
          product: product,
          repository: widget.repository,
        ),
        transitionsBuilder: (c, anim, secondary, child) {
          final curved = CurvedAnimation(
            parent: anim,
            curve: Curves.easeOutBack,
          );
          return FadeTransition(
            opacity: anim,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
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

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddProductSheet(
        existing: existing,
        existingTags: tags,
        onSave: (p) async {
          await widget.repository.saveProduct(p);
          await _loadProducts();
        },
        onDelete: (id) async {
          await widget.repository.deleteProduct(id);
          await NotificationService.instance.cancelForProduct(id);
          await _loadProducts();
        },
      ),
    );
  }

  Future<void> _openReminderSettings() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReminderSettingsSheet(
        onBackupRestored: _loadProducts,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: Stack(
            children: [
              IndexedStack(
                index: _tabIndex,
                children: [
                  _buildScanTab(),
                  BillingScreen(
                    invoiceRepo: _invoiceRepo,
                    storageRepo: _storageRepo,
                    opsRepo: _opsRepo,
                  ),
                  StorageScreen(repository: _storageRepo),
                  UdharScreen(repository: _udharRepo),
                  BusinessHubScreen(
                    invoiceRepo: _invoiceRepo,
                    opsRepo: _opsRepo,
                    noteRepo: _noteRepo,
                    voiceRepo: _voiceRepo,
                  ),
                ],
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 14,
                child: LiquidGlassCard(
                  borderRadius: 32,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _DockItem(
                        icon: Icons.qr_code_scanner_rounded,
                        label: 'Scan',
                        selected: _tabIndex == 0,
                        onTap: () => setState(() => _tabIndex = 0),
                      ),
                      _DockItem(
                        icon: Icons.receipt_long_rounded,
                        label: 'Billing',
                        selected: _tabIndex == 1,
                        onTap: () => setState(() => _tabIndex = 1),
                      ),
                      _DockItem(
                        icon: Icons.warehouse_rounded,
                        label: 'Storage',
                        selected: _tabIndex == 2,
                        onTap: () => setState(() => _tabIndex = 2),
                      ),
                      _DockItem(
                        icon: Icons.account_balance_wallet_rounded,
                        label: 'Udhar',
                        selected: _tabIndex == 3,
                        onTap: () => setState(() => _tabIndex = 3),
                      ),
                      _DockItem(
                        icon: Icons.dashboard_customize_rounded,
                        label: 'Hub',
                        selected: _tabIndex == 4,
                        onTap: () => setState(() => _tabIndex = 4),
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
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: LiquidGlassCard(
          padding: const EdgeInsets.all(22),
          borderRadius: 30,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFF94A3B8).withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 16),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.favorite_rounded, color: Color(0xFFFF2D55), size: 24),
                  SizedBox(width: 8),
                  Text(
                    'Support Moneyzment',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Scan the QR code below with any UPI app to donate.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF475569),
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
                        await Clipboard.setData(const ClipboardData(text: upiId));
                        if (!ctx.mounted) return;
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('UPI ID copied: $upiId')),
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
                          await launchUrl(uri, mode: LaunchMode.externalApplication);
                        } else if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(content: Text('Scan the QR code in any UPI app')),
                          );
                        }
                      },
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      tintColor: const Color(0xFFFF2D55),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.favorite_rounded, color: Colors.white, size: 18),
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
        ),
      ),
    );
  }

  Widget _buildScanTab() {
    final tags = <String>[
      'All',
      ..._products
          .map((p) => p.tag.trim())
          .where((t) => t.isNotEmpty)
          .toSet(),
    ];
    final filtered = _products.where((p) {
      final tagOk = _selectedTag == 'All' || p.tag.trim() == _selectedTag;
      final q = _searchQuery.trim().toLowerCase();
      final queryOk = q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          p.tag.toLowerCase().contains(q);
      return tagOk && queryOk;
    }).toList();
    final pendingCount = _products.where((p) => !p.isComplete).length;

    return Stack(
      children: [
        CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: LiquidGlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          'assets/images/logo.png',
                          width: 42,
                          height: 42,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Moneyzment',
                                style: TextStyle(
                                  fontSize: 25,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              pendingCount == 0
                                  ? 'All products scanned!'
                                  : '$pendingCount item${pendingCount == 1 ? '' : 's'} waiting to scan',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF475569),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      BouncyButton(
                        onPressed: _openDonateSheet,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        tintColor: const Color(0xFFFF2D55),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.favorite_rounded,
                              color: Colors.white,
                              size: 17,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Donate',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      BouncyButton(
                        onPressed: _openReminderSettings,
                        padding: const EdgeInsets.all(10),
                        tintColor: const Color(0xFF5856D6),
                        child: const Icon(
                          Icons.shield_outlined,
                          color: Colors.white,
                          size: 20,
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
                child: LiquidGlassCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  borderRadius: 20,
                  child: TextField(
                    onChanged: (v) => setState(() => _searchQuery = v),
                    decoration: const InputDecoration(
                      icon: Icon(Icons.search, color: Color(0xFF64748B)),
                      hintText: 'Search products or tags...',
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
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.qr_code_scanner_rounded,
                            size: 48,
                            color: Color(0xFF007AFF),
                          ),
                          SizedBox(height: 12),
                          Text(
                            'No products yet',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Tap "+ Add Product" below to add your first shop item with photo, quantity, and tag.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: Color(0xFF475569),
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
    return BouncyButton(
      onPressed: onTap,
      isGlassContainer: false,
      borderRadius: 22,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: selected
              ? const Color(0xFF007AFF).withValues(alpha: 0.88)
              : Colors.transparent,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 20,
              color: selected ? Colors.white : const Color(0xFF475569),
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
  final VoidCallback onTap;
  final VoidCallback onScan;

  const _ProductCard({
    required this.product,
    required this.onTap,
    required this.onScan,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage =
        product.imagePath.isNotEmpty && File(product.imagePath).existsSync();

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
              color: Colors.white.withValues(alpha: 0.65),
              child: hasImage
                  ? Image.file(File(product.imagePath), fit: BoxFit.cover)
                  : const Icon(
                      Icons.inventory_2_rounded,
                      size: 30,
                      color: Color(0xFF64748B),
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
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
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
                      color: const Color(0xFF007AFF).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      product.tag,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0051A8),
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                Text(
                  product.isComplete
                      ? 'Scanned ${product.scanned} / ${product.quantity} • Done'
                      : 'Scanned ${product.scanned} • Qty ${product.quantity}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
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
