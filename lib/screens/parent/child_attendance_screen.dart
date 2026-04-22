import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';

class ChildAttendanceScreen extends StatefulWidget {
  const ChildAttendanceScreen({super.key});
  @override
  State<ChildAttendanceScreen> createState() => _ChildAttendanceScreenState();
}

class _ChildAttendanceScreenState extends State<ChildAttendanceScreen> {
  List _attendance = [];
  Map<String, dynamic>? _summary;
  bool _loading = true;
  String? _studentId;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final childRes = await ApiService.getMyChild();
    if (childRes['success'] == true && (childRes['data'] as List).isNotEmpty) {
      _studentId = childRes['data'][0]['_id'];
    }
    if (_studentId != null) {
      final res = await ApiService.getAttendanceByStudent(_studentId!);
      if (res['success'] == true) {
        setState(() {
          _attendance = res['data'] ?? [];
          _summary = res['summary'];
          _loading = false;
        });
        return;
      }
    }
    setState(() => _loading = false);
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'present': return AppTheme.success;
      case 'absent': return AppTheme.danger;
      case 'late': return AppTheme.warning;
      default: return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance')),
      body: _loading
          ? const LoadingWidget()
          : Column(children: [
              // Summary
              if (_summary != null)
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(16),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                    _Stat('Total', '${_summary!['total']}', AppTheme.primary),
                    _Stat('Present', '${_summary!['present']}', AppTheme.success),
                    _Stat('Absent', '${_summary!['absent']}', AppTheme.danger),
                    _Stat('Late', '${_summary!['late']}', AppTheme.warning),
                    _Stat('%', _summary!['percentage'] ?? '0%', AppTheme.primary),
                  ]),
                ),
              const Divider(height: 1),
              Expanded(
                child: _attendance.isEmpty
                    ? const EmptyState(message: 'No attendance records yet', icon: Icons.how_to_reg)
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _attendance.length,
                        itemBuilder: (_, i) {
                          final a = _attendance[i];
                          final date = DateTime.tryParse(a['date'] ?? '');
                          final status = a['status'] ?? '';
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: _statusColor(status).withOpacity(0.1),
                                child: Icon(
                                  status == 'present' ? Icons.check : status == 'absent' ? Icons.close : Icons.watch_later,
                                  color: _statusColor(status),
                                ),
                              ),
                              title: Text(
                                date != null ? DateFormat('EEEE, dd MMMM yyyy').format(date) : a['date'] ?? '',
                                style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                              ),
                              trailing: StatusChip(status: status),
                            ),
                          );
                        },
                      ),
              ),
            ]),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _Stat(this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) => Column(children: [
    Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
    Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
  ]);
}
