import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';

class ChildHomeworkScreen extends StatefulWidget {
  const ChildHomeworkScreen({super.key});
  @override
  State<ChildHomeworkScreen> createState() => _ChildHomeworkScreenState();
}

class _ChildHomeworkScreenState extends State<ChildHomeworkScreen> {
  List _homework = [];
  bool _loading = true;
  int? _classNo;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final childRes = await ApiService.getMyChild();
    if (childRes['success'] == true && (childRes['data'] as List).isNotEmpty) {
      _classNo = childRes['data'][0]['class'];
    }
    final res = await ApiService.getHomework(classNo: _classNo);
    if (res['success'] == true) {
      setState(() { _homework = res['data'] ?? []; _loading = false; });
    } else {
      setState(() => _loading = false);
    }
  }

  bool _isOverdue(dynamic dueDateStr) {
    if (dueDateStr == null) return false;
    final d = DateTime.tryParse(dueDateStr);
    if (d == null) return false;
    return d.isBefore(DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Homework')),
      body: _loading
          ? const LoadingWidget()
          : _homework.isEmpty
              ? const EmptyState(message: 'No homework assigned', icon: Icons.assignment_outlined)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _homework.length,
                    itemBuilder: (_, i) {
                      final h = _homework[i];
                      final overdue = _isOverdue(h['dueDate']);
                      final due = h['dueDate'] != null
                          ? DateFormat('dd MMM yyyy').format(DateTime.parse(h['dueDate']))
                          : 'No due date';
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: overdue
                                ? AppTheme.danger.withOpacity(0.1)
                                : AppTheme.primary.withOpacity(0.1),
                            child: Icon(
                              Icons.assignment,
                              color: overdue ? AppTheme.danger : AppTheme.primary,
                            ),
                          ),
                          title: Text(h['title'] ?? '',
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(h['subject'] ?? ''),
                            Row(children: [
                              Icon(Icons.calendar_today,
                                  size: 12,
                                  color: overdue ? AppTheme.danger : Colors.grey),
                              const SizedBox(width: 4),
                              Text('Due: $due',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: overdue ? AppTheme.danger : Colors.grey,
                                    fontWeight: overdue ? FontWeight.bold : FontWeight.normal,
                                  )),
                              if (overdue) ...[
                                const SizedBox(width: 6),
                                const StatusChip(status: 'overdue'),
                              ],
                            ]),
                            if ((h['description'] ?? '').toString().isNotEmpty)
                              Text(h['description'], style: const TextStyle(fontSize: 12),
                                  maxLines: 2, overflow: TextOverflow.ellipsis),
                          ]),
                          isThreeLine: true,
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
