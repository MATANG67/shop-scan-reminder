import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';
import '../models/invoice.dart';
import '../models/shop_ops.dart';
import '../services/invoice_repository.dart';
import '../services/message_templates.dart';
import '../services/note_repository.dart';
import '../services/sfx_service.dart';
import '../services/shop_ops_repository.dart';
import '../services/voice_note_repository.dart';
import '../theme/liquid_glass.dart';
import 'nano_banana_studio_sheet.dart';
import 'notepad_screen.dart';
import 'voice_notes_screen.dart';

class BusinessHubScreen extends StatefulWidget {
  final InvoiceRepository invoiceRepo;
  final ShopOpsRepository opsRepo;
  final NoteRepository noteRepo;
  final VoiceNoteRepository voiceRepo;

  const BusinessHubScreen({
    super.key,
    required this.invoiceRepo,
    required this.opsRepo,
    required this.noteRepo,
    required this.voiceRepo,
  });

  @override
  State<BusinessHubScreen> createState() => _BusinessHubScreenState();
}

class _BusinessHubScreenState extends State<BusinessHubScreen> {
  int _section = 0; // 0: P&L, 1: Suppliers, 2: Staff, 3: Loyalty/Campaign, 4: Notes, 5: Voice
  bool _todayOnly = false;
  List<Invoice> _invoices = [];
  List<ScanSaleRecord> _scanSales = [];
  List<SupplierOrder> _suppliers = [];
  List<StaffMember> _staff = [];
  List<LoyaltyCustomer> _loyalty = [];
  List<ShopExpense> _expenses = [];

  final _campaignController = TextEditingController(
    text: 'Festive Offer! Visit our shop today for 10% OFF + Loyalty Cashback!',
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _campaignController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final inv = await widget.invoiceRepo.loadInvoices();
    final scans = await widget.opsRepo.loadScanSales();
    final sup = await widget.opsRepo.loadSuppliers();
    final stf = await widget.opsRepo.loadStaff();
    final loy = await widget.opsRepo.loadLoyalty();
    final exp = await widget.opsRepo.loadExpenses();
    if (mounted) {
      setState(() {
        _invoices = inv;
        _scanSales = scans;
        _suppliers = sup;
        _staff = stf;
        _loyalty = loy;
        _expenses = exp;
      });
    }
  }

