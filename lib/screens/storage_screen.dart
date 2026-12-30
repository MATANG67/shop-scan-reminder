import 'dart:io';
import 'dart:ui';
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
                e.tag.toLowerCase().contains(_query.toLowerCase()))
            .toList();
    final totalUnits = _items.fold<int>(0, (s, e) => s + e.stockQuantity);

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
                              '${_items.length} products • $totalUnits total units in stock',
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
                      hintText: 'Search storage products...',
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
                            'Add your shop stock with product photo and available quantity (e.g. 100 chocolates) so orders stop automatically if stock runs out.',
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
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    final hasImg = item.imagePath.isNotEmpty &&
                        File(item.imagePath).existsSync();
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
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  style: const TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0F172A),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (item.tag.trim().isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    item.tag,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF0051A8),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: item.isOutOfStock
                                        ? const Color(0xFFEF4444)
                                            .withValues(alpha: 0.16)
                                        : const Color(0xFF10B981)
                                            .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    item.isOutOfStock
                                        ? 'Out of stock'
                                        : 'In Storage: ${item.stockQuantity}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: item.isOutOfStock
                                          ? const Color(0xFFB91C1C)
                                          : const Color(0xFF047857),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          BouncyButton(
                            onPressed: item.stockQuantity > 0
                                ? () => _adjustStock(item, -1)
                                : null,
                            padding: const EdgeInsets.all(8),
                            tintColor: const Color(0xFF64748B),
                            child: const Icon(
                              Icons.remove,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                          const SizedBox(width: 6),
                          BouncyButton(
                            onPressed: () => _adjustStock(item, 1),
                            padding: const EdgeInsets.all(8),
                            child: const Icon(
                              Icons.add,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ],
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
  late final TextEditingController _qtyController;
  late String _imagePath;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _tagController = TextEditingController(text: widget.existing?.tag ?? '');
    _qtyController = TextEditingController(
      text: '${widget.existing?.stockQuantity ?? 100}',
    );
    _imagePath = widget.existing?.imagePath ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _tagController.dispose();
    _qtyController.dispose();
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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    final qty = int.tryParse(_qtyController.text.trim()) ?? 0;
    final item = StorageItem(
      id: widget.existing?.id ?? const Uuid().v4(),
      name: _nameController.text.trim(),
      tag: _tagController.text.trim(),
      stockQuantity: qty,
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
              color: Colors.white.withValues(alpha: 0.82),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(32)),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.88),
                width: 1.4,
              ),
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
                    const SizedBox(height: 16),
                    Text(
                      widget.existing == null
                          ? 'Add to Storage'
                          : 'Edit Storage Item',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 14),
                    LiquidGlassCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: 64,
                              height: 64,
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
                          Expanded(
                            child: Row(
                              children: [
                                BouncyButton(
                                  onPressed: () =>
                                      _pickImage(ImageSource.camera),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  child: const Text(
                                    'Camera',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                BouncyButton(
                                  onPressed: () =>
                                      _pickImage(ImageSource.gallery),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  tintColor: const Color(0xFF6366F1),
                                  child: const Text(
                                    'Gallery',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Product Name',
                        hintText: 'e.g. chocolate',
                        filled: true,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Enter product name'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _tagController,
                      decoration: const InputDecoration(
                        labelText: 'Tag',
                        hintText: 'e.g. Matang',
                        filled: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _qtyController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Storage Stock Quantity',
                        hintText: 'e.g. 100',
                        filled: true,
                      ),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        if (n == null || n < 0) {
                          return 'Enter valid quantity >= 0';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        if (widget.onDelete != null) ...[
                          BouncyButton(
                            onPressed: () async {
                              await widget.onDelete!(widget.existing!.id);
                              if (context.mounted) Navigator.of(context).pop();
                            },
                            tintColor: const Color(0xFFEF4444),
                            child: const Icon(
                              Icons.delete_outline,
                              color: Colors.white,
                            ),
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
