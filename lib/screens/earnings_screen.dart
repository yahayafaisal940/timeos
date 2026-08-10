// lib/screens/earnings_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../db/database_helper.dart';
import '../models/models.dart';
import '../theme.dart';

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});
  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  List<Project> _projects = [];
  Map<int, List<Payment>> _payments = {};
  bool _loading = true;

  double get _totalAgreed => _projects.fold(0, (s, p) => s + p.agreedAmount);
  double get _totalPaid => _projects.fold(0, (s, p) => s + p.amountPaid);
  double get _totalOwed => _totalAgreed - _totalPaid;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final all = await DatabaseHelper.instance.getProjects();
    final relevant = all.where((p) => p.status != 'cancelled').toList();
    final paysMap = <int, List<Payment>>{};
    for (final p in relevant) {
      paysMap[p.id!] =
          await DatabaseHelper.instance.getPaymentsForProject(p.id!);
    }
    if (mounted) {
      setState(() {
        _projects = relevant;
        _payments = paysMap;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Earnings')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              color: AppColors.accent,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                children: [
                  _buildSummaryCard(),
                  const SizedBox(height: 20),
                  const SectionHeader(title: 'Per-Client Breakdown'),
                  if (_projects.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(40),
                      decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border)),
                      child: const Column(children: [
                        Icon(Icons.account_balance_wallet_outlined,
                            size: 44, color: AppColors.textMuted),
                        SizedBox(height: 10),
                        Text('No clients yet',
                            style: TextStyle(color: AppColors.textMuted)),
                        SizedBox(height: 4),
                        Text(
                            'Add a project with an agreed amount to start tracking',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: AppColors.textMuted, fontSize: 12)),
                      ]),
                    )
                  else
                    ..._projects.map((p) => _ClientCard(
                          project: p,
                          payments: _payments[p.id] ?? [],
                          onAddPayment: () => _showPaymentSheet(p),
                          onDeletePayment: _deletePayment,
                        )),
                ],
              ),
            ),
    );
  }

  Widget _buildSummaryCard() {
    final pct =
        _totalAgreed > 0 ? (_totalPaid / _totalAgreed).clamp(0.0, 1.0) : 0.0;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.accent, AppColors.accentDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: AppColors.accent.withValues(alpha: 0.25),
              blurRadius: 20,
              offset: const Offset(0, 8)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Outstanding Balance',
            style: GoogleFonts.poppins(
                fontSize: 10,
                color: Colors.white.withValues(alpha: 0.65),
                letterSpacing: 1)),
        const SizedBox(height: 6),
        Text(fmtGHS(_totalOwed),
            style: GoogleFonts.poppins(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: Colors.white)),
        const SizedBox(height: 18),
        Row(children: [
          _summaryCol('Agreed', fmtGHS(_totalAgreed)),
          _summaryCol('Received', fmtGHS(_totalPaid)),
          _summaryCol('Collected', '${(pct * 100).toInt()}%'),
        ]),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 6,
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
      ]),
    );
  }

  Widget _summaryCol(String label, String value) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: GoogleFonts.poppins(
                  fontSize: 9,
                  color: Colors.white.withValues(alpha: 0.6),
                  letterSpacing: 0.5)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13),
              overflow: TextOverflow.ellipsis),
        ]),
      );

  void _showPaymentSheet(Project p) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _PaymentFormSheet(project: p, onSaved: _load),
      );

  Future<void> _deletePayment(Payment pay) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Payment?'),
        content:
            Text('Remove ${fmtGHS(pay.amount)} from ${fmtDate(pay.datePaid)}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child:
                  const Text('Remove', style: TextStyle(color: AppColors.red))),
        ],
      ),
    );
    if (ok == true) {
      await DatabaseHelper.instance.deletePayment(pay);
      _load();
    }
  }
}

// ── Client card ────────────────────────────────────────────────────────────

class _ClientCard extends StatefulWidget {
  final Project project;
  final List<Payment> payments;
  final VoidCallback onAddPayment;
  final Function(Payment) onDeletePayment;
  const _ClientCard({
    required this.project,
    required this.payments,
    required this.onAddPayment,
    required this.onDeletePayment,
  });
  @override
  State<_ClientCard> createState() => _ClientCardState();
}

