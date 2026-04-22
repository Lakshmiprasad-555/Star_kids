import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';

class PrincipalAttendanceScreen extends StatefulWidget {
  const PrincipalAttendanceScreen({super.key});
  @override
  State<PrincipalAttendanceScreen> createState() =>
      _PrincipalAttendanceScreenState();
}

class _PrincipalAttendanceScreenState extends State<PrincipalAttendanceScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance'),
        bottom: TabBar(
          controller: _tab,
          indicatorColor: AppTheme.gold,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.people), text: 'Students'),
            Tab(icon: Icon(Icons.school), text: 'Teachers'),
          ],
        ),
      ),
      body: TabBarView(controller: _tab, children: const [
        _StudentAttendanceTab(),
        _TeacherAttendanceTab(),
      ]),
    );
  }
}

// ─── Student Attendance Tab ───────────────────────────────────
class _StudentAttendanceTab extends StatefulWidget {
  const _StudentAttendanceTab();
  @override
  State<_StudentAttendanceTab> createState() => _StudentAttendanceTabState();
}

class _StudentAttendanceTabState extends State<_StudentAttendanceTab> {
  List _students = [];
  Map<String, String> _status = {};
  bool _loading = false;
  bool _submitting = false;
  int _selectedClass = 1;
  DateTime _date = DateTime.now();

  Future<void> _loadStudents() async {
    setState(() {
      _loading = true;
      _students = [];
      _status = {};
    });
    final res = await ApiService.getStudents(classNo: _selectedClass);
    if (res['success'] == true) {
      final students = res['data'] ?? [];
      // Load existing attendance for this date
      final attRes = await ApiService.getAttendanceByClass(
          _selectedClass, DateFormat('yyyy-MM-dd').format(_date));
      final existing = <String, String>{};
      if (attRes['success'] == true) {
        for (final a in (attRes['data'] ?? [])) {
          existing[a['studentId']?['_id'] ?? a['studentId'] ?? ''] =
              a['status'] ?? 'present';
        }
      }
      setState(() {
        _students = students;
        for (final s in students) {
          _status[s['_id']] = existing[s['_id']] ?? 'present';
        }
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    if (_students.isEmpty) return;
    setState(() => _submitting = true);
    final records = _students
        .map((s) => {
              'studentId': s['_id'],
              'status': _status[s['_id']] ?? 'present',
            })
        .toList();
    final res = await ApiService.markAttendance(
        _selectedClass, DateFormat('yyyy-MM-dd').format(_date), records);
    setState(() => _submitting = false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(res['message'] ?? 'Attendance saved'),
      backgroundColor:
          res['success'] == true ? AppTheme.success : AppTheme.danger,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final present = _status.values.where((v) => v == 'present').length;
    final absent = _status.values.where((v) => v == 'absent').length;
    final late = _status.values.where((v) => v == 'late').length;

    return Column(children: [
      // Controls
      Container(
        color: Colors.white,
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          Row(children: [
            Expanded(
                child: DropdownButtonFormField<int>(
              value: _selectedClass,
              decoration: const InputDecoration(
                  labelText: 'Select Class',
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
              items: [1, 2, 3, 4, 5, 6, 7]
                  .map((c) =>
                      DropdownMenuItem(value: c, child: Text('Class $c')))
                  .toList(),
              onChanged: (v) {
                setState(() => _selectedClass = v!);
              },
            )),
            const SizedBox(width: 12),
            Expanded(
                child: GestureDetector(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2024),
                  lastDate: DateTime.now(),
                );
                if (picked != null) setState(() => _date = picked);
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(10),
                  color: Colors.white,
                ),
                child: Row(children: [
                  const Icon(Icons.calendar_today,
                      size: 16, color: AppTheme.primary),
                  const SizedBox(width: 8),
                  Text(DateFormat('dd MMM yyyy').format(_date),
                      style: const TextStyle(fontSize: 14)),
                ]),
              ),
            )),
          ]),
          const SizedBox(height: 10),
          SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _loadStudents,
                icon: const Icon(Icons.search),
                label: const Text('Load Students'),
              )),
        ]),
      ),

