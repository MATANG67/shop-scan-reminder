import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import '../models/invoice.dart';
import '../models/storage_item.dart';
import '../services/invoice_repository.dart';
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
  final _upiController = TextEditingController(text: '0');
  final _cardController = TextEditingController(text: '0');

  List<StorageItem> _storage = [];
  List<Invoice> _invoices = [];
  final List<InvoiceLine> _cart = [];
  bool _isInterState = false;
  String _shopUpi = 'shop@upi';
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
    _upiController.dispose();
    _cardController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final storage = await widget.storageRepo.loadItems();
    final invoices = await widget.invoiceRepo.loadInvoices();
    final upi = await widget.invoiceRepo.getShopUpiId();
    final name = await widget.invoiceRepo.getShopName();
    if (mounted) {
      setState(() {
        _storage = storage;
        _invoices = invoices;
        _shopUpi = upi;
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Out of stock! You have only ${item.stockQuantity} ${item.name}.'),
        ),
      );
      return;
    }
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
      _upiController.text = _grandTotal.toStringAsFixed(0);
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
                  quantity: (int.tryParse(qtyCtrl.text.trim()) ?? 1).clamp(1, 9999),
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
      setState(() {
        _cart.add(added);
        _upiController.text = _grandTotal.toStringAsFixed(0);
      });
    }
  }

  Future<void> _showDynamicUpiQr() async {
    final upiAmt =
        double.tryParse(_upiController.text.trim()) ?? _grandTotal;
    final amount = upiAmt > 0 ? upiAmt : _grandTotal;
    final upiCtrl = TextEditingController(text: _shopUpi);

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final upiUri =
              'upi://pay?pa=${Uri.encodeComponent(upiCtrl.text.trim())}&pn=${Uri.encodeComponent(_shopName)}&am=${amount.toStringAsFixed(2)}&cu=INR';
          return AlertDialog(
            title: Text('Dynamic UPI QR • ₹${amount.toStringAsFixed(2)}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BarcodeWidget(
                  barcode: Barcode.qrCode(),
                  data: upiUri,
                  width: 210,
                  height: 210,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: upiCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Shop UPI ID',
                    hintText: 'yourname@upi',
                  ),
                  onChanged: (_) => setDlg(() {}),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  await widget.invoiceRepo.setShopUpiId(upiCtrl.text.trim());
                  if (mounted) setState(() => _shopUpi = upiCtrl.text.trim());
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text('Save UPI & Close'),
              ),
            ],
          );
        },
      ),
    );
    upiCtrl.dispose();
  }

  Future<void> _completeBill() async {
    if (_cart.isEmpty) return;
    final cash = double.tryParse(_cashController.text.trim()) ?? 0;
    final upi = double.tryParse(_upiController.text.trim()) ?? 0;
    final card = double.tryParse(_cardController.text.trim()) ?? 0;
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
      upiPaid: upi,
      cardPaid: card,
    );

    await widget.invoiceRepo.saveInvoice(invoice);

    // Deduct stock from Storage
    for (final line in _cart) {
      for (final s in _storage) {
        if (s.id == line.itemId) {
          await widget.storageRepo.saveItem(
            s.copyWith(stockQuantity: (s.stockQuantity - line.quantity).clamp(0, 999999)),
          );
        }
      }
    }

    // Award Loyalty Points if phone provided
    await widget.opsRepo.addLoyaltyPoints(
      name: invoice.customerName,
      phone: invoice.customerPhone,
      spent: invoice.grandTotal,
    );

    // Voice Alert Soundbox
    final paidTotal = invoice.totalPaid > 0 ? invoice.totalPaid : invoice.grandTotal;
    final method = upi > 0
        ? 'UPI'
        : (card > 0 ? 'Card' : 'Cash');
    await SoundboxService.instance.speakPayment(
      amount: paidTotal,
      method: method,
    );

    if (!mounted) return;
    setState(() {
      _cart.clear();
      _cashController.text = '0';
      _upiController.text = '0';
      _cardController.text = '0';
    });
    await _load();
    if (mounted) {
      _showReceiptSheet(invoice);
    }
  }

  Future<void> _showReceiptSheet(Invoice inv) async {
    int width = 32;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final text = inv.formatThermalReceipt(
            width: width,
            shopName: _shopName,
          );
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Thermal & Digital Receipt',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      ChoiceChip(
                        label: const Text('2-inch'),
                        selected: width == 32,
                        onSelected: (_) => setSheet(() => width = 32),
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: const Text('3-inch'),
                        selected: width == 48,
                        onSelected: (_) => setSheet(() => width = 48),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      text,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => Share.share(text),
                          icon: const Icon(Icons.print_outlined),
                          label: const Text('Share / Print'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () async {
                            final phone = inv.customerPhone.replaceAll(
                                RegExp(r'[^0-9]'), '');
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
            onPressed: () => Share.share(csv, subject: 'GSTR Report CSV'),
            icon: const Icon(Icons.share),
            label: const Text('Export CSV'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                          'POS Billing & GST',
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_invoices.length} bills • Total ₹${_grandTotal.toStringAsFixed(2)}',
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
                      onSubmitted: (_) => _addByBarcodeOrCustom(),
                      decoration: const InputDecoration(
                        icon: Icon(Icons.qr_code_2),
                        hintText: 'Enter barcode / SKU or item name...',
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
                        const Text(
                          'Tap a product above or enter barcode/item to start a fast GST bill.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFF475569)),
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
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '₹${_cart[i].unitPrice.toStringAsFixed(0)} + ${_cart[i].gstRate.toInt()}% GST',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '₹${_cart[i].lineTotal.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close, size: 18),
                                  onPressed: () =>
                                      setState(() => _cart.removeAt(i)),
                                ),
                              ],
                            ),
                          ),
                        const Divider(),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Inter-state (IGST instead of CGST+SGST)'),
                          value: _isInterState,
                          onChanged: (v) => setState(() => _isInterState = v),
                        ),
                        Text(
                          'Subtotal: ₹${_subtotal.toStringAsFixed(2)}  •  GST: ₹${_totalGst.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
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
                                decoration: const InputDecoration(
                                  labelText: 'Customer Name',
                                  isDense: true,
                                  filled: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _custPhoneController,
                                keyboardType: TextInputType.phone,
                                decoration: const InputDecoration(
                                  labelText: 'Phone (Loyalty/WA)',
                                  isDense: true,
                                  filled: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Multi-Payment Split (Cash + UPI + Card)',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _cashController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Cash ₹',
                                  isDense: true,
                                  filled: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: TextField(
                                controller: _upiController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'UPI ₹',
                                  isDense: true,
                                  filled: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: TextField(
                                controller: _cardController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Card ₹',
                                  isDense: true,
                                  filled: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            BouncyButton(
                              onPressed: _showDynamicUpiQr,
                              tintColor: const Color(0xFF6366F1),
                              child: const Row(
                                children: [
                                  Icon(Icons.qr_code, color: Colors.white),
                                  SizedBox(width: 6),
                                  Text(
                                    'UPI QR',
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
                  const Text(
                    'Recent Bills',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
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
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700),
                                  ),
                                  Text(
                                    'Cash ₹${inv.cashPaid.toInt()} • UPI ₹${inv.upiPaid.toInt()} • Card ₹${inv.cardPaid.toInt()}',
                                    style: const TextStyle(
                                        fontSize: 12, color: Color(0xFF475569)),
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
