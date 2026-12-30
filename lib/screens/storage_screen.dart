import 'dart:io';
import 'dart:ui';
import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../models/storage_item.dart';
import '../services/storage_repository.dart';
import '../theme/liquid_glass.dart';

class StorageScreen extends StatefulWidget {
  final StorageRepository repository;

  const StorageScreen({super.key, required this.repository});

  @override
  State<StorageScreen> createState() => _StorageScreenState();
}

class _StorageScreenState extends State<StorageScreen> {
  List<StorageItem> _items = [];
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await widget.repository.loadItems();
    if (mounted) {
      setState(() {
        _items = list;
        _loading = false;
      });
    }
  }

  Future<void> _openEditor([StorageItem? existing]) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _StorageItemSheet(
        existing: existing,
        onSave: (item) async {
          await widget.repository.saveItem(item);
          await _load();
        },
        onDelete: existing == null
            ? null
            : (id) async {
                await widget.repository.deleteItem(id);
                await _load();
              },
      ),
    );
  }

  Future<void> _showBarcodeSticker(StorageItem item) async {
    final code = item.skuCode.trim().isNotEmpty
        ? item.skuCode.trim()
        : item.id.substring(0, 8).toUpperCase();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${item.name} Label'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BarcodeWidget(
              barcode: Barcode.code128(),
              data: code,
              width: 220,
              height: 80,
            ),
            const SizedBox(height: 8),
            Text(
              'MRP: ₹${item.sellingPrice.toStringAsFixed(2)} • GST ${item.gstRate.toInt()}%',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (item.batchNo.isNotEmpty) Text('Batch: ${item.batchNo}'),
            if (item.expiryDate != null) Text('Exp: ${item.formattedExpiry}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _adjustStock(StorageItem item, int delta) async {
    final next = (item.stockQuantity + delta).clamp(0, 999999);
    await widget.repository.saveItem(item.copyWith(stockQuantity: next));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _query.trim().isEmpty
        ? _items
        : _items
            .where((e) =>
                e.name.toLowerCase().contains(_query.toLowerCase()) ||
                e.tag.toLowerCase().contains(_query.toLowerCase()) ||
                e.skuCode.toLowerCase().contains(_query.toLowerCase()))
            .toList();
    final totalUnits = _items.fold<int>(0, (s, e) => s + e.stockQuantity);
    final alerts = _items
        .where((e) => e.isLowStock || e.isExpired() || e.isExpiringSoon())
        .length;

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
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Shop Storage',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_items.length} SKUs • $totalUnits units${alerts > 0 ? ' • $alerts alerts' : ''}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),
                  BouncyButton(
                    onPressed: () => _openEditor(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add, color: Colors.white, size: 18),
                        SizedBox(width: 4),
                        Text(
                          'Add Stock',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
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
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: LiquidGlassCard(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              borderRadius: 20,
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  icon: Icon(Icons.search, color: Color(0xFF64748B)),
                  hintText: 'Search name, tag, or SKU barcode...',
                  border: InputBorder.none,
                ),
              ),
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
                        Icons.warehouse_rounded,
                        size: 48,
                        color: Color(0xFF007AFF),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Storage is empty',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Add stock with photo, quantity, price, GST %, batch & expiry date, and generate barcode stickers.',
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
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
            sliver: SliverList.separated(
              itemCount: filtered.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = filtered[index];
                final hasImg = item.imagePath.isNotEmpty &&
                    File(item.imagePath).existsSync();
                final expired = item.isExpired();
                final expiring = item.isExpiringSoon();

                return LiquidGlassCard(
                  onTap: () => _openEditor(item),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          width: 64,
                          height: 64,
                          color: Colors.white.withValues(alpha: 0.7),
                          child: hasImg
                              ? Image.file(
                                  File(item.imagePath),
                                  fit: BoxFit.cover,
                                )
                              : const Icon(
                                  Icons.inventory_rounded,
                                  size: 30,
                                  color: Color(0xFF64748B),
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '₹${item.sellingPrice.toStringAsFixed(0)} • GST ${item.gstRate.toInt()}%${item.expiryDate != null ? ' • Exp ${item.formattedExpiry}' : ''}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF475569),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                _StockBadge(
                                  label: item.isOutOfStock
                                      ? 'Out of stock'
                                      : (item.isLowStock
                                          ? 'Low Stock: ${item.stockQuantity}'
                                          : 'In Stock: ${item.stockQuantity}'),
                                  color: item.isOutOfStock
                                      ? const Color(0xFFEF4444)
                                      : (item.isLowStock
                                          ? const Color(0xFFF59E0B)
                                          : const Color(0xFF10B981)),
                                ),
                                if (expired)
                                  const _StockBadge(
                                    label: 'EXPIRED',
                                    color: Color(0xFFEF4444),
                                  )
                                else if (expiring)
                                  const _StockBadge(
                                    label: 'Expiring Soon',
                                    color: Color(0xFFF59E0B),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => _showBarcodeSticker(item),
                        icon: const Icon(Icons.qr_code_2,
                            color: Color(0xFF007AFF)),
                      ),
                      BouncyButton(
                        onPressed: item.stockQuantity > 0
                            ? () => _adjustStock(item, -1)
                            : null,
                        padding: const EdgeInsets.all(7),
                        tintColor: const Color(0xFF64748B),
                        child: const Icon(
                          Icons.remove,
                          color: Colors.white,
                          size: 15,
                        ),
                      ),
                      const SizedBox(width: 4),
                      BouncyButton(
                        onPressed: () => _adjustStock(item, 1),
                        padding: const EdgeInsets.all(7),
                        child: const Icon(
                          Icons.add,
                          color: Colors.white,
                          size: 15,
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

class _StockBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _StockBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _StorageItemSheet extends StatefulWidget {
  final StorageItem? existing;
  final Future<void> Function(StorageItem item) onSave;
  final Future<void> Function(String id)? onDelete;

  const _StorageItemSheet({
    this.existing,
    required this.onSave,
    this.onDelete,
  });

  @override
  State<_StorageItemSheet> createState() => _StorageItemSheetState();
}

class _StorageItemSheetState extends State<_StorageItemSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _tagController;
  late final TextEditingController _skuController;
  late final TextEditingController _qtyController;
  late final TextEditingController _lowController;
  late final TextEditingController _costController;
  late final TextEditingController _sellController;
  late final TextEditingController _batchController;
  late double _gstRate;
  DateTime? _expiryDate;
  late String _imagePath;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _tagController = TextEditingController(text: widget.existing?.tag ?? '');
    _skuController =
        TextEditingController(text: widget.existing?.skuCode ?? '');
    _qtyController = TextEditingController(
        text: '${widget.existing?.stockQuantity ?? 100}');
    _lowController = TextEditingController(
        text: '${widget.existing?.lowStockThreshold ?? 5}');
    _costController = TextEditingController(
        text: '${widget.existing?.costPrice.toStringAsFixed(0) ?? 0}');
    _sellController = TextEditingController(
        text: '${widget.existing?.sellingPrice.toStringAsFixed(0) ?? 10}');
    _batchController =
        TextEditingController(text: widget.existing?.batchNo ?? '');
    _gstRate = widget.existing?.gstRate ?? 5;
    _expiryDate = widget.existing?.expiryDate;
    _imagePath = widget.existing?.imagePath ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _tagController.dispose();
    _skuController.dispose();
    _qtyController.dispose();
    _lowController.dispose();
    _costController.dispose();
    _sellController.dispose();
    _batchController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (picked == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final imgDir = Directory('${dir.path}/storage_images');
    if (!await imgDir.exists()) await imgDir.create(recursive: true);
    final dest = '${imgDir.path}/${const Uuid().v4()}.jpg';
    await File(picked.path).copy(dest);
    if (mounted) setState(() => _imagePath = dest);
  }

  Future<void> _pickExpiry() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? DateTime.now().add(const Duration(days: 90)),
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) setState(() => _expiryDate = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    final item = StorageItem(
      id: widget.existing?.id ?? const Uuid().v4(),
      name: _nameController.text.trim(),
      tag: _tagController.text.trim(),
      skuCode: _skuController.text.trim(),
      stockQuantity: int.tryParse(_qtyController.text.trim()) ?? 0,
      lowStockThreshold: int.tryParse(_lowController.text.trim()) ?? 5,
      costPrice: double.tryParse(_costController.text.trim()) ?? 0,
      sellingPrice: double.tryParse(_sellController.text.trim()) ?? 0,
      gstRate: _gstRate,
      batchNo: _batchController.text.trim(),
      expiryDate: _expiryDate,
      imagePath: _imagePath,
    );
    await widget.onSave(item);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final hasFile = _imagePath.isNotEmpty && File(_imagePath).existsSync();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.85),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Form(
                key: _formKey,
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
                    const SizedBox(height: 14),
                    Text(
                      widget.existing == null
                          ? 'Add to Storage'
                          : 'Edit Storage Item',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    LiquidGlassCard(
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: 56,
                              height: 56,
                              color: Colors.white.withValues(alpha: 0.6),
                              child: hasFile
                                  ? Image.file(
                                      File(_imagePath),
                                      fit: BoxFit.cover,
                                    )
                                  : const Icon(Icons.warehouse_outlined),
                            ),
                          ),
                          const SizedBox(width: 12),
                          BouncyButton(
                            onPressed: () => _pickImage(ImageSource.camera),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            child: const Text('Camera',
                                style: TextStyle(color: Colors.white)),
                          ),
                          const SizedBox(width: 8),
                          BouncyButton(
                            onPressed: () => _pickImage(ImageSource.gallery),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            tintColor: const Color(0xFF6366F1),
                            child: const Text('Gallery',
                                style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Product Name',
                        filled: true,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Enter product name'
                          : null,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _tagController,
                            decoration: const InputDecoration(
                              labelText: 'Tag',
                              filled: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _skuController,
                            decoration: const InputDecoration(
                              labelText: 'SKU / Barcode',
                              filled: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _qtyController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Stock Qty',
                              filled: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _lowController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Low Alert Qty',
                              filled: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _costController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Cost ₹',
                              filled: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _sellController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Selling ₹',
                              filled: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<double>(
                            initialValue: _gstRate,
                            decoration: const InputDecoration(
                              labelText: 'GST %',
                              filled: true,
                            ),
                            items: const [0.0, 5.0, 12.0, 18.0, 28.0]
                                .map((r) => DropdownMenuItem(
                                      value: r,
                                      child: Text('${r.toInt()}%'),
                                    ))
                                .toList(),
                            onChanged: (v) => setState(() => _gstRate = v ?? 0),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _batchController,
                            decoration: const InputDecoration(
                              labelText: 'Batch No',
                              filled: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: LiquidGlassCard(
                            onTap: _pickExpiry,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 14),
                            child: Text(
                              _expiryDate == null
                                  ? 'Set Expiry Date'
                                  : 'Exp: ${_expiryDate!.day}/${_expiryDate!.month}/${_expiryDate!.year}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        if (widget.onDelete != null) ...[
                          BouncyButton(
                            onPressed: () async {
                              await widget.onDelete!(widget.existing!.id);
                              if (context.mounted) Navigator.of(context).pop();
                            },
                            tintColor: const Color(0xFFEF4444),
                            child: const Icon(Icons.delete_outline,
                                color: Colors.white),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: BouncyButton(
                            onPressed: _saving ? null : _submit,
                            child: Text(
                              _saving ? 'Saving...' : 'Save Storage Item',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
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
            ),
          ),
        ),
      ),
    );
  }
}
