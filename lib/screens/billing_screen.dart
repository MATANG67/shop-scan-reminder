import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import '../models/invoice.dart';
import '../models/storage_item.dart';
import '../services/invoice_repository.dart';
import '../services/sfx_service.dart';
import '../services/shop_ops_repository.dart';
import '../services/soundbox_service.dart';
import '../services/storage_repository.dart';
import '../theme/liquid_glass.dart';

class BillingScreen extends StatefulWidget {
  final InvoiceRepository invoiceRepo;
  final StorageRepository storageRepo;
  final ShopOpsRepository opsRepo;

  const BillingScreen({
    super.key,
    required this.invoiceRepo,
    required this.storageRepo,
    required this.opsRepo,
  });

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  final _barcodeController = TextEditingController();
  final _custNameController = TextEditingController();
  final _custPhoneController = TextEditingController();
  final _cashController = TextEditingController(text: '0');
  final _qrController = TextEditingController(text: '0');

  List<StorageItem> _storage = [];
  List<Invoice> _invoices = [];
  final List<InvoiceLine> _cart = [];
  bool _isInterState = false;
  String _paymentQrPath = '';
  String _shopName = 'My Shop';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _custNameController.dispose();
    _custPhoneController.dispose();
    _cashController.dispose();
    _qrController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final storage = await widget.storageRepo.loadItems();
    final invoices = await widget.invoiceRepo.loadInvoices();
    final qrPath = await widget.invoiceRepo.getPaymentQrImagePath();
    final name = await widget.invoiceRepo.getShopName();
    if (mounted) {
      setState(() {
        _storage = storage;
        _invoices = invoices;
        _paymentQrPath = qrPath;
        _shopName = name;
      });
    }
  }

  double get _subtotal => _cart.fold<double>(0, (s, l) => s + l.taxableAmount);
  double get _totalGst => _cart.fold<double>(0, (s, l) => s + l.gstAmount);
  double get _grandTotal => _subtotal + _totalGst;

  void _addStorageItemToCart(StorageItem item) {
    final existingIdx = _cart.indexWhere((l) => l.itemId == item.id);
    final currentQty = existingIdx >= 0 ? _cart[existingIdx].quantity : 0;
    if (item.stockQuantity > 0 && currentQty >= item.stockQuantity) {
      SfxService.instance.playScanError();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Out of stock! You have only ${item.stockQuantity} ${item.name}.'),
        ),
      );
      return;
    }
    SfxService.instance.playTap();
    setState(() {
      if (existingIdx >= 0) {
        final prev = _cart[existingIdx];
        _cart[existingIdx] = InvoiceLine(
          itemId: prev.itemId,
          name: prev.name,
          quantity: prev.quantity + 1,
          unitPrice: prev.unitPrice,
          costPrice: prev.costPrice,
          gstRate: prev.gstRate,
        );
      } else {
        _cart.add(
          InvoiceLine(
            itemId: item.id,
            name: item.name,
            quantity: 1,
            unitPrice: item.sellingPrice > 0 ? item.sellingPrice : 10,
            costPrice: item.costPrice,
            gstRate: item.gstRate,
          ),
        );
      }
      _qrController.text = _grandTotal.toStringAsFixed(0);
    });
  }

  void _addByBarcodeOrCustom() {
    final code = _barcodeController.text.trim();
    if (code.isEmpty) return;
    for (final s in _storage) {
      if (s.skuCode.trim().toLowerCase() == code.toLowerCase() ||
          s.name.trim().toLowerCase() == code.toLowerCase()) {
        _addStorageItemToCart(s);
        _barcodeController.clear();
        return;
      }
    }
    _openCustomItemDialog(prefillName: code);
    _barcodeController.clear();
  }

  Future<void> _openCustomItemDialog({String prefillName = ''}) async {
    SfxService.instance.playSheetOpen();
    final nameCtrl = TextEditingController(text: prefillName);
    final priceCtrl = TextEditingController(text: '50');
    final qtyCtrl = TextEditingController(text: '1');
    double gst = 5;

    final added = await showDialog<InvoiceLine>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Add Bill Item'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Item Name'),
              ),
              TextField(
                controller: priceCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Price (₹)'),
              ),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Quantity'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<double>(
                initialValue: gst,
                decoration: const InputDecoration(labelText: 'GST %'),
                items: const [0.0, 5.0, 12.0, 18.0, 28.0]
                    .map((r) => DropdownMenuItem(
                        value: r, child: Text('${r.toInt()}% GST')))
                    .toList(),
                onChanged: (v) => setDlg(() => gst = v ?? 0),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final line = InvoiceLine(
                  itemId: const Uuid().v4(),
                  name: nameCtrl.text.trim().isEmpty
                      ? 'Item'
                      : nameCtrl.text.trim(),
                  quantity:
                      (int.tryParse(qtyCtrl.text.trim()) ?? 1).clamp(1, 9999),
                  unitPrice: double.tryParse(priceCtrl.text.trim()) ?? 0,
                  gstRate: gst,
                );
                Navigator.of(ctx).pop(line);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    priceCtrl.dispose();
    qtyCtrl.dispose();
    if (added != null && mounted) {
      SfxService.instance.playSuccess();
      setState(() {
        _cart.add(added);
        _qrController.text = _grandTotal.toStringAsFixed(0);
      });
    }
  }

  Future<String?> _pickOwnQrImage(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1200,
      imageQuality: 90,
    );
    if (picked == null) return null;
    final dir = await getApplicationDocumentsDirectory();
    final qrDir = Directory('${dir.path}/payment_qr');
    if (!await qrDir.exists()) await qrDir.create(recursive: true);
    final dest = '${qrDir.path}/my_payment_qr.jpg';
    await File(picked.path).copy(dest);
    await widget.invoiceRepo.setPaymentQrImagePath(dest);
    SfxService.instance.playSuccess();
    if (mounted) setState(() => _paymentQrPath = dest);
    return dest;
  }

  Future<void> _showMyPaymentQr() async {
    SfxService.instance.playSheetOpen();
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final hasQr =
              _paymentQrPath.isNotEmpty && File(_paymentQrPath).existsSync();
          return AlertDialog(
            title: Text(
              _grandTotal > 0
                  ? 'My Payment QR • ₹${_grandTotal.toStringAsFixed(2)}'
                  : 'My Payment QR',
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasQr)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.file(
                      File(_paymentQrPath),
                      width: 230,
                      height: 230,
                      fit: BoxFit.contain,
                    ),
                  )
                else
                  Container(
                    width: 210,
                    height: 160,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: GlassPalette.of(ctx).chipSurface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'No QR attached yet.\nAttach your own QR photo below.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: () async {
                        await _pickOwnQrImage(ImageSource.gallery);
                        setDlg(() {});
                      },
                      icon: const Icon(Icons.photo_library, size: 16),
                      label: Text(hasQr ? 'Change QR' : 'Attach QR'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await _pickOwnQrImage(ImageSource.camera);
                        setDlg(() {});
                      },
                      icon: const Icon(Icons.camera_alt, size: 16),
                      label: const Text('Camera'),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _completeBill() async {
    if (_cart.isEmpty) return;
    final cash = double.tryParse(_cashController.text.trim()) ?? 0;
    final qr = double.tryParse(_qrController.text.trim()) ?? 0;
    final invNo = 'INV-${(_invoices.length + 1).toString().padLeft(4, '0')}';

    final invoice = Invoice(
      id: const Uuid().v4(),
      invoiceNumber: invNo,
      customerName: _custNameController.text.trim().isEmpty
          ? 'Walk-in Customer'
          : _custNameController.text.trim(),
      customerPhone: _custPhoneController.text.trim(),
      lines: List.of(_cart),
      isInterState: _isInterState,
      cashPaid: cash,
      qrPaid: qr,
    );

    await widget.invoiceRepo.saveInvoice(invoice);

    for (final line in _cart) {
      for (final s in _storage) {
        if (s.id == line.itemId) {
          await widget.storageRepo.saveItem(
            s.copyWith(
              stockQuantity:
                  (s.stockQuantity - line.quantity).clamp(0, 999999),
            ),
          );
        }
      }
    }

    await widget.opsRepo.addLoyaltyPoints(
      name: invoice.customerName,
      phone: invoice.customerPhone,
      spent: invoice.grandTotal,
    );

    SfxService.instance.playCashRegister();
    final paidTotal =
        invoice.totalPaid > 0 ? invoice.totalPaid : invoice.grandTotal;
    final method = qr > 0 ? 'QR' : 'Cash';
    await SoundboxService.instance.speakPayment(
      amount: paidTotal,
      method: method,
    );

    if (!mounted) return;
    setState(() {
      _cart.clear();
      _cashController.text = '0';
      _qrController.text = '0';
    });
    await _load();
    if (mounted) {
      _showReceiptSheet(invoice);
    }
  }

  Future<void> _showReceiptSheet(Invoice inv) async {
    int width = 32;
    await showLiquidModalSheet<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final p = GlassPalette.of(ctx);
          final text = inv.formatThermalReceipt(
            width: width,
            shopName: _shopName,
          );
          return LiquidSheetContainer(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Thermal & Digital Receipt',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                      ChoiceChip(
                        label: const Text('2-inch'),
                        selected: width == 32,
                        onSelected: (_) {
                          SfxService.instance.playToggle();
                          setSheet(() => width = 32);
                        },
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: const Text('3-inch'),
                        selected: width == 48,
                        onSelected: (_) {
                          SfxService.instance.playToggle();
                          setSheet(() => width = 48);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.chipSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.borderLight),
                    ),
                    child: Text(
                      text,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => SharePlus.instance.share(
                            ShareParams(text: text),
                          ),
                          icon: const Icon(Icons.print_outlined),
                          label: const Text('Share / Print'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () async {
                            final phone = inv.customerPhone
                                .replaceAll(RegExp(r'[^0-9]'), '');
                            final uri = Uri.parse(
                              'https://wa.me/$phone?text=${Uri.encodeComponent(text)}',
                            );
                            await launchUrl(uri,
                                mode: LaunchMode.externalApplication);
                          },
                          icon: const Icon(Icons.chat_outlined),
                          label: const Text('WhatsApp'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _exportGstrReport() async {
    SfxService.instance.playSheetOpen();
    final csv = InvoiceRepository.buildGstrCsv(_invoices);
    final totalTaxable =
        _invoices.fold<double>(0, (s, i) => s + i.subtotal);
    final totalCgst = _invoices.fold<double>(0, (s, i) => s + i.cgst);
    final totalSgst = _invoices.fold<double>(0, (s, i) => s + i.sgst);
    final totalIgst = _invoices.fold<double>(0, (s, i) => s + i.igst);

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('GST Reports (GSTR-1 / 2 / 3B)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Invoices: ${_invoices.length}'),
            Text('Taxable Value: ₹${totalTaxable.toStringAsFixed(2)}'),
            Text('CGST: ₹${totalCgst.toStringAsFixed(2)}'),
            Text('SGST: ₹${totalSgst.toStringAsFixed(2)}'),
            Text('IGST: ₹${totalIgst.toStringAsFixed(2)}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () => SharePlus.instance.share(
              ShareParams(text: csv, subject: 'GSTR Report CSV'),
            ),
            icon: const Icon(Icons.share),
            label: const Text('Export CSV'),
          ),
        ],
      ),
    );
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
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'POS Billing & GST',
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_invoices.length} bills • Total ₹${_grandTotal.toStringAsFixed(2)}',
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
                    onPressed: _showMyPaymentQr,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 10),
                    tintColor: const Color(0xFF007AFF),
                    child: const Icon(Icons.qr_code_2, color: Colors.white),
                  ),
                  const SizedBox(width: 8),
                  BouncyButton(
                    onPressed: _exportGstrReport,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    tintColor: const Color(0xFF5856D6),
                    child: const Text(
                      'GSTR',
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
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: LiquidGlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _barcodeController,
                      style: TextStyle(color: p.textPrimary),
                      onSubmitted: (_) => _addByBarcodeOrCustom(),
                      decoration: InputDecoration(
                        icon: Icon(Icons.qr_code_2, color: p.textMuted),
                        hintText: 'Enter barcode / SKU or item name...',
                        hintStyle: TextStyle(
                            color: p.textMuted.withValues(alpha: 0.75)),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  BouncyButton(
                    onPressed: _addByBarcodeOrCustom,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    child: const Text(
                      'Add',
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
        ),
        if (_storage.isNotEmpty)
          SliverToBoxAdapter(
            child: SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _storage.length,
                separatorBuilder: (c, i) => const SizedBox(width: 8),
                itemBuilder: (c, i) {
                  final s = _storage[i];
                  return Center(
                    child: LiquidGlassPill(
                      label:
                          '${s.name} • ₹${(s.sellingPrice > 0 ? s.sellingPrice : 10).toStringAsFixed(0)}',
                      onTap: () => _addStorageItemToCart(s),
                    ),
                  );
                },
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_cart.isEmpty)
                  LiquidGlassCard(
                    child: Column(
                      children: [
                        Text(
                          'Tap a product above or enter barcode/item to start a fast GST bill.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: p.textMuted),
                        ),
                        const SizedBox(height: 10),
                        BouncyButton(
                          onPressed: () => _openCustomItemDialog(),
                          child: const Text(
                            '+ Quick Custom Item',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  LiquidGlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (int i = 0; i < _cart.length; i++)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              '${_cart[i].name} x${_cart[i].quantity}',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              '₹${_cart[i].unitPrice.toStringAsFixed(0)} + ${_cart[i].gstRate.toInt()}% GST',
                              style: TextStyle(color: p.textMuted),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '₹${_cart[i].lineTotal.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: p.textPrimary,
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(Icons.close,
                                      size: 18, color: p.textMuted),
                                  onPressed: () {
                                    SfxService.instance.playDelete();
                                    setState(() => _cart.removeAt(i));
                                  },
                                ),
                              ],
                            ),
                          ),
                        const Divider(),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'Inter-state (IGST instead of CGST+SGST)',
                            style: TextStyle(color: p.textPrimary),
                          ),
                          value: _isInterState,
                          onChanged: (v) {
                            SfxService.instance.playToggle();
                            setState(() => _isInterState = v);
                          },
                        ),
                        Text(
                          'Subtotal: ₹${_subtotal.toStringAsFixed(2)}  •  GST: ₹${_totalGst.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: p.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Grand Total: ₹${_grandTotal.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF007AFF),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _custNameController,
                                style: TextStyle(color: p.textPrimary),
                                decoration: glassInputDecoration(
                                  context,
                                  label: 'Customer Name',
                                ).copyWith(isDense: true),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _custPhoneController,
                                style: TextStyle(color: p.textPrimary),
                                keyboardType: TextInputType.phone,
                                decoration: glassInputDecoration(
                                  context,
                                  label: 'Phone (Loyalty/WA)',
                                ).copyWith(isDense: true),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Payment Split (Cash + Your QR)',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _cashController,
                                style: TextStyle(color: p.textPrimary),
                                keyboardType: TextInputType.number,
                                decoration: glassInputDecoration(
                                  context,
                                  label: 'Cash ₹',
                                ).copyWith(isDense: true),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _qrController,
                                style: TextStyle(color: p.textPrimary),
                                keyboardType: TextInputType.number,
                                decoration: glassInputDecoration(
                                  context,
                                  label: 'QR ₹',
                                ).copyWith(isDense: true),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            BouncyButton(
                              onPressed: _showMyPaymentQr,
                              tintColor: const Color(0xFF6366F1),
                              child: const Row(
                                children: [
                                  Icon(Icons.qr_code, color: Colors.white),
                                  SizedBox(width: 6),
                                  Text(
                                    'My QR',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: BouncyButton(
                                onPressed: _completeBill,
                                tintColor: const Color(0xFF10B981),
                                child: const Text(
                                  'Complete Bill & Soundbox',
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
                ],
                if (_invoices.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Recent Bills',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final inv in _invoices.take(5))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: LiquidGlassCard(
                        onTap: () => _showReceiptSheet(inv),
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${inv.invoiceNumber} • ${inv.customerName}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    'Cash ₹${inv.cashPaid.toInt()} • QR ₹${inv.qrPaid.toInt()}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: p.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '₹${inv.grandTotal.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: Color(0xFF007AFF),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
