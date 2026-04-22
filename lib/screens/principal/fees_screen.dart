import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';

// ═════════════════════════════════════════════════════════════════════════════
//  PRINCIPAL — FEE MANAGEMENT SCREEN
//  Tab 1: Summary  Tab 2: Class-wise list  Tab 3: Defaulters
// ═════════════════════════════════════════════════════════════════════════════

class FeesScreen extends StatefulWidget {
  const FeesScreen({super.key});
  @override
  State<FeesScreen> createState() => _FeesScreenState();
}

class _FeesScreenState extends State<FeesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  Map<String, dynamic>? _summary;
  List _defaulters = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final r1 = await ApiService.getFeeSummary();
    final r2 = await ApiService.getFeeDefaulters();
    if (!mounted) return;
    setState(() {
      if (r1['success'] == true) _summary = r1['data'];
      if (r2['success'] == true) _defaulters = r2['data'] ?? [];
      _loading = false;
    });
  }

  // ── Assign fees to all students ───────────────────────────────────────────
  Future<void> _assignFees() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Assign Fees'),
        content: const Text(
            'This will create fee records for all active students based on their class fee structure.\n\nStudents who already have a record this year will be skipped.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Assign')),
        ],
      ),
    );
    if (confirm != true) return;

    final res = await ApiService.assignFees();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(res['message'] ?? 'Done'),
      backgroundColor: AppTheme.success,
    ));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fee Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_balance_wallet_outlined),
            tooltip: 'Fee Structure',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const FeeStructureScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.send),
            tooltip: 'Send Reminders',
            onPressed: () async {
              final res = await ApiService.sendFeeReminders();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(res['message'] ?? 'Reminders sent'),
                backgroundColor: AppTheme.success,
              ));
            },
          ),
          IconButton(
            icon: const Icon(Icons.people_alt_outlined),
            tooltip: 'Assign Fees to Students',
            onPressed: _assignFees,
          ),
        ],
        bottom: TabBar(
          controller: _tab,
          indicatorColor: AppTheme.gold,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Summary'),
            Tab(text: 'By Class'),
            Tab(text: 'Defaulters'),
          ],
        ),
      ),
      body: _loading
          ? const LoadingWidget()
          : TabBarView(controller: _tab, children: [
              _SummaryTab(summary: _summary, onRefresh: _load),
              const _ClassTab(),
              _DefaultersTab(defaulters: _defaulters, onRefresh: _load),
            ]),
    );
  }
}

// ── Summary Tab ───────────────────────────────────────────────────────────────
class _SummaryTab extends StatelessWidget {
  final Map<String, dynamic>? summary;
  final VoidCallback onRefresh;
  const _SummaryTab({required this.summary, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final s = summary;
    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          _BigCard(
              label: 'Total Collected',
              amount: s?['totalCollected'] ?? 0,
              color: AppTheme.success,
              icon: Icons.check_circle),
          const SizedBox(height: 10),
          _BigCard(
              label: 'Total Pending',
              amount: s?['totalPending'] ?? 0,
              color: AppTheme.danger,
              icon: Icons.pending),
          const SizedBox(height: 10),
          _BigCard(
              label: 'Total Annual',
              amount: s?['totalAnnual'] ?? 0,
              color: AppTheme.primary,
              icon: Icons.account_balance),
          const SizedBox(height: 20),
          // Status breakdown
          if (s != null)
            _StatusBreakdown(
                byStatus: s['byStatus'] ?? {}, total: s['studentCount'] ?? 0),
        ]),
      ),
    );
  }
}

class _StatusBreakdown extends StatelessWidget {
  final Map byStatus;
  final int total;
  const _StatusBreakdown({required this.byStatus, required this.total});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$total students',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 12),
            _StatusRow('Fully Paid', byStatus['paid'] ?? 0, AppTheme.success),
            _StatusRow('Partial', byStatus['partial'] ?? 0, Colors.orange),
            _StatusRow('Unpaid', byStatus['unpaid'] ?? 0, AppTheme.danger),
            _StatusRow('Waived', byStatus['waived'] ?? 0, Colors.grey),
          ],
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  const _StatusRow(this.label, this.count, this.color);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Expanded(child: Text(label)),
        Text('$count students',
            style: const TextStyle(fontWeight: FontWeight.w500)),
      ]),
    );
  }
}

