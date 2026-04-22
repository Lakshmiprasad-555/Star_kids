import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';

/// This screen is only accessible by the teacher who has canMarkTeacherAttendance = true
class TeacherAttendanceMarkingScreen extends StatefulWidget {
  const TeacherAttendanceMarkingScreen({super.key});
  @override
  State<TeacherAttendanceMarkingScreen> createState() =>
      _TeacherAttendanceMarkingScreenState();
}

class _TeacherAttendanceMarkingScreenState
    extends State<TeacherAttendanceMarkingScreen> {
  List _teachers = [];
  Map<String, String> _status = {};
  bool _loading = false;
  bool _submitting = false;
  DateTime _date = DateTime.now();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _teachers = [];
      _status = {};
    });
    final res = await ApiService.getAllTeachersForAttendance();
    if (res['success'] == true) {
      final teachers = List.from(res['data'] ?? []);
      final attRes = await ApiService.getTeacherAttendanceByDate(
          date: DateFormat('yyyy-MM-dd').format(_date));
      final existing = <String, String>{};
      if (attRes['success'] == true) {
        for (final a in (attRes['data'] ?? [])) {
          final tid = a['teacherId']?['_id'] ?? a['teacherId'] ?? '';
          existing[tid] = a['status'] ?? 'present';
        }
      }
      setState(() {
        _teachers = teachers;
        for (final t in teachers) {
          _status[t['_id']] = existing[t['_id']] ?? 'present';
        }
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(res['message'] ?? 'Access denied'),
          backgroundColor: AppTheme.danger,
        ));
      }
    }
  }

  Future<void> _submit() async {
    if (_teachers.isEmpty) return;
    setState(() => _submitting = true);
    final records = _teachers
        .map((t) => {
              'teacherId': t['_id'],
              'status': _status[t['_id']] ?? 'present',
            })
        .toList();
    final res = await ApiService.markTeacherAttendance(
        DateFormat('yyyy-MM-dd').format(_date), records);
    setState(() => _submitting = false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(res['message'] ?? 'Done'),
      backgroundColor:
          res['success'] == true ? AppTheme.success : AppTheme.danger,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final present = _status.values.where((v) => v == 'present').length;
    final absent = _status.values.where((v) => v == 'absent').length;
    final half = _status.values.where((v) => v == 'halfday').length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mark Teacher Attendance'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _load,
            tooltip: 'Reload',
          ),
        ],
      ),
      body: Column(children: [
        // Date selector
        Container(
          color: Colors.white,
          padding: const EdgeInsets.all(12),
          child: GestureDetector(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2024),
                lastDate: DateTime.now(),
              );
              if (picked != null) {
                setState(() => _date = picked);
                _load();
              }
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(color: AppTheme.primary.withOpacity(0.3)),
                borderRadius: BorderRadius.circular(10),
                color: AppTheme.primary.withOpacity(0.04),
              ),
              child: Row(children: [
                const Icon(Icons.calendar_today,
                    color: AppTheme.primary, size: 18),
                const SizedBox(width: 10),
                Text(DateFormat('EEEE, dd MMM yyyy').format(_date),
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 15)),
                const Spacer(),
                const Text('Change',
                    style: TextStyle(color: AppTheme.primary, fontSize: 13)),
              ]),
            ),
          ),
        ),

        // Summary bar
        if (_teachers.isNotEmpty)
          Container(
            color: AppTheme.primary.withOpacity(0.05),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _Chip(
                      label: 'Present',
                      count: present,
                      color: AppTheme.success),
                  _Chip(label: 'Absent', count: absent, color: AppTheme.danger),
                  _Chip(
                      label: 'Half Day', count: half, color: AppTheme.warning),
                  _Chip(
                      label: 'Total',
                      count: _teachers.length,
                      color: AppTheme.primary),
                ]),
          ),

        Expanded(
          child: _loading
              ? const LoadingWidget()
              : _teachers.isEmpty
                  ? const EmptyState(
                      message: 'No teachers found', icon: Icons.school_outlined)
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _teachers.length,
                      itemBuilder: (_, i) {
                        final t = _teachers[i];
                        final u = t['userId'] ?? {};
                        final status = _status[t['_id']] ?? 'present';
                        final statusColor = status == 'present'
                            ? AppTheme.success
                            : status == 'absent'
                                ? AppTheme.danger
                                : AppTheme.warning;
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            child: Row(children: [
                              CircleAvatar(
                                backgroundColor: statusColor.withOpacity(0.12),
                                child: Text((u['name'] ?? 'T')[0].toUpperCase(),
                                    style: TextStyle(
                                        color: statusColor,
                                        fontWeight: FontWeight.bold)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    Text(u['name'] ?? '',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold)),
                                    Text(
                                        '${t['subject']} • Class ${t['assignedClass']}',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600])),
                                  ])),
                              Row(children: [
                                _Btn(
                                    label: 'P',
                                    color: AppTheme.success,
                                    selected: status == 'present',
                                    onTap: () => setState(
                                        () => _status[t['_id']] = 'present')),
                                const SizedBox(width: 6),
                                _Btn(
                                    label: 'A',
                                    color: AppTheme.danger,
                                    selected: status == 'absent',
                                    onTap: () => setState(
                                        () => _status[t['_id']] = 'absent')),
                                const SizedBox(width: 6),
                                _Btn(
                                    label: 'H',
                                    color: AppTheme.warning,
                                    selected: status == 'halfday',
                                    onTap: () => setState(
                                        () => _status[t['_id']] = 'halfday')),
                              ]),
                            ]),
                          ),
                        );
                      },
                    ),
        ),

        if (_teachers.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _submitting ? null : _submit,
                  icon: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.save),
                  label: Text(_submitting
                      ? 'Saving…'
                      : 'Save Attendance (${_teachers.length} Teachers)'),
                )),
          ),
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  const _Chip({required this.label, required this.count, required this.color});
  @override
  Widget build(BuildContext context) => Column(children: [
        Text('$count',
            style: TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
      ]);
}

class _Btn extends StatelessWidget {
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _Btn(
      {required this.label,
      required this.color,
      required this.selected,
      required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: selected ? color : Colors.transparent,
            border: Border.all(color: color, width: 1.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
              child: Text(label,
                  style: TextStyle(
                      color: selected ? Colors.white : color,
                      fontWeight: FontWeight.bold,
                      fontSize: 13))),
        ),
      );
}
