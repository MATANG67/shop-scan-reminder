import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../models/product.dart';
import '../theme/liquid_glass.dart';

class AddProductSheet extends StatefulWidget {
  final Product? existing;
  final List<String> existingTags;
  final Future<void> Function(Product product) onSave;
  final Future<void> Function(String id)? onDelete;

  const AddProductSheet({
    super.key,
    this.existing,
    required this.existingTags,
    required this.onSave,
    this.onDelete,
  });

  @override
  State<AddProductSheet> createState() => _AddProductSheetState();
}

class _AddProductSheetState extends State<AddProductSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _tagController;
  late int _quantity;
  late int _scanned;
  late String _imagePath;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _tagController = TextEditingController(text: widget.existing?.tag ?? '');
    _quantity = widget.existing?.quantity ?? 10;
    _scanned = widget.existing?.scanned ?? 0;
    _imagePath = widget.existing?.imagePath ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (picked == null) return;

    final dir = await getApplicationDocumentsDirectory();
    final imgDir = Directory('${dir.path}/product_images');
    if (!await imgDir.exists()) {
      await imgDir.create(recursive: true);
    }
    final destPath = '${imgDir.path}/${const Uuid().v4()}.jpg';
    await File(picked.path).copy(destPath);

    if (mounted) {
      setState(() => _imagePath = destPath);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);

    final product = Product(
      id: widget.existing?.id ?? const Uuid().v4(),
      name: _nameController.text.trim(),
      tag: _tagController.text.trim(),
      quantity: _quantity,
      scanned: _scanned.clamp(0, _quantity),
      imagePath: _imagePath,
      createdAt: widget.existing?.createdAt,
    );
    await widget.onSave(product);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isEdit = widget.existing != null;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.78),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(32)),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.85),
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
                      isEdit ? 'Edit Product' : 'Add Shop Product',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildPhotoSection(),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nameController,
                      decoration: _glassInputDecoration(
                        label: 'Product Name',
                        hint: 'e.g. biscuits packet, chocolate',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Enter product name'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _tagController,
                      decoration: _glassInputDecoration(
                        label: 'Tag',
                        hint: 'e.g. ME biscuits, Matang',
                      ),
                    ),
                    if (widget.existingTags.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: widget.existingTags
                            .map(
                              (t) => LiquidGlassPill(
                                label: t,
                                selected: _tagController.text.trim() == t,
                                onTap: () => setState(() => _tagController.text = t),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                    const SizedBox(height: 16),
                    LiquidGlassCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Target Quantity',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          BouncyButton(
                            onPressed: _quantity > 1
                                ? () => setState(() => _quantity--)
                                : null,
                            padding: const EdgeInsets.all(8),
                            tintColor: const Color(0xFF64748B),
                            child: const Icon(
                              Icons.remove,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              '$_quantity',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          BouncyButton(
                            onPressed: () => setState(() => _quantity++),
                            padding: const EdgeInsets.all(8),
                            child: const Icon(
                              Icons.add,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isEdit) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: BouncyButton(
                              onPressed: () => setState(() => _scanned = 0),
                              tintColor: const Color(0xFFF59E0B),
                              child: Text(
                                'Reset Scan ($_scanned/$_quantity)',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          if (widget.onDelete != null) ...[
                            const SizedBox(width: 10),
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
                          ],
                        ],
                      ),
                    ],
                    const SizedBox(height: 18),
                    BouncyButton(
                      onPressed: _saving ? null : _submit,
                      child: Text(
                        _saving
                            ? 'Saving...'
                            : (isEdit ? 'Save Changes' : 'Add Product'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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

  Widget _buildPhotoSection() {
    final hasFile = _imagePath.isNotEmpty && File(_imagePath).existsSync();
    return LiquidGlassCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 72,
              height: 72,
              color: Colors.white.withValues(alpha: 0.6),
              child: hasFile
                  ? Image.file(File(_imagePath), fit: BoxFit.cover)
                  : const Icon(
                      Icons.inventory_2_outlined,
                      size: 32,
                      color: Color(0xFF64748B),
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Product Reference Photo',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Used by camera to verify scans',
                  style: TextStyle(fontSize: 12, color: Color(0xFF475569)),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    BouncyButton(
                      onPressed: () => _pickImage(ImageSource.camera),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.camera_alt, color: Colors.white, size: 15),
                          SizedBox(width: 5),
                          Text(
                            'Camera',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    BouncyButton(
                      onPressed: () => _pickImage(ImageSource.gallery),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      tintColor: const Color(0xFF6366F1),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.photo_library,
                              color: Colors.white, size: 15),
                          SizedBox(width: 5),
                          Text(
                            'Gallery',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _glassInputDecoration({
    required String label,
    required String hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.7),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.9)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.9)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFF007AFF), width: 1.6),
      ),
    );
  }
}