// ── Class Tab ─────────────────────────────────────────────────────────────────
class _ClassTab extends StatefulWidget {
  const _ClassTab();
  @override
  State<_ClassTab> createState() => _ClassTabState();
}

class _ClassTabState extends State<_ClassTab> {
  int _selectedClass = 1;
  List _students = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load(1);
  }

  Future<void> _load(int classNo) async {
    setState(() {
      _loading = true;
      _students = [];
    });
    final res = await ApiService.getClassFees(classNo);
    if (!mounted) return;
    setState(() {
      if (res['success'] == true) _students = res['data'] ?? [];
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      // Class picker
      Container(
        height: 48,
        color: AppTheme.primary.withOpacity(0.05),
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          itemCount: 7,
          itemBuilder: (_, i) {
            final cn = i + 1;
            final sel = cn == _selectedClass;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text('Class $cn'),
                selected: sel,
                selectedColor: AppTheme.primary,
                labelStyle: TextStyle(
                    color: sel ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.w500),
                onSelected: (_) {
                  setState(() => _selectedClass = cn);
                  _load(cn);
                },
              ),
            );
          },
        ),
      ),
      Expanded(
        child: _loading
            ? const LoadingWidget()
            : _students.isEmpty
                ? const EmptyState(
                    message:
                        'No fee records for this class.\nAssign fees first.',
                    icon: Icons.payments_outlined)
                : RefreshIndicator(
                    onRefresh: () => _load(_selectedClass),
                    child: ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _students.length,
                      itemBuilder: (_, i) {
                        final entry = _students[i];
                        final student = entry['student'] ?? {};
                        final status = entry['status'] ?? 'not_assigned';
                        final balance =
                            (entry['balance'] as num?)?.toDouble() ?? 0;
                        final paid =
                            (entry['amountPaid'] as num?)?.toDouble() ?? 0;

                        Color statusColor = Colors.grey;
                        if (status == 'paid') statusColor = AppTheme.success;
                        if (status == 'partial') statusColor = Colors.orange;
                        if (status == 'unpaid') statusColor = AppTheme.danger;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: statusColor.withOpacity(0.1),
                              child: Icon(
                                status == 'paid'
                                    ? Icons.check_circle
                                    : status == 'partial'
                                        ? Icons.pie_chart
                                        : status == 'waived'
                                            ? Icons.remove_circle
                                            : Icons.pending,
                                color: statusColor,
                                size: 22,
                              ),
                            ),
                            title: Text(student['name'] ?? '',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            subtitle: Text(
                                'Adm: ${student['admissionNo'] ?? '-'}  •  Annual: Rs. ${entry['annualAmount'] ?? '-'}'),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (paid > 0)
                                  Text('Paid: Rs. ${paid.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppTheme.success,
                                          fontWeight: FontWeight.w500)),
                                if (balance > 0)
                                  Text('Due: Rs. ${balance.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppTheme.danger,
                                          fontWeight: FontWeight.w500)),
                                if (status == 'paid')
                                  const Text('Cleared',
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: AppTheme.success)),
                                if (status == 'waived')
                                  const Text('Waived',
                                      style: TextStyle(
                                          fontSize: 11, color: Colors.grey)),
                              ],
                            ),
                            onTap: () {
                              final sid = student['_id']?.toString();
                              if (sid == null) return;
                              Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => StudentFeeDetailScreen(
                                      studentId: sid,
                                      studentName:
                                          student['name']?.toString() ?? '',
                                      readOnly: false,
                                    ),
                                  )).then((_) => _load(_selectedClass));
                            },
                          ),
                        );
                      },
                    ),
                  ),
      ),
    ]);
  }
}

