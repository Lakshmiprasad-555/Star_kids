import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_provider.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';

// ─────────────────────────────────────────────────────────────────────────────
// TimetableScreen
// ─────────────────────────────────────────────────────────────────────────────
// Role behaviour:
//   principal → class filter dropdown + FAB (Add Period) + Copy Previous Month
//   teacher   → sees own assigned class only (read-only)
//   parent    → sees child's class only (read-only)
//
// Layout:
//   Month picker (horizontal chip row)  →  Table (days as columns Mon-Sat,
//   periods as rows). Each month shares the SAME weekly schedule (repeats
//   every week through the month).  The principal can Add / Edit / Delete
//   periods and can copy the previous month's schedule in one tap.
// ─────────────────────────────────────────────────────────────────────────────

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});
  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  // ── State ──────────────────────────────────────────────────────────────────
  //
  // _timetable shape (from API):
  // {
  //   "Monday":    [ { _id, subject, teacherId:{name}, startTime, endTime }, … ],
  //   "Tuesday":   [ … ],
  //   …
  //   "Saturday":  [ … ]
  // }
  //
  // All days share the SAME period-rows (i.e. period 1 is 09:00-09:45 across
  // every day).  The table renders days as columns and period-index as rows.

  Map<String, List<dynamic>> _timetable = {};
  bool _loading = true;
  int? _selectedClass; // null = all (principal only)
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  static const _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  // ── Form controllers (add / edit) ──────────────────────────────────────────
  final _subjectCtrl = TextEditingController();
  final _startTimeCtrl = TextEditingController();
  final _endTimeCtrl = TextEditingController();
  String _formDay = 'Monday';
  int _formClass = 1;
  String _formTeacherId = ''; // ObjectId string
  String? _editPeriodId; // null = add mode, non-null = edit mode

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _startTimeCtrl.dispose();
    _endTimeCtrl.dispose();
    super.dispose();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  String get _monthLabel => '${_months[_selectedMonth - 1]} $_selectedYear';

  /// Maximum period rows across all days (used to build the table body).
  int get _maxPeriods {
    int max = 0;
    for (final day in _days) {
      final periods = _timetable[day] ?? [];
      if (periods.length > max) max = periods.length;
    }
    return max;
  }

  // ── Data loading ───────────────────────────────────────────────────────────

  Future<void> _load() async {
    setState(() => _loading = true);
    final role = context.read<AuthProvider>().role;

    // Auto-resolve class for teacher / parent
    if (role == 'teacher' && _selectedClass == null) {
      final r = await ApiService.getMyClass();
      if (r['success'] == true) _selectedClass = r['assignedClass'];
    } else if (role == 'parent' && _selectedClass == null) {
      final r = await ApiService.getMyChild();
      if (r['success'] == true && (r['data'] as List).isNotEmpty) {
        _selectedClass = r['data'][0]['class'];
      }
    }

    final res = await ApiService.getTimetable(
      classNo: _selectedClass,
      month: _selectedMonth,
      year: _selectedYear,
    );

    if (res['success'] == true) {
      final raw = (res['data'] ?? {}) as Map<String, dynamic>;
      final parsed = <String, List<dynamic>>{};
      for (final day in _days) {
        parsed[day] = (raw[day] as List?) ?? [];
      }
      setState(() {
        _timetable = parsed;
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
    }
  }

  // ── Copy previous month ────────────────────────────────────────────────────

  Future<void> _copyPreviousMonth() async {
    final prevMonth = _selectedMonth == 1 ? 12 : _selectedMonth - 1;
    final prevYear = _selectedMonth == 1 ? _selectedYear - 1 : _selectedYear;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Copy Previous Month'),
        content: Text(
          'This will copy the timetable from '
          '${_months[prevMonth - 1]} $prevYear into $_monthLabel. '
          'Any existing periods in $_monthLabel will be replaced.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Copy', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final res = await ApiService.copyTimetable(
      classNo: _selectedClass,
      fromMonth: prevMonth,
      fromYear: prevYear,
      toMonth: _selectedMonth,
      toYear: _selectedYear,
    );

    if (res['success'] == true) {
      _showSnack('Timetable copied from ${_months[prevMonth - 1]} $prevYear');
      _load();
    } else {
      _showSnack(res['message'] ?? 'Copy failed', isError: true);
    }
  }

  // ── Delete period ──────────────────────────────────────────────────────────

  Future<void> _deletePeriod(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Period'),
        content: const Text('Remove this period from the timetable?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final res = await ApiService.deleteTimetablePeriod(id);
    if (res['success'] == true) {
      _showSnack('Period deleted');
      _load();
    } else {
      _showSnack('Failed to delete period', isError: true);
    }
  }

  // ── Add / Edit period dialog ───────────────────────────────────────────────

  void _openPeriodDialog({Map<String, dynamic>? existing}) {
    // Populate form for edit, or reset for add
    if (existing != null) {
      _editPeriodId = existing['_id'] ?? '';
      _subjectCtrl.text = existing['subject'] ?? '';
      _startTimeCtrl.text = existing['startTime'] ?? '';
      _endTimeCtrl.text = existing['endTime'] ?? '';
      _formDay = existing['day'] ?? 'Monday';
      _formClass = existing['classNo'] ?? _selectedClass ?? 1;
      _formTeacherId = (existing['teacherId'] is Map)
          ? (existing['teacherId']['_id'] ?? '')
          : (existing['teacherId'] ?? '');
    } else {
      _editPeriodId = null;
      _subjectCtrl.clear();
      _startTimeCtrl.clear();
      _endTimeCtrl.clear();
      _formDay = 'Monday';
      _formClass = _selectedClass ?? 1;
      _formTeacherId = '';
    }

    final isEdit = _editPeriodId != null;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            isEdit ? 'Edit Period' : 'Add Period',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Class selector
                DropdownButtonFormField<int>(
                  value: _formClass,
                  decoration: const InputDecoration(
                    labelText: 'Class',
                    border: OutlineInputBorder(),
                  ),
                  items: List.generate(
                    7,
                    (i) => DropdownMenuItem(
                      value: i + 1,
                      child: Text('Class ${i + 1}'),
                    ),
                  ),
                  onChanged: (v) => setDialogState(() => _formClass = v ?? 1),
                ),
                const SizedBox(height: 12),

                // Day selector
                DropdownButtonFormField<String>(
                  value: _formDay,
                  decoration: const InputDecoration(
                    labelText: 'Day',
                    border: OutlineInputBorder(),
                  ),
                  items: _days
                      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                      .toList(),
                  onChanged: (v) =>
                      setDialogState(() => _formDay = v ?? 'Monday'),
                ),
                const SizedBox(height: 12),

                // Subject
                TextField(
                  controller: _subjectCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Subject *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),

                // Teacher ID hint
                TextField(
                  onChanged: (v) => _formTeacherId = v.trim(),
                  controller: TextEditingController(text: _formTeacherId),
                  decoration: const InputDecoration(
                    labelText: 'Teacher ID (ObjectId) — optional',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),

                // Start time picker
                TextField(
                  controller: _startTimeCtrl,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Start Time *',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.access_time),
                  ),
                  onTap: () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.now(),
                    );
                    if (t != null) {
                      setDialogState(
                          () => _startTimeCtrl.text = t.format(context));
                    }
                  },
                ),
                const SizedBox(height: 12),

                // End time picker
                TextField(
                  controller: _endTimeCtrl,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'End Time *',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.access_time),
                  ),
                  onTap: () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.now(),
                    );
                    if (t != null) {
                      setDialogState(
                          () => _endTimeCtrl.text = t.format(context));
                    }
                  },
                ),

                // Note about recurring schedule
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.info_outline,
                          size: 16, color: AppTheme.primary),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'This schedule repeats every week (Mon–Sat) '
                          'for the selected month.',
                          style:
                              TextStyle(fontSize: 12, color: AppTheme.primary),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style:
                  ElevatedButton.styleFrom(backgroundColor: AppTheme.primary),
              onPressed: () async {
                if (_subjectCtrl.text.trim().isEmpty ||
                    _startTimeCtrl.text.trim().isEmpty ||
                    _endTimeCtrl.text.trim().isEmpty) {
                  _showSnack('Please fill all required fields', isError: true);
                  return;
                }
                Navigator.pop(ctx);

                final body = {
                  'classNo': _formClass,
                  'day': _formDay,
                  'subject': _subjectCtrl.text.trim(),
                  'teacherId': _formTeacherId.isEmpty ? null : _formTeacherId,
                  'startTime': _startTimeCtrl.text.trim(),
                  'endTime': _endTimeCtrl.text.trim(),
                  'month': _selectedMonth,
                  'year': _selectedYear,
                };

                Map<String, dynamic> res;
                if (isEdit) {
                  res = await ApiService.updateTimetablePeriod(
                      _editPeriodId!, body);
                } else {
                  res = await ApiService.addTimetablePeriod(body);
                }

                if (res['success'] == true) {
                  setState(() => _selectedClass = _formClass);
                  _showSnack(isEdit ? 'Period updated' : 'Period added');
                  _load();
                } else {
                  _showSnack(
                      res['message'] ??
                          (isEdit ? 'Update failed' : 'Add failed'),
                      isError: true);
                }
              },
              child: Text(
                isEdit ? 'Update' : 'Add',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.red : Colors.green,
    ));
  }

  // ── Month navigation ───────────────────────────────────────────────────────

  void _prevMonth() {
    setState(() {
      if (_selectedMonth == 1) {
        _selectedMonth = 12;
        _selectedYear--;
      } else {
        _selectedMonth--;
      }
    });
    _load();
  }

  void _nextMonth() {
    setState(() {
      if (_selectedMonth == 12) {
        _selectedMonth = 1;
        _selectedYear++;
      } else {
        _selectedMonth++;
      }
    });
    _load();
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AuthProvider>().role;
    final isPrincipal = role == 'principal';

    return Scaffold(
      // ── AppBar ───────────────────────────────────────────────────────────
      appBar: AppBar(
        title: Text(
          'Timetable'
          '${_selectedClass != null ? " — Class $_selectedClass" : ""}',
        ),
        actions: [
          // Class filter (principal only)
          if (isPrincipal)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: DropdownButton<int?>(
                value: _selectedClass,
                dropdownColor: AppTheme.primary,
                underline: const SizedBox(),
                hint: const Text('Class',
                    style: TextStyle(color: Colors.white, fontSize: 14)),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('All', style: TextStyle(color: Colors.white)),
                  ),
                  ...List.generate(
                    7,
                    (i) => DropdownMenuItem(
                      value: i + 1,
                      child: Text('Class ${i + 1}',
                          style: const TextStyle(color: Colors.white)),
                    ),
                  ),
                ],
                onChanged: (v) {
                  setState(() => _selectedClass = v);
                  _load();
                },
              ),
            ),

          // Copy previous month (principal only)
          if (isPrincipal)
            IconButton(
              icon: const Icon(Icons.copy_all_outlined),
              tooltip: 'Copy previous month',
              onPressed: _copyPreviousMonth,
            ),
        ],
      ),

      // ── FAB (principal only) ─────────────────────────────────────────────
      floatingActionButton: isPrincipal
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: const Text('Add Period'),
              backgroundColor: AppTheme.primary,
              onPressed: () => _openPeriodDialog(),
            )
          : null,

      // ── Body ─────────────────────────────────────────────────────────────
      body: Column(
        children: [
          _buildMonthBar(),
          Expanded(
            child: _loading
                ? const LoadingWidget()
                : _maxPeriods == 0
                    ? _buildEmpty(isPrincipal)
                    : _buildTable(isPrincipal),
          ),
        ],
      ),
    );
  }

  // ── Month navigation bar ─────────────────────────────────────────────────

  Widget _buildMonthBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: _prevMonth,
          ),
          Expanded(
            child: Center(
              child: Text(
                _monthLabel,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: _nextMonth,
          ),
        ],
      ),
    );
  }

  // ── Empty state ───────────────────────────────────────────────────────────

  Widget _buildEmpty(bool isPrincipal) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.calendar_today_outlined,
              size: 60, color: Colors.grey),
          const SizedBox(height: 12),
          Text(
            'No timetable for $_monthLabel',
            style: const TextStyle(color: Colors.grey, fontSize: 15),
          ),
          if (isPrincipal) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              icon: const Icon(Icons.copy_all_outlined),
              label: const Text('Copy from previous month'),
              onPressed: _copyPreviousMonth,
            ),
          ],
        ],
      ),
    );
  }

  // ── Timetable table ───────────────────────────────────────────────────────

  Widget _buildTable(bool isPrincipal) {
    const headerH = 40.0;
    const rowH = 72.0;
    const timeColW = 72.0; // first column: period number + time
    const dayColW = 130.0; // each day column

    final totalW = timeColW + dayColW * _days.length;

    return Scrollbar(
      thumbVisibility: true,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: totalW,
          child: Column(
            children: [
              // ── Header row ─────────────────────────────────────────────
              _buildHeaderRow(headerH, timeColW, dayColW),
              // ── Period rows ─────────────────────────────────────────────
              Expanded(
                child: ListView.builder(
                  itemCount: _maxPeriods,
                  itemBuilder: (_, periodIndex) => _buildPeriodRow(
                      periodIndex, rowH, timeColW, dayColW, isPrincipal),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderRow(double height, double timeColW, double dayColW) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppTheme.primary,
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 2, offset: Offset(0, 1)),
        ],
      ),
      child: Row(
        children: [
          // "Period" label cell
          SizedBox(
            width: timeColW,
            child: const Center(
              child: Text(
                'Period',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          // Day header cells
          ..._days.map(
            (d) => SizedBox(
              width: dayColW,
              child: Center(
                child: Text(
                  d,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodRow(int periodIndex, double rowH, double timeColW,
      double dayColW, bool isPrincipal) {
    final isEven = periodIndex % 2 == 0;

    // Derive a representative start/end time from the first day that has
    // a period at this index.
    String startTime = '';
    String endTime = '';
    for (final day in _days) {
      final periods = _timetable[day] ?? [];
      if (periodIndex < periods.length) {
        startTime = periods[periodIndex]['startTime'] ?? '';
        endTime = periods[periodIndex]['endTime'] ?? '';
        break;
      }
    }

    return Container(
      height: rowH,
      decoration: BoxDecoration(
        color: isEven ? Colors.white : Colors.grey.shade50,
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: Row(
        children: [
          // ── Time cell ─────────────────────────────────────────────────
          SizedBox(
            width: timeColW,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${periodIndex + 1}',
                      style: const TextStyle(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                if (startTime.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(startTime,
                      style: const TextStyle(fontSize: 9, color: Colors.grey)),
                  Text(endTime,
                      style: const TextStyle(fontSize: 9, color: Colors.grey)),
                ],
              ],
            ),
          ),

          // ── Day cells ─────────────────────────────────────────────────
          ..._days.map((day) {
            final periods = _timetable[day] ?? [];
            if (periodIndex >= periods.length) {
              // Empty cell
              return SizedBox(
                width: dayColW,
                child: const Center(
                  child: Text('—',
                      style: TextStyle(color: Colors.grey, fontSize: 18)),
                ),
              );
            }
            final period = periods[periodIndex];
            final teacher =
                period['teacherId'] is Map ? period['teacherId'] : {};
            final teacherName = (teacher['name'] ?? '') as String;
            final periodId = period['_id'] ?? '';

            return SizedBox(
              width: dayColW,
              child: Container(
                margin: const EdgeInsets.all(4),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.primary.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      period['subject'] ?? '',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: AppTheme.primary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (teacherName.isNotEmpty)
                      Text(
                        teacherName,
                        style:
                            const TextStyle(fontSize: 10, color: Colors.grey),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    if (isPrincipal)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          // Edit
                          GestureDetector(
                            onTap: () => _openPeriodDialog(
                              existing: {
                                ...period,
                                'day': day,
                                'classNo': _selectedClass ?? 1,
                              },
                            ),
                            child: const Icon(Icons.edit_outlined,
                                size: 14, color: Colors.blueGrey),
                          ),
                          const SizedBox(width: 6),
                          // Delete
                          GestureDetector(
                            onTap: () => _deletePeriod(periodId),
                            child: const Icon(Icons.delete_outline,
                                size: 14, color: Colors.red),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