      // Summary bar
      if (_students.isNotEmpty)
        Container(
          color: AppTheme.primary.withOpacity(0.05),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child:
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            _SummaryChip(
                label: 'Present', count: present, color: AppTheme.success),
            _SummaryChip(
                label: 'Absent', count: absent, color: AppTheme.danger),
            _SummaryChip(label: 'Late', count: late, color: AppTheme.warning),
            _SummaryChip(
                label: 'Total',
                count: _students.length,
                color: AppTheme.primary),
          ]),
        ),

      Expanded(
        child: _loading
            ? const LoadingWidget()
            : _students.isEmpty
                ? const EmptyState(
                    message: 'Select a class and tap Load Students',
                    icon: Icons.people_outline)
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _students.length,
                    itemBuilder: (_, i) {
                      final s = _students[i];
                      final status = _status[s['_id']] ?? 'present';
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          child: Row(children: [
                            CircleAvatar(
                              backgroundColor:
                                  _statusColor(status).withOpacity(0.12),
                              radius: 20,
                              child: Text('${i + 1}',
                                  style: TextStyle(
                                      color: _statusColor(status),
                                      fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text(s['name'] ?? '',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                  Text(
                                      'Roll: ${s['rollNo']} • Adm: ${s['admissionNo']}',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[600])),
                                ])),
                            // Status buttons
                            Row(mainAxisSize: MainAxisSize.min, children: [
                              _AttendanceBtn(
                                  label: 'P',
                                  color: AppTheme.success,
                                  selected: status == 'present',
                                  onTap: () => setState(
                                      () => _status[s['_id']] = 'present')),
                              const SizedBox(width: 6),
                              _AttendanceBtn(
                                  label: 'A',
                                  color: AppTheme.danger,
                                  selected: status == 'absent',
                                  onTap: () => setState(
                                      () => _status[s['_id']] = 'absent')),
                              const SizedBox(width: 6),
                              _AttendanceBtn(
                                  label: 'L',
                                  color: AppTheme.warning,
                                  selected: status == 'late',
                                  onTap: () => setState(
                                      () => _status[s['_id']] = 'late')),
                            ]),
                          ]),
                        ),
                      );
                    },
                  ),
      ),

      if (_students.isNotEmpty)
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
                label: Text(_submitting ? 'Saving…' : 'Save Attendance'),
              )),
        ),
    ]);
  }

  Color _statusColor(String s) {
    if (s == 'present') return AppTheme.success;
    if (s == 'absent') return AppTheme.danger;
    return AppTheme.warning;
  }
}

// ─── Teacher Attendance Tab ───────────────────────────────────
class _TeacherAttendanceTab extends StatefulWidget {
  const _TeacherAttendanceTab();
  @override
  State<_TeacherAttendanceTab> createState() => _TeacherAttendanceTabState();
}

class _TeacherAttendanceTabState extends State<_TeacherAttendanceTab> {
  List _teachers = [];
  Map<String, String> _status = {};
  bool _loading = false;
  bool _submitting = false;
  DateTime _date = DateTime.now();

  Future<void> _loadTeachers() async {
    setState(() {
      _loading = true;
      _teachers = [];
      _status = {};
    });
    final res = await ApiService.getAllTeachersForAttendance();
    if (res['success'] == true) {
      final teachers = res['data'] ?? [];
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
      content: Text(res['message'] ?? 'Attendance saved'),
      backgroundColor:
          res['success'] == true ? AppTheme.success : AppTheme.danger,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final present = _status.values.where((v) => v == 'present').length;
    final absent = _status.values.where((v) => v == 'absent').length;

    return Column(children: [
      Container(
        color: Colors.white,
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          GestureDetector(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2024),
                lastDate: DateTime.now(),
              );
              if (picked != null) setState(() => _date = picked);
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(10),
                color: Colors.white,
              ),
              child: Row(children: [
                const Icon(Icons.calendar_today,
                    size: 16, color: AppTheme.primary),
                const SizedBox(width: 8),
                Text(DateFormat('dd MMM yyyy').format(_date),
                    style: const TextStyle(fontSize: 14)),
                const Spacer(),
                const Text('Tap to change',
                    style: TextStyle(fontSize: 12, color: Colors.grey)),
              ]),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _loadTeachers,
                icon: const Icon(Icons.school),
                label: const Text('Load Teachers'),
              )),
        ]),
      ),
      if (_teachers.isNotEmpty)
        Container(
          color: AppTheme.primary.withOpacity(0.05),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child:
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            _SummaryChip(
                label: 'Present', count: present, color: AppTheme.success),
            _SummaryChip(
                label: 'Absent', count: absent, color: AppTheme.danger),
            _SummaryChip(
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
                    message: 'Tap Load Teachers to begin',
                    icon: Icons.school_outlined)
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _teachers.length,
                    itemBuilder: (_, i) {
                      final t = _teachers[i];
                      final u = t['userId'] ?? {};
                      final status = _status[t['_id']] ?? 'present';
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          child: Row(children: [
                            CircleAvatar(
                              backgroundColor:
                                  _statusColor(status).withOpacity(0.12),
                              child: Text((u['name'] ?? 'T')[0].toUpperCase(),
                                  style: TextStyle(
                                      color: _statusColor(status),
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
                            Row(mainAxisSize: MainAxisSize.min, children: [
                              _AttendanceBtn(
                                  label: 'P',
                                  color: AppTheme.success,
                                  selected: status == 'present',
                                  onTap: () => setState(
                                      () => _status[t['_id']] = 'present')),
                              const SizedBox(width: 6),
                              _AttendanceBtn(
                                  label: 'A',
                                  color: AppTheme.danger,
                                  selected: status == 'absent',
                                  onTap: () => setState(
                                      () => _status[t['_id']] = 'absent')),
                              const SizedBox(width: 6),
                              _AttendanceBtn(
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
                label: Text(_submitting ? 'Saving…' : 'Save Attendance'),
              )),
        ),
    ]);
  }

  Color _statusColor(String s) {
    if (s == 'present') return AppTheme.success;
    if (s == 'absent') return AppTheme.danger;
    return AppTheme.warning;
  }
}

// ─── Shared Widgets ───────────────────────────────────────────
class _SummaryChip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  const _SummaryChip(
      {required this.label, required this.count, required this.color});
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Text('$count',
          style: TextStyle(
              fontSize: 20, fontWeight: FontWeight.bold, color: color)),
      Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
    ]);
  }
}

class _AttendanceBtn extends StatelessWidget {
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _AttendanceBtn(
      {required this.label,
      required this.color,
      required this.selected,
      required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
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
}