// ── Defaulters Tab ────────────────────────────────────────────────────────────
class _DefaultersTab extends StatelessWidget {
  final List defaulters;
  final VoidCallback onRefresh;
  const _DefaultersTab({required this.defaulters, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    if (defaulters.isEmpty) {
      return const EmptyState(
          message: 'No pending fees! 🎉', icon: Icons.check_circle_outline);
    }
    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: defaulters.length,
        itemBuilder: (_, i) {
          final f = defaulters[i];
          final student = f['studentId'] ?? {};
          final parent = student['parentId'] ?? {};
          final balance = (f['balance'] as num?)?.toDouble() ?? 0;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(student['name'] ?? '',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        'Class ${student['class']} • Adm: ${student['admissionNo'] ?? '-'}'),
                    Text(
                        'Parent: ${parent['name'] ?? '-'} • ${parent['phone'] ?? '-'}',
                        style:
                            const TextStyle(fontSize: 12, color: Colors.grey)),
                  ]),
              trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Rs. ${balance.toStringAsFixed(0)}',
                        style: const TextStyle(
                            color: AppTheme.danger,
                            fontWeight: FontWeight.bold,
                            fontSize: 14)),
                    StatusChip(status: f['status'] ?? 'unpaid'),
                  ]),
              isThreeLine: true,
              onTap: () {
                final sid = student['_id']?.toString();
                if (sid == null) return;
                Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StudentFeeDetailScreen(
                        studentId: sid,
                        studentName: student['name']?.toString() ?? '',
                        readOnly: false,
                      ),
                    )).then((_) => onRefresh());
              },
            ),
          );
        },
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
//  STUDENT FEE DETAIL SCREEN
//  Shows annual amount, balance, and full payment ledger.
//  Principal: can record payment, edit amount, waive.
//  Teacher:   readOnly=true — view only.
// ═════════════════════════════════════════════════════════════════════════════

class StudentFeeDetailScreen extends StatefulWidget {
  final String studentId;
  final String studentName;
  final bool readOnly;
  const StudentFeeDetailScreen({
    super.key,
    required this.studentId,
    required this.studentName,
    this.readOnly = false,
  });

  @override
  State<StudentFeeDetailScreen> createState() => _StudentFeeDetailScreenState();
}

