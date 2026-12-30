import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import '../models/udhar_entry.dart';
import '../services/invoice_repository.dart';
import '../services/udhar_repository.dart';
import '../theme/liquid_glass.dart';

class UdharScreen extends StatefulWidget {
  final UdharRepository repository;

  const UdharScreen({super.key, required this.repository});

  @override
  State<UdharScreen> createState() => _UdharScreenState();
}

class _UdharScreenState extends State<UdharScreen> {
  List<UdharEntry> _entries = [];
  String _filter = 'All';
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await widget.repository.loadEntries();
    if (mounted) {
      setState(() {
        _entries = list;
        _loading = false;
      });
    }
  }

  String _fmtRupees(double v) {
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v.toStringAsFixed(2);
  }

  Future<void> _openEditor([UdharEntry? existing]) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _UdharEditorSheet(
        existing: existing,
        onSave: (entry) async {
          await widget.repository.saveEntry(entry);
          await _load();
        },
        onDelete: existing == null
            ? null
            : (id) async {
                await widget.repository.deleteEntry(id);
                await _load();
              },
      ),
    );
  }

  Future<void> _openPaymentDialog(UdharEntry entry) async {
    final controller =
        TextEditingController(text: _fmtRupees(entry.remainingAmount));
    final paid = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Payment from ${entry.customerName}'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Amount Paid (₹)',
            prefixText: '₹ ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final amt = double.tryParse(controller.text.trim()) ?? 0;
              Navigator.of(ctx).pop(amt);
            },
            child: const Text('Record'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (paid != null && paid > 0) {
      await widget.repository.recordPayment(entry.id, paid);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalDue =
        _entries.fold<double>(0, (sum, e) => sum + e.remainingAmount);
    final totalPaid = _entries.fold<double>(0, (sum, e) => sum + e.paidAmount);
    final overdueCount = _entries.where((e) => e.isOverdue()).length;

    final filtered = _entries.where((e) {
      final matchesFilter = switch (_filter) {
        'Due' => !e.isSettled,
        'Overdue' => e.isOverdue(),
        'Settled' => e.isSettled,
        _ => true,
      };
      final q = _query.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          e.customerName.toLowerCase().contains(q) ||
          e.contactNumber.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();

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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Udhar Khata',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Due: ₹${_fmtRupees(totalDue)} • Paid: ₹${_fmtRupees(totalPaid)}${overdueCount > 0 ? ' • $overdueCount overdue' : ''}',
                              style: const TextStyle(
                                fontSize: 13,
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
                              'Add Udhar',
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
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: LiquidGlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              borderRadius: 20,
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  icon: Icon(Icons.search, color: Color(0xFF64748B)),
                  hintText: 'Search person name or phone...',
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: ['All', 'Due', 'Overdue', 'Settled']
                  .map(
                    (f) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Center(
                        child: LiquidGlassPill(
                          label: f,
                          selected: _filter == f,
                          onTap: () => setState(() => _filter = f),
                        ),
                      ),
                    ),
                  )
                  .toList(),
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
                        Icons.account_balance_wallet_outlined,
                        size: 48,
                        color: Color(0xFF007AFF),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'No Udhar entries yet',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Tap "Add Udhar" to track customer debt, paid rupees, recovery date, and contact number.',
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
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 120),
            sliver: SliverList.separated(
              itemCount: filtered.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final entry = filtered[index];
                final overdue = entry.isOverdue();
                return LiquidGlassCard(
                  onTap: () => _openEditor(entry),
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              entry.customerName,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: entry.isSettled
                                  ? const Color(0xFF10B981)
                                      .withValues(alpha: 0.18)
                                  : (overdue
                                      ? const Color(0xFFEF4444)
                                          .withValues(alpha: 0.18)
                                      : const Color(0xFFF59E0B)
                                          .withValues(alpha: 0.18)),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              entry.isSettled
                                  ? 'Paid'
                                  : (overdue
                                      ? 'Overdue'
                                      : 'Due ₹${_fmtRupees(entry.remainingAmount)}'),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: entry.isSettled
                                    ? const Color(0xFF047857)
                                    : (overdue
                                        ? const Color(0xFFB91C1C)
                                        : const Color(0xFFB45309)),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Debt: ₹${_fmtRupees(entry.debtAmount)}  •  Paid: ₹${_fmtRupees(entry.paidAmount)}  •  Remaining: ₹${_fmtRupees(entry.remainingAmount)}',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF334155),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Recovery date by ${entry.customerName}: ${entry.formattedRecoveryDate}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: overdue
                              ? const Color(0xFFB91C1C)
                              : const Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (!entry.isSettled &&
                              entry.contactNumber.trim().isNotEmpty)
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  Clipboard.setData(
                                    ClipboardData(text: entry.contactNumber),
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Copied contact: ${entry.contactNumber}',
                                      ),
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF007AFF)
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.phone_outlined,
                                        size: 15,
                                        color: Color(0xFF0051A8),
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          'Due Contact: ${entry.contactNumber}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF0051A8),
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          else
                            const Spacer(),
                          if (!entry.isSettled) ...[
                            const SizedBox(width: 8),
                            BouncyButton(
                              onPressed: () async {
                                final upiId =
                                    await InvoiceRepository().getShopUpiId();
                                final shop =
                                    await InvoiceRepository().getShopName();
                                final amt =
                                    _fmtRupees(entry.remainingAmount);
                                final upiLink =
                                    'upi://pay?pa=${Uri.encodeComponent(upiId)}&pn=${Uri.encodeComponent(shop)}&am=$amt&cu=INR';
                                final msg =
                                    'Hi ${entry.customerName}, gentle reminder from $shop: ₹$amt Udhar is due (Recovery date: ${entry.formattedRecoveryDate}). Pay via UPI: $upiLink';
                                final phone = entry.contactNumber
                                    .replaceAll(RegExp(r'[^0-9]'), '');
                                final uri = Uri.parse(
                                  'https://wa.me/$phone?text=${Uri.encodeComponent(msg)}',
                                );
                                await launchUrl(uri,
                                    mode: LaunchMode.externalApplication);
                              },
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              tintColor: const Color(0xFF007AFF),
                              child: const Text(
                                'Remind',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            BouncyButton(
                              onPressed: () => _openPaymentDialog(entry),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              tintColor: const Color(0xFF10B981),
                              child: const Text(
                                '+ Pay',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ],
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

class _UdharEditorSheet extends StatefulWidget {
  final UdharEntry? existing;
  final Future<void> Function(UdharEntry entry) onSave;
  final Future<void> Function(String id)? onDelete;

  const _UdharEditorSheet({
    this.existing,
    required this.onSave,
    this.onDelete,
  });

  @override
  State<_UdharEditorSheet> createState() => _UdharEditorSheetState();
}

class _UdharEditorSheetState extends State<_UdharEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _debtController;
  late final TextEditingController _paidController;
  late final TextEditingController _contactController;
  late DateTime _recoveryDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.existing?.customerName ?? '');
    _debtController = TextEditingController(
      text: widget.existing != null
          ? widget.existing!.debtAmount.toStringAsFixed(0)
          : '',
    );
    _paidController = TextEditingController(
      text: widget.existing != null
          ? widget.existing!.paidAmount.toStringAsFixed(0)
          : '0',
    );
    _contactController =
        TextEditingController(text: widget.existing?.contactNumber ?? '');
    _recoveryDate = widget.existing?.recoveryDate ??
        DateTime.now().add(const Duration(days: 7));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _debtController.dispose();
    _paidController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _recoveryDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() => _recoveryDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    final debt = double.tryParse(_debtController.text.trim()) ?? 0;
    final paid = double.tryParse(_paidController.text.trim()) ?? 0;

    final entry = UdharEntry(
      id: widget.existing?.id ?? const Uuid().v4(),
      customerName: _nameController.text.trim(),
      debtAmount: debt,
      paidAmount: paid,
      recoveryDate: _recoveryDate,
      contactNumber: _contactController.text.trim(),
      createdAt: widget.existing?.createdAt,
    );
    await widget.onSave(entry);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final d = _recoveryDate.day.toString().padLeft(2, '0');
    final m = _recoveryDate.month.toString().padLeft(2, '0');
    final y = _recoveryDate.year.toString();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.84),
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
                      widget.existing == null ? 'Add Udhar' : 'Edit Udhar',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Person Name',
                        hintText: 'e.g. Donat trunk',
                        filled: true,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Enter person name'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _debtController,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Debt (₹)',
                              hintText: '10',
                              prefixText: '₹ ',
                              filled: true,
                            ),
                            validator: (v) {
                              final n = double.tryParse(v?.trim() ?? '');
                              if (n == null || n <= 0) return 'Enter debt';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _paidController,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Paid (₹)',
                              hintText: '0',
                              prefixText: '₹ ',
                              filled: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LiquidGlassCard(
                      onTap: _pickDate,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today,
                              size: 18, color: Color(0xFF007AFF)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Recovery Date: $d/$m/$y',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          const Text(
                            'Change',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF007AFF),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _contactController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Contact No (if due)',
                        hintText: 'e.g. 123456789',
                        prefixIcon: Icon(Icons.phone_outlined),
                        filled: true,
                      ),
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
                              _saving ? 'Saving...' : 'Save Udhar',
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