class _ClientCardState extends State<_ClientCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.project;
    final pct = p.paymentPct;
    final balColor = p.balance <= 0 ? AppColors.green : AppColors.amber;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: [
        // Header
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(p.clientName,
                          style: GoogleFonts.poppins(
                              fontSize: 10,
                              color: AppColors.textMuted,
                              letterSpacing: 0.5)),
                      const SizedBox(height: 2),
                      Text(p.title,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 15),
                          overflow: TextOverflow.ellipsis),
                    ])),
                // Add payment button
                GestureDetector(
                  onTap: widget.onAddPayment,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.accentLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(children: [
                      Icon(Icons.add_rounded,
                          size: 14, color: AppColors.accent),
                      SizedBox(width: 4),
                      Text('Payment',
                          style: TextStyle(
                              color: AppColors.accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                    _expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: AppColors.textMuted,
                    size: 18),
              ]),
              const SizedBox(height: 14),
              // Amounts row
              Row(children: [
                _amountCol(
                    'Agreed', fmtGHS(p.agreedAmount), AppColors.textPrimary),
                _amountCol('Received', fmtGHS(p.amountPaid), AppColors.green),
                _amountCol('Balance', fmtGHS(p.balance), balColor),
                _amountCol('Done', '${(pct * 100).toInt()}%', AppColors.accent),
              ]),
              const SizedBox(height: 10),
              // Payment progress
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 6,
                  backgroundColor: AppColors.surfaceAlt,
                  color: AppColors.green,
                ),
              ),
            ]),
          ),
        ),

        // Expanded payment history
        if (_expanded) ...[
          const Divider(height: 1),
          if (widget.payments.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                const Icon(Icons.info_outline_rounded,
                    size: 14, color: AppColors.textMuted),
                const SizedBox(width: 8),
                Text('No payments logged yet.',
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 13)),
              ]),
            )
          else
            ...widget.payments.map((pay) => _PaymentRow(
                  payment: pay,
                  onDelete: () => widget.onDeletePayment(pay),
                )),
          const SizedBox(height: 4),
        ],
      ]),
    );
  }

  Widget _amountCol(String label, String value, Color color) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: GoogleFonts.poppins(
                  fontSize: 9, color: AppColors.textMuted, letterSpacing: 0.5)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.w700, fontSize: 12, color: color),
              overflow: TextOverflow.ellipsis),
        ]),
      );
}

class _PaymentRow extends StatelessWidget {
  final Payment payment;
  final VoidCallback onDelete;
  const _PaymentRow({required this.payment, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: AppColors.greenLight,
              borderRadius: BorderRadius.circular(8)),
          child: const Icon(Icons.arrow_downward_rounded,
              color: AppColors.green, size: 14),
        ),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(fmtGHS(payment.amount),
              style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: AppColors.green)),
          if (payment.note.isNotEmpty)
            Text(payment.note,
                style:
                    const TextStyle(fontSize: 12, color: AppColors.textMuted)),
        ])),
        Text(fmtDate(payment.datePaid),
            style:
                GoogleFonts.poppins(fontSize: 10, color: AppColors.textMuted)),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: onDelete,
          child: const Icon(Icons.close_rounded,
              size: 16, color: AppColors.textMuted),
        ),
      ]),
    );
  }
}

// ── Payment form ───────────────────────────────────────────────────────────

class _PaymentFormSheet extends StatefulWidget {
  final Project project;
  final VoidCallback onSaved;
  const _PaymentFormSheet({required this.project, required this.onSaved});
  @override
  State<_PaymentFormSheet> createState() => _PaymentFormSheetState();
}

class _PaymentFormSheetState extends State<_PaymentFormSheet> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  DateTime _date = DateTime.now();

  Future<void> _save() async {
    final amt = double.tryParse(_amount.text);
    if (amt == null || amt <= 0) return;
    await DatabaseHelper.instance.insertPayment(Payment(
      projectId: widget.project.id!,
      amount: amt,
      datePaid: _date.toIso8601String().split('T')[0],
      note: _note.text.trim(),
    ));
    if (mounted) Navigator.pop(context);
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          0, 0, 0, MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SheetHandle(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Log Payment',
                            style: GoogleFonts.poppins(
                                fontSize: 17, fontWeight: FontWeight.w700)),
                        Text(widget.project.clientName,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textMuted)),
                      ]),
                  TextButton(
                    onPressed: _save,
                    child: const Text('Save',
                        style: TextStyle(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w700)),
                  ),
                ]),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(children: [
              TextField(
                controller: _amount,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Amount (GHS)',
                  prefixText: 'GHS ',
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (d != null) setState(() => _date = d);
                },
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Date Paid'),
                  child: Text(fmtDate(_date.toIso8601String()),
                      style: const TextStyle(fontSize: 14)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _note,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  hintText: 'e.g. First installment',
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
