import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';
import 'fees_screen.dart' show StudentFeeDetailScreen;

// ═════════════════════════════════════════════════════════════════════════════
//  TEACHER — FEES SCREEN  (view only)
//  Class picker → student list → tap to view full ledger
// ═════════════════════════════════════════════════════════════════════════════

class TeacherFeesScreen extends StatefulWidget {
  const TeacherFeesScreen({super.key});
  @override
  State<TeacherFeesScreen> createState() => _TeacherFeesScreenState();
}

class _TeacherFeesScreenState extends State<TeacherFeesScreen> {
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
    return Scaffold(
      appBar: AppBar(title: const Text('Student Fees')),
      body: Column(children: [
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
                      message: 'No fee records for this class',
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
                              subtitle:
                                  Text('Adm: ${student['admissionNo'] ?? '-'}'),
                              trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    if (paid > 0)
                                      Text('✓ Rs. ${paid.toStringAsFixed(0)}',
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.success,
                                              fontWeight: FontWeight.w500)),
                                    if (balance > 0)
                                      Text(
                                          '⚠ Rs. ${balance.toStringAsFixed(0)}',
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.danger,
                                              fontWeight: FontWeight.w500)),
                                    if (status == 'waived')
                                      const Text('Waived',
                                          style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey)),
                                  ]),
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
                                        readOnly: true,
                                      ),
                                    ));
                              },
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ]),
    );
  }
}
