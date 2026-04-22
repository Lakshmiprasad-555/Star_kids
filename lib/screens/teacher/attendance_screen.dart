import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});
  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  List _students = [];
  Map<String, String> _status = {};
  bool _loading = true;
  bool _submitting = false;
  int? _classNo;
  DateTime _date = DateTime.now();

  @override
  void initState() { super.initState(); _loadClass(); }

  Future<void> _loadClass() async {
    setState(() => _loading = true);
    final res = await ApiService.getMyClass();
    if (res['success'] == true) {
      _classNo = res['assignedClass'];
      _students = res['data'] ?? [];
      for (final s in _students) _status[s['_id']] = 'present';
    }
    setState(() => _loading = false);
  }

  Future<void> _submit() async {
    if (_students.isEmpty) return;
    setState(() => _submitting = true);
    final records = _students.map((s) => {
      'studentId': s['_id'],
      'status': _status[s['_id']] ?? 'present',
    }).toList();

    final res = await ApiService.markAttendance(
      _classNo!, DateFormat('yyyy-MM-dd').format(_date), records);
    setState(() => _submitting = false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(res['message'] ?? 'Attendance saved'),
      backgroundColor: res['success'] == true ? AppTheme.success : AppTheme.danger,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final present = _status.values.where((v) => v == 'present').length;
    final absent  = _status.values.where((v) => v == 'absent').length;
    final late    = _status.values.where((v) => v == 'late').length;

    return Scaffold(
      appBar: AppBar(
        title: Text('Attendance — Class ${_classNo ?? ''}'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              final picked = await showDatePicker(
                context: context, initialDate: _date,
                firstDate: DateTime(2024), lastDate: DateTime.now(),
              );
              if (picked != null) setState(() => _date = picked);
            },
            icon: const Icon(Icons.calendar_today, color: Colors.white),
            label: Text(DateFormat('dd MMM').format(_date), style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: _loading
          ? const LoadingWidget()
          : Column(children: [
              // Summary bar
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                  _Counter(label: 'Present', count: present, color: AppTheme.success),
                  _Counter(label: 'Absent', count: absent, color: AppTheme.danger),
                  _Counter(label: 'Late', count: late, color: AppTheme.warning),
                  _Counter(label: 'Total', count: _students.length, color: AppTheme.primary),
                ]),
              ),
              const Divider(height: 1),

              // Mark all buttons
              Padding(
                padding: const EdgeInsets.all(8),
                child: Row(children: [
                  Expanded(child: OutlinedButton(
                    onPressed: () => setState(() { for (final s in _students) _status[s['_id']] = 'present'; }),
                    child: const Text('All Present'),
                  )),
                  const SizedBox(width: 8),
                  Expanded(child: OutlinedButton(
                    style: OutlinedButton.styleFrom(foregroundColor: AppTheme.danger),
                    onPressed: () => setState(() { for (final s in _students) _status[s['_id']] = 'absent'; }),
                    child: const Text('All Absent'),
                  )),
                ]),
              ),

              Expanded(
                child: _students.isEmpty
                    ? const EmptyState(message: 'No students in your class')
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: _students.length,
                        itemBuilder: (_, i) {
                          final s = _students[i];
                          final st = _status[s['_id']] ?? 'present';
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: st == 'present'
                                    ? AppTheme.success.withOpacity(0.1)
                                    : st == 'absent'
                                        ? AppTheme.danger.withOpacity(0.1)
                                        : AppTheme.warning.withOpacity(0.1),
                                child: Text('${i + 1}', style: TextStyle(
                                  color: st == 'present' ? AppTheme.success
                                      : st == 'absent' ? AppTheme.danger : AppTheme.warning,
                                  fontWeight: FontWeight.bold,
                                )),
                              ),
                              title: Text(s['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('Roll: ${s['rollNo'] ?? '-'}'),
                              trailing: SegmentedButton<String>(
                                selected: {st},
                                onSelectionChanged: (v) => setState(() => _status[s['_id']] = v.first),
                                style: const ButtonStyle(
                                  visualDensity: VisualDensity(horizontal: -3, vertical: -3),
                                ),
                                segments: const [
                                  ButtonSegment(value: 'present', label: Text('P', style: TextStyle(fontSize: 11))),
                                  ButtonSegment(value: 'absent', label: Text('A', style: TextStyle(fontSize: 11))),
                                  ButtonSegment(value: 'late', label: Text('L', style: TextStyle(fontSize: 11))),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),

              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _submitting ? null : _submit,
                    icon: _submitting
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.save),
                    label: Text(_submitting ? 'Saving...' : 'Save Attendance'),
                  ),
                ),
              ),
            ]),
    );
  }
}

class _Counter extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  const _Counter({required this.label, required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Text('$count', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
      Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
    ]);
  }
}