  Future<void> _addExpenseDialog() async {
    SfxService.instance.playSheetOpen();
    final titleCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Shop Expense'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration:
                  const InputDecoration(labelText: 'Expense (e.g. Rent, Light)'),
            ),
            TextField(
              controller: amtCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount (₹)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      await widget.opsRepo.saveExpense(ShopExpense(
        id: const Uuid().v4(),
        title: titleCtrl.text.trim(),
        amount: double.tryParse(amtCtrl.text.trim()) ?? 0,
      ));
      SfxService.instance.playSuccess();
      await _load();
    }
    titleCtrl.dispose();
    amtCtrl.dispose();
  }

  Future<void> _addSupplierDialog() async {
    SfxService.instance.playSheetOpen();
    final supCtrl = TextEditingController();
    final itemCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '50');
    final costCtrl = TextEditingController(text: '500');
    final paidCtrl = TextEditingController(text: '0');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Purchase Order (PO)'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: supCtrl,
                decoration: const InputDecoration(labelText: 'Supplier Name'),
              ),
              TextField(
                controller: itemCtrl,
                decoration: const InputDecoration(labelText: 'Item'),
              ),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Quantity'),
              ),
              TextField(
                controller: costCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Total Cost (₹)'),
              ),
              TextField(
                controller: paidCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Paid (₹)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Create PO'),
          ),
        ],
      ),
    );
    if (ok == true && supCtrl.text.trim().isNotEmpty) {
      await widget.opsRepo.saveSupplier(SupplierOrder(
        id: const Uuid().v4(),
        supplierName: supCtrl.text.trim(),
        itemName: itemCtrl.text.trim(),
        quantity: int.tryParse(qtyCtrl.text.trim()) ?? 1,
        totalCost: double.tryParse(costCtrl.text.trim()) ?? 0,
        paidAmount: double.tryParse(paidCtrl.text.trim()) ?? 0,
      ));
      SfxService.instance.playSuccess();
      await _load();
    }
    supCtrl.dispose();
    itemCtrl.dispose();
    qtyCtrl.dispose();
    costCtrl.dispose();
    paidCtrl.dispose();
  }

  Future<void> _addStaffDialog() async {
    SfxService.instance.playSheetOpen();
    final nameCtrl = TextEditingController();
    final roleCtrl = TextEditingController(text: 'Cashier');
    final shiftCtrl = TextEditingController(text: '9 AM - 9 PM');
    final salCtrl = TextEditingController(text: '12000');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Staff Member'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              TextField(
                controller: roleCtrl,
                decoration: const InputDecoration(labelText: 'Role'),
              ),
              TextField(
                controller: shiftCtrl,
                decoration: const InputDecoration(labelText: 'Shift'),
              ),
              TextField(
                controller: salCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Monthly Salary (₹)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      await widget.opsRepo.saveStaff(StaffMember(
        id: const Uuid().v4(),
        name: nameCtrl.text.trim(),
        role: roleCtrl.text.trim(),
        shift: shiftCtrl.text.trim(),
        monthlySalary: double.tryParse(salCtrl.text.trim()) ?? 0,
      ));
      SfxService.instance.playSuccess();
      await _load();
    }
    nameCtrl.dispose();
    roleCtrl.dispose();
    shiftCtrl.dispose();
    salCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_section == 4) {
      return Column(
        children: [
          _buildSubNav(),
          Expanded(child: NotepadScreen(repository: widget.noteRepo)),
        ],
      );
    }
    if (_section == 5) {
      return Column(
        children: [
          _buildSubNav(),
          Expanded(child: VoiceNotesScreen(repository: widget.voiceRepo)),
        ],
      );
    }

    return Column(
      children: [
        _buildSubNav(),
        Expanded(
          child: TweenAnimationBuilder<double>(
            key: ValueKey<int>(_section),
            tween: Tween<double>(begin: 0.97, end: 1.0),
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 120),
              children: [
                if (_section == 0) _buildAnalytics(),
                if (_section == 1) _buildSuppliers(),
                if (_section == 2) _buildStaff(),
                if (_section == 3) _buildLoyaltyAndCampaigns(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubNav() {
    const labels = [
      'P&L',
      'Suppliers',
      'Staff',
      'Loyalty',
      'Notepad',
      'Voice',
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: SizedBox(
        height: 44,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: labels.length,
          separatorBuilder: (c, i) => const SizedBox(width: 8),
          itemBuilder: (c, i) => Center(
            child: LiquidGlassPill(
              label: labels[i],
              selected: _section == i,
              onTap: () {
                setState(() => _section = i);
                _load();
              },
            ),
          ),
        ),
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Widget _buildAnalytics() {
    final p = GlassPalette.of(context);
    final now = DateTime.now();

    final filteredInvoices = _todayOnly
        ? _invoices.where((i) => _isSameDay(i.createdAt, now)).toList()
        : _invoices;
    final filteredScans = _todayOnly
        ? _scanSales.where((s) => _isSameDay(s.createdAt, now)).toList()
        : _scanSales;
    final filteredExpenses = _todayOnly
        ? _expenses.where((e) => _isSameDay(e.createdAt, now)).toList()
        : _expenses;

    final billSales =
        filteredInvoices.fold<double>(0, (s, i) => s + i.grandTotal);
    final billProfit =
        filteredInvoices.fold<double>(0, (s, i) => s + i.totalProfit);
    final billGst = filteredInvoices.fold<double>(0, (s, i) => s + i.totalGst);

    final scanUnits = filteredScans.fold<int>(0, (s, e) => s + e.quantity);
    final scanRevenue =
        filteredScans.fold<double>(0, (s, e) => s + e.grandTotal);
    final scanCost = filteredScans.fold<double>(0, (s, e) => s + e.totalCost);
    final scanGst = filteredScans.fold<double>(0, (s, e) => s + e.gstAmount);
    final scanProfit = filteredScans.fold<double>(0, (s, e) => s + e.profit);

    final totalSales = billSales + scanRevenue;
    final grossProfit = billProfit + scanProfit;
    final totalGst = billGst + scanGst;
    final expenses = filteredExpenses.fold<double>(0, (s, e) => s + e.amount);
    final netProfit = grossProfit - expenses;
    final cash = filteredInvoices.fold<double>(0, (s, i) => s + i.cashPaid);
    final qr = filteredInvoices.fold<double>(0, (s, i) => s + i.qrPaid);

    // Aggregate top products from scan sales
    final byProduct = <String, ({int qty, double revenue, double profit})>{};
    for (final s in filteredScans) {
      final cur = byProduct[s.productName] ?? (qty: 0, revenue: 0.0, profit: 0.0);
      byProduct[s.productName] = (
        qty: cur.qty + s.quantity,
        revenue: cur.revenue + s.grandTotal,
        profit: cur.profit + s.profit,
      );
    }
    final topProducts = byProduct.entries.toList()
      ..sort((a, b) => b.value.profit.compareTo(a.value.profit));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            LiquidGlassPill(
              label: 'All Time',
              selected: !_todayOnly,
              onTap: () => setState(() => _todayOnly = false),
            ),
            const SizedBox(width: 8),
            LiquidGlassPill(
              label: 'Today',
              selected: _todayOnly,
              onTap: () => setState(() => _todayOnly = true),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LiquidGlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _todayOnly ? "Today's Profit & Loss" : 'Profit & Loss Analytics',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${netProfit >= 0 ? 'Net Profit' : 'Net Loss'}: ${netProfit >= 0 ? '+' : ''}₹${netProfit.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: netProfit >= 0 ? p.successText : p.dangerText,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Total Sales (Scans + Bills): ₹${totalSales.toStringAsFixed(2)}',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              Text(
                'Scan Sales ($scanUnits pcs): ₹${scanRevenue.toStringAsFixed(2)} (Cost ₹${scanCost.toStringAsFixed(2)} • Profit ${scanProfit >= 0 ? '+' : ''}₹${scanProfit.toStringAsFixed(2)})',
                style: TextStyle(color: p.textSecondary, fontSize: 12.5),
              ),
              Text(
                'Billing Sales (${filteredInvoices.length} bills): ₹${billSales.toStringAsFixed(2)} (Profit ${billProfit >= 0 ? '+' : ''}₹${billProfit.toStringAsFixed(2)})',
                style: TextStyle(color: p.textSecondary, fontSize: 12.5),
              ),
              Text(
                'GST Collected: ₹${totalGst.toStringAsFixed(2)}',
                style: TextStyle(color: p.textSecondary),
              ),
              Text(
                'Shop Expenses: ₹${expenses.toStringAsFixed(2)}',
                style: TextStyle(color: p.textSecondary),
              ),
              const Divider(height: 20),
              Text(
                'Bill Collection Summary',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              Text(
                'Cash: ₹${cash.toInt()}  •  QR: ₹${qr.toInt()}',
                style: TextStyle(color: p.textSecondary),
              ),
              const SizedBox(height: 12),
              BouncyButton(
                onPressed: _addExpenseDialog,
                child: const Text(
                  '+ Add Expense',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (topProducts.isNotEmpty) ...[
          const SizedBox(height: 12),
          LiquidGlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Top Scanned Products',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                for (final entry in topProducts.take(5))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${entry.key} (${entry.value.qty} pcs)',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '₹${entry.value.revenue.toStringAsFixed(0)} • ${entry.value.profit >= 0 ? '+' : ''}₹${entry.value.profit.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: entry.value.profit >= 0
                                ? p.successText
                                : p.dangerText,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSuppliers() {
    final p = GlassPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BouncyButton(
          onPressed: _addSupplierDialog,
          child: const Text(
            '+ New Purchase Order (PO)',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 12),
        if (_suppliers.isEmpty)
          LiquidGlassCard(
            child: Text(
              'No supplier Purchase Orders yet.',
              style: TextStyle(color: p.textSecondary),
            ),
          )
        else
          for (final s in _suppliers)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: LiquidGlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${s.supplierName} • ${s.itemName}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      'Qty: ${s.quantity} • Total: ₹${s.totalCost.toInt()} • Paid: ₹${s.paidAmount.toInt()} • Due: ₹${s.dueAmount.toInt()}',
                      style: TextStyle(color: p.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildStaff() {
    final p = GlassPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BouncyButton(
          onPressed: _addStaffDialog,
          child: const Text(
            '+ Add Staff Member',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 12),
        if (_staff.isEmpty)
          LiquidGlassCard(
            child: Text(
              'No staff members added yet.',
              style: TextStyle(color: p.textSecondary),
            ),
          )
        else
          for (final st in _staff)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: LiquidGlassCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${st.name} (${st.role})',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: p.textPrimary,
                            ),
                          ),
                          Text(
                            'Shift: ${st.shift} • Days: ${st.daysPresent} • Balance: ₹${st.balanceSalary.toInt()}',
                            style: TextStyle(color: p.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    BouncyButton(
                      onPressed: () async {
                        await widget.opsRepo.saveStaff(
                          st.copyWith(daysPresent: st.daysPresent + 1),
                        );
                        SfxService.instance.playSuccess();
                        await _load();
                      },
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      tintColor: const Color(0xFF10B981),
                      child: const Text(
                        '+1 Day',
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
      ],
    );
  }

  Widget _buildLoyaltyAndCampaigns() {
    final p = GlassPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LiquidGlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Offer & Campaign Broadcast',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next Template',
                    onPressed: () {
                      SfxService.instance.playToggle();
                      setState(() {
                        _campaignController.text =
                            MessageTemplates.buildOfferBroadcastMessage(
                          shopName: 'Our Shop',
                          seed: DateTime.now().millisecond,
                        );
                      });
                    },
                    icon: const Icon(
                      Icons.auto_awesome_motion_rounded,
                      color: Color(0xFF007AFF),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _campaignController,
                maxLines: 3,
                style: TextStyle(color: p.textPrimary),
                decoration: glassInputDecoration(
                  context,
                  label: 'Broadcast Message',
                ),
              ),
              const SizedBox(height: 10),
              BouncyButton(
                onPressed: () => SharePlus.instance.share(
                  ShareParams(text: _campaignController.text.trim()),
                ),
                child: const Text(
                  'Share Offer via WhatsApp / Apps',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              BouncyButton(
                onPressed: () => showLiquidModalSheet<void>(
                  context: context,
                  builder: (_) => NanoBananaStudioSheet(
                    shareCaption: _campaignController.text.trim(),
                  ),
                ),
                tintColor: const Color(0xFF6366F1),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.auto_awesome, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'AI Poster Studio (Beta)',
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
        const SizedBox(height: 14),
        Text(
          'Loyalty Points & Cashback',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: p.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        if (_loyalty.isEmpty)
          LiquidGlassCard(
            child: Text(
              'Enter customer phone numbers while billing to earn Loyalty Points automatically (1 pt per ₹20).',
              style: TextStyle(color: p.textSecondary),
            ),
          )
        else
          for (final c in _loyalty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: LiquidGlassCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${c.name} (${c.phone})',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                          Text(
                            'Spent: ₹${c.totalSpent.toStringAsFixed(0)}',
                            style: TextStyle(color: p.textMuted),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${c.points} pts',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF007AFF),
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