class _StudentFeeDetailScreenState extends State<StudentFeeDetailScreen> {
  Map<String, dynamic>? _fee;
  bool _loading = true;
  final _fmt = DateFormat('dd MMM yyyy');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.getStudentFee(widget.studentId);
    if (!mounted) return;
    setState(() {
      _fee = res['success'] == true ? res['data'] : null;
      _loading = false;
    });
  }

  // ── Record Payment ────────────────────────────────────────────────────────
  void _recordPayment() {
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Record Payment'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(
              'Balance: Rs. ${(_fee?['balance'] as num?)?.toStringAsFixed(0) ?? '-'}',
              style: const TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 12),
          AppTextField(
              label: 'Amount Received (Rs)',
              controller: amtCtrl,
              keyboardType: TextInputType.number),
          const SizedBox(height: 12),
          AppTextField(
              label: 'Note (e.g. April instalment, Cash)',
              controller: noteCtrl),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final amt = double.tryParse(amtCtrl.text);
              if (amt == null || amt <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Enter a valid amount'),
                    backgroundColor: AppTheme.danger));
                return;
              }
              Navigator.pop(context);
              final res = await ApiService.recordPayment(widget.studentId, amt,
                  note: noteCtrl.text);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(res['message'] ?? 'Payment recorded'),
                backgroundColor: AppTheme.success,
              ));
              _load();
            },
            child: const Text('Save Payment'),
          ),
        ],
      ),
    );
  }

  // ── Edit Annual Amount ────────────────────────────────────────────────────
  void _editAmount() {
    final ctrl = TextEditingController(text: '${_fee?['annualAmount'] ?? ''}');
    final noteCtrl = TextEditingController(text: _fee?['waiverNote'] ?? '');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit Annual Fee'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text(
              'Override this student\'s annual fee (e.g. for poor families).',
              style: TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 12),
          AppTextField(
              label: 'Annual Amount (Rs)',
              controller: ctrl,
              keyboardType: TextInputType.number),
          const SizedBox(height: 12),
          AppTextField(label: 'Reason / Note', controller: noteCtrl),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final amt = double.tryParse(ctrl.text);
              if (amt == null || amt < 0) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Enter a valid amount'),
                    backgroundColor: AppTheme.danger));
                return;
              }
              Navigator.pop(context);
              final res = await ApiService.updateStudentFeeAmount(
                  widget.studentId, amt,
                  note: noteCtrl.text);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(res['message'] ?? 'Updated'),
                  backgroundColor: AppTheme.success));
              _load();
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  // ── Waive Fee ─────────────────────────────────────────────────────────────
  void _waiveFee() {
    final noteCtrl = TextEditingController(text: 'Waived by principal');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Waive Fee'),
        content: AppTextField(label: 'Reason', controller: noteCtrl),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.grey),
            onPressed: () async {
              Navigator.pop(context);
              final res = await ApiService.waiveStudentFee(widget.studentId,
                  note: noteCtrl.text);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(res['message'] ?? 'Fee waived'),
                  backgroundColor: Colors.grey));
              _load();
            },
            child: const Text('Waive'),
          ),
        ],
      ),
    );
  }

  // ── Delete a payment entry (correction) ───────────────────────────────────
  void _deletePayment(String paymentId, double amount) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remove Payment Entry?'),
        content: Text(
            'Remove Rs. ${amount.toStringAsFixed(0)} payment entry?\nThe balance will be recalculated.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final res =
        await ApiService.deletePaymentEntry(widget.studentId, paymentId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(res['message'] ?? 'Removed'),
        backgroundColor: AppTheme.danger));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final fee = _fee;
    final payments = (fee?['payments'] as List?) ?? [];
    final annual = (fee?['annualAmount'] as num?)?.toDouble() ?? 0;
    final paid = (fee?['amountPaid'] as num?)?.toDouble() ?? 0;
    final balance = (fee?['balance'] as num?)?.toDouble() ?? 0;
    final status = fee?['status'] ?? 'unpaid';
    final waived = fee?['waived'] == true;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.studentName),
        actions: widget.readOnly
            ? []
            : [
                IconButton(
                    icon: const Icon(Icons.edit),
                    tooltip: 'Edit Annual Fee',
                    onPressed: fee == null ? null : _editAmount),
                IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    tooltip: 'Waive Fee',
                    onPressed: (fee == null || waived) ? null : _waiveFee),
              ],
      ),
      floatingActionButton:
          (!widget.readOnly && fee != null && !waived && balance > 0)
              ? FloatingActionButton.extended(
                  onPressed: _recordPayment,
                  icon: const Icon(Icons.add),
                  label: const Text('Record Payment'),
                  backgroundColor: AppTheme.primary,
                )
              : null,
      body: _loading
          ? const LoadingWidget()
          : fee == null
              ? const EmptyState(
                  message:
                      'No fee record found.\nAsk principal to assign fees.',
                  icon: Icons.payments_outlined)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Balance card ────────────────────────────────────
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: [
                                waived
                                    ? Colors.grey
                                    : status == 'paid'
                                        ? AppTheme.success
                                        : AppTheme.primary,
                                waived
                                    ? Colors.grey.shade400
                                    : status == 'paid'
                                        ? Colors.green.shade400
                                        : AppTheme.accent,
                              ]),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(children: [
                              Row(children: [
                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                      const Text('Annual Fee',
                                          style: TextStyle(
                                              color: Colors.white70,
                                              fontSize: 13)),
                                      Text('Rs. ${annual.toStringAsFixed(0)}',
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 22,
                                              fontWeight: FontWeight.bold)),
                                      if (waived &&
                                          (fee['waiverNote'] ?? '').isNotEmpty)
                                        Text(fee['waiverNote'],
                                            style: const TextStyle(
                                                color: Colors.white70,
                                                fontSize: 12)),
                                    ])),
                                Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      const Text('Balance Due',
                                          style: TextStyle(
                                              color: Colors.white70,
                                              fontSize: 13)),
                                      Text('Rs. ${balance.toStringAsFixed(0)}',
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 22,
                                              fontWeight: FontWeight.bold)),
                                    ]),
                              ]),
                              const SizedBox(height: 16),
                              // Progress bar
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: annual > 0
                                      ? (paid / annual).clamp(0, 1)
                                      : 0,
                                  backgroundColor: Colors.white30,
                                  valueColor: const AlwaysStoppedAnimation(
                                      Colors.white),
                                  minHeight: 8,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Paid: Rs. ${paid.toStringAsFixed(0)}',
                                        style: const TextStyle(
                                            color: Colors.white, fontSize: 12)),
                                    Text(
                                        waived
                                            ? 'WAIVED'
                                            : status.toUpperCase(),
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold)),
                                  ]),
                            ]),
                          ),
                          const SizedBox(height: 24),

                          // ── Payment Ledger ──────────────────────────────────
                          const Text('Payment History',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 15)),
                          const SizedBox(height: 4),
                          const Text(
                              'Tap and hold an entry to remove it (if entered by mistake)',
                              style:
                                  TextStyle(color: Colors.grey, fontSize: 12)),
                          const SizedBox(height: 10),

                          if (payments.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Center(
                                child: Text('No payments recorded yet.',
                                    style: TextStyle(color: Colors.grey)),
                              ),
                            )
                          else
                            // Running balance ledger
                            Builder(builder: (_) {
                              double running = 0;
                              final rows = <Widget>[];
                              for (int i = 0; i < payments.length; i++) {
                                final p = payments[i];
                                final amt =
                                    (p['amount'] as num?)?.toDouble() ?? 0.0;
                                running += amt;
                                final pid = p['_id']?.toString() ?? '';
                                final by = p['recordedBy']?['name'] ?? '';

                                rows.add(Card(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onLongPress:
                                        (widget.readOnly || pid.isEmpty)
                                            ? null
                                            : () => _deletePayment(pid, amt),
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Row(children: [
                                        // Entry number circle
                                        CircleAvatar(
                                          radius: 16,
                                          backgroundColor:
                                              AppTheme.success.withOpacity(0.1),
                                          child: Text('${i + 1}',
                                              style: const TextStyle(
                                                  color: AppTheme.success,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold)),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                            child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                              Text(
                                                p['note']
                                                            ?.toString()
                                                            .isNotEmpty ==
                                                        true
                                                    ? p['note']
                                                    : 'Payment',
                                                style: const TextStyle(
                                                    fontWeight:
                                                        FontWeight.w500),
                                              ),
                                              Text(
                                                '${_fmtDate(p['date'])}${by.isNotEmpty ? '  •  By: $by' : ''}',
                                                style: const TextStyle(
                                                    fontSize: 11,
                                                    color: Colors.grey),
                                              ),
                                            ])),
                                        Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                  '+ Rs. ${amt.toStringAsFixed(0)}',
                                                  style: const TextStyle(
                                                      color: AppTheme.success,
                                                      fontWeight:
                                                          FontWeight.bold)),
                                              Text(
                                                  'Balance: Rs. ${(annual - running).toStringAsFixed(0)}',
                                                  style: const TextStyle(
                                                      fontSize: 11,
                                                      color: Colors.grey)),
                                            ]),
                                      ]),
                                    ),
                                  ),
                                ));
                              }
                              return Column(children: rows);
                            }),

                          // ── View-only notice for teachers ───────────────────
                          if (widget.readOnly) ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.blue.shade200),
                              ),
                              child: const Row(children: [
                                Icon(Icons.info_outline,
                                    color: Colors.blue, size: 18),
                                SizedBox(width: 8),
                                Expanded(
                                    child: Text(
                                  'Fee payment is managed by the principal only.',
                                  style: TextStyle(
                                      fontSize: 12, color: Colors.blue),
                                )),
                              ]),
                            ),
                          ],
                        ]),
                  ),
                ),
    );
  }

  String _fmtDate(dynamic raw) {
    if (raw == null) return '';
    try {
      return _fmt.format(DateTime.parse(raw.toString()).toLocal());
    } catch (_) {
      return raw.toString();
    }
  }
}

