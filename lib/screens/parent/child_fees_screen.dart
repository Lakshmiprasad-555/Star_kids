import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';

// ═════════════════════════════════════════════════════════════════════════════
//  PARENT — CHILD FEES SCREEN
//  View-only. No pay button. Shows pending + payment history per child.
// ═════════════════════════════════════════════════════════════════════════════

class ChildFeesScreen extends StatefulWidget {
  const ChildFeesScreen({super.key});
  @override
  State<ChildFeesScreen> createState() => _ChildFeesScreenState();
}

class _ChildFeesScreenState extends State<ChildFeesScreen> {
  List _grouped = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.getMyChildFees();
    if (!mounted) return;
    setState(() {
      if (res['success'] == true) _grouped = res['data'] ?? [];
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fee Details')),
      body: _loading
          ? const LoadingWidget()
          : _grouped.isEmpty
              ? const EmptyState(
                  message: 'No fee records found',
                  icon: Icons.payments_outlined,
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _grouped.length,
                    itemBuilder: (_, i) => _ChildFeeCard(group: _grouped[i]),
                  ),
                ),
    );
  }
}

// ── Per-child card ─────────────────────────────────────────────────────────────
class _ChildFeeCard extends StatefulWidget {
  final Map<String, dynamic> group;
  const _ChildFeeCard({required this.group});
  @override
  State<_ChildFeeCard> createState() => _ChildFeeCardState();
}

class _ChildFeeCardState extends State<_ChildFeeCard> {
  bool _showHistory = false;

  @override
  Widget build(BuildContext context) {
    final student = widget.group['student'] ?? {};
    final pending = widget.group['pendingFees'] as List? ?? [];
    final paid = widget.group['paidHistory'] as List? ?? [];
    final totalPaid = (widget.group['totalPaid'] as num?)?.toDouble() ?? 0;
    final totalPending =
        (widget.group['totalPending'] as num?)?.toDouble() ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Student header ──────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [AppTheme.primary, AppTheme.accent]),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(children: [
            const Icon(Icons.child_care, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(student['name'] ?? '',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16)),
                  Text(
                    'Class ${student['class']} • ${student['admissionNo']}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ]),
        ),
        const SizedBox(height: 12),

        // ── Total summary ───────────────────────────────────────────────────
        Row(children: [
          Expanded(
              child: _TotalCard(
                  label: 'Total Paid',
                  amount: totalPaid,
                  color: AppTheme.success)),
          const SizedBox(width: 10),
          Expanded(
              child: _TotalCard(
                  label: 'Total Pending',
                  amount: totalPending,
                  color: AppTheme.danger)),
        ]),
        const SizedBox(height: 16),

        // ── Pending fees ────────────────────────────────────────────────────
        if (pending.isNotEmpty) ...[
          const Text('Pending / Partial',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.danger,
                  fontSize: 14)),
          const SizedBox(height: 6),
          ...pending.map((f) => _FeeRow(
                fee: f,
                isPending: true,
              )),
          const SizedBox(height: 16),
        ] else ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.success.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.success.withOpacity(0.3)),
            ),
            child: const Row(children: [
              Icon(Icons.check_circle, color: AppTheme.success, size: 18),
              SizedBox(width: 8),
              Text('All fees cleared!',
                  style: TextStyle(color: AppTheme.success)),
            ]),
          ),
          const SizedBox(height: 16),
        ],

        // ── Payment history (collapsible) ───────────────────────────────────
        if (paid.isNotEmpty) ...[
          GestureDetector(
            onTap: () => setState(() => _showHistory = !_showHistory),
            child: Row(children: [
              const Text('Payment History',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.success,
                      fontSize: 14)),
              const Spacer(),
              Icon(
                _showHistory
                    ? Icons.keyboard_arrow_up
                    : Icons.keyboard_arrow_down,
                color: AppTheme.success,
              ),
            ]),
          ),
          if (_showHistory) ...[
            const SizedBox(height: 6),
            ...paid.map((f) => _FeeRow(fee: f, isPending: false)),
          ],
          const SizedBox(height: 16),
        ],

        // ── Offline payment notice ──────────────────────────────────────────
        Container(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.blue.shade200),
          ),
          child: const Row(children: [
            Icon(Icons.info_outline, color: Colors.blue, size: 18),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Fees are paid at school only. Please contact the principal for any queries or discrepancies.',
                style: TextStyle(fontSize: 12, color: Colors.blue),
              ),
            ),
          ]),
        ),
      ],
    );
  }
}

// ── Individual fee row ────────────────────────────────────────────────────────
class _FeeRow extends StatelessWidget {
  final dynamic fee;
  final bool isPending;
  const _FeeRow({required this.fee, required this.isPending});

  @override
  Widget build(BuildContext context) {
    final status = fee['status'] ?? (isPending ? 'pending' : 'paid');
    final isPartial = status == 'partial';

    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor:
              isPending ? const Color(0xFFFFEBEE) : const Color(0xFFE8F5E9),
          child: Icon(
            isPartial
                ? Icons.pie_chart
                : isPending
                    ? Icons.pending
                    : Icons.check_circle,
            color: isPartial
                ? Colors.orange
                : isPending
                    ? AppTheme.danger
                    : AppTheme.success,
            size: 20,
          ),
        ),
        title: Text(fee['feeType'] ?? '',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(fee['month'] ?? ''),
            if (!isPending && fee['receiptNo'] != null)
              Text('Receipt: ${fee['receiptNo']}',
                  style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              isPending ? 'Rs. ${fee['amount']}' : 'Rs. ${fee['paidAmount']}',
              style: TextStyle(
                  color: isPartial
                      ? Colors.orange
                      : isPending
                          ? AppTheme.danger
                          : AppTheme.success,
                  fontWeight: FontWeight.bold,
                  fontSize: 13),
            ),
            if (isPartial && isPending)
              Text(
                'Balance: Rs. ${(fee['amount'] as num) - (fee['paidAmount'] as num? ?? 0)}',
                style: const TextStyle(fontSize: 10, color: Colors.orange),
              ),
            StatusChip(status: status),
          ],
        ),
        isThreeLine: !isPending && fee['receiptNo'] != null,
      ),
    );
  }
}

// ── Total summary card ────────────────────────────────────────────────────────
class _TotalCard extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;
  const _TotalCard(
      {required this.label, required this.amount, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(children: [
        Text(
          'Rs. ${amount.toStringAsFixed(0)}',
          style: TextStyle(
              fontSize: 18, fontWeight: FontWeight.bold, color: color),
        ),
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
      ]),
    );
  }
}
