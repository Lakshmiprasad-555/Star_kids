import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';

class AttendanceReportScreen extends StatefulWidget {
  const AttendanceReportScreen({super.key});
  @override
  State<AttendanceReportScreen> createState() => _AttendanceReportScreenState();
}

class _AttendanceReportScreenState extends State<AttendanceReportScreen> {
  List _report = [];
  bool _loading = true;
  DateTime _date = DateTime.now();

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.getSchoolAttendanceReport(
        date: DateFormat('yyyy-MM-dd').format(_date));
    if (res['success'] == true) setState(() { _report = res['data'] ?? []; _loading = false; });
    else setState(() => _loading = false);
  }

  int get _totalPresent => _report.fold(0, (s, r) => s + ((r['present'] ?? 0) as int));
  int get _totalAbsent => _report.fold(0, (s, r) => s + ((r['absent'] ?? 0) as int));
  int get _totalStudents => _report.fold(0, (s, r) => s + ((r['total'] ?? 0) as int));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance Report'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              final d = await showDatePicker(
                context: context, initialDate: _date,
                firstDate: DateTime(2024), lastDate: DateTime.now(),
              );
              if (d != null) { setState(() => _date = d); _load(); }
            },
            icon: const Icon(Icons.calendar_today, color: Colors.white),
            label: Text(DateFormat('dd MMM yyyy').format(_date),
                style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: _loading
          ? const LoadingWidget()
          : Column(children: [
              // School-wide summary
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(16),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                  _StatBox('Total', '$_totalStudents', AppTheme.primary),
                  _StatBox('Present', '$_totalPresent', AppTheme.success),
                  _StatBox('Absent', '$_totalAbsent', AppTheme.danger),
                  _StatBox('%', _totalStudents > 0
                      ? '${((_totalPresent / _totalStudents) * 100).round()}%'
                      : '0%', AppTheme.primary),
                ]),
              ),
              const Divider(height: 1),
              Expanded(
                child: _report.isEmpty
                    ? const EmptyState(message: 'No attendance data for this date')
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _report.length,
                        itemBuilder: (_, i) {
                          final r = _report[i];
                          final total = (r['total'] ?? 0) as int;
                          final present = (r['present'] ?? 0) as int;
                          final pct = total > 0 ? (present / total * 100).round() : 0;
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppTheme.primary.withOpacity(0.1),
                                child: Text('${r['class']}',
                                    style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold)),
                              ),
                              title: Text('Class ${r['class']}',
                                  style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('Present: $present / $total students'),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: pct >= 75 ? AppTheme.success.withOpacity(0.1) : AppTheme.danger.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text('$pct%',
                                    style: TextStyle(
                                      color: pct >= 75 ? AppTheme.success : AppTheme.danger,
                                      fontWeight: FontWeight.bold,
                                    )),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ]),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatBox(this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) => Column(children: [
    Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
    Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
  ]);
}