// ═════════════════════════════════════════════════════════════════════════════
//  FEE STRUCTURE SCREEN  (Principal sets per-class annual amount)
// ═════════════════════════════════════════════════════════════════════════════

class FeeStructureScreen extends StatefulWidget {
  const FeeStructureScreen({super.key});
  @override
  State<FeeStructureScreen> createState() => _FeeStructureScreenState();
}

class _FeeStructureScreenState extends State<FeeStructureScreen> {
  List _structures = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.getFeeStructure();
    if (!mounted) return;
    setState(() {
      if (res['success'] == true) _structures = res['data'] ?? [];
      _loading = false;
    });
  }

  void _edit(int classNo, double current) {
    final ctrl = TextEditingController(
        text: current > 0 ? current.toStringAsFixed(0) : '');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Set Fee — Class $classNo'),
        content: AppTextField(
            label: 'Annual Amount (Rs)',
            controller: ctrl,
            keyboardType: TextInputType.number),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final amt = double.tryParse(ctrl.text);
              if (amt == null || amt <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Enter a valid amount'),
                    backgroundColor: AppTheme.danger));
                return;
              }
              Navigator.pop(context);
              final res = await ApiService.setFeeStructure(classNo, amt);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(res['message'] ?? 'Saved'),
                backgroundColor: AppTheme.success,
              ));
              _load();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Build a map from existing structures, fill missing classes as 0
    final Map<int, double> structMap = {};
    for (final s in _structures) {
      final cn = (s['classNo'] as num?)?.toInt();
      final amt = (s['annualAmount'] as num?)?.toDouble();
      if (cn != null && amt != null) structMap[cn] = amt;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Fee Structure (Annual)')),
      body: _loading
          ? const LoadingWidget()
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: 7,
              itemBuilder: (_, i) {
                final cn = i + 1;
                final amt = structMap[cn] ?? 0;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.primary.withOpacity(0.1),
                      child: Text('$cn',
                          style: const TextStyle(
                              color: AppTheme.primary,
                              fontWeight: FontWeight.bold)),
                    ),
                    title: Text('Class $cn'),
                    subtitle: amt > 0
                        ? Text('Rs. ${amt.toStringAsFixed(0)} / year',
                            style: const TextStyle(
                                color: AppTheme.success,
                                fontWeight: FontWeight.w500))
                        : const Text('Not set',
                            style: TextStyle(color: Colors.grey)),
                    trailing: TextButton.icon(
                      icon: Icon(amt > 0 ? Icons.edit : Icons.add, size: 16),
                      label: Text(amt > 0 ? 'Edit' : 'Set'),
                      onPressed: () => _edit(cn, amt),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

// ── Small helpers ─────────────────────────────────────────────────────────────
class _BigCard extends StatelessWidget {
  final String label;
  final dynamic amount;
  final Color color;
  final IconData icon;
  const _BigCard(
      {required this.label,
      required this.amount,
      required this.color,
      required this.icon});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
            backgroundColor: color.withOpacity(0.1),
            child: Icon(icon, color: color)),
        title: Text(label, style: TextStyle(color: Colors.grey[600])),
        trailing: Text('Rs. ${(amount as num?)?.toStringAsFixed(0) ?? '-'}',
            style: TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold, color: color)),
      ),
    );
  }
}
