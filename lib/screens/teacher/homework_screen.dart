import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';

class HomeworkScreen extends StatefulWidget {
  const HomeworkScreen({super.key});
  @override
  State<HomeworkScreen> createState() => _HomeworkScreenState();
}

class _HomeworkScreenState extends State<HomeworkScreen> {
  List _homework = [];
  bool _loading = true;
  int? _classNo;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final classRes = await ApiService.getMyClass();
    if (classRes['success'] == true) _classNo = classRes['assignedClass'];
    final res = await ApiService.getHomework(classNo: _classNo);
    if (res['success'] == true) setState(() { _homework = res['data'] ?? []; _loading = false; });
    else setState(() => _loading = false);
  }

  void _showAddDialog() {
    final title = TextEditingController();
    final subject = TextEditingController();
    final desc = TextEditingController();
    DateTime? dueDate;

    showDialog(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        title: const Text('Add Homework'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          AppTextField(label: 'Subject', controller: subject, prefixIcon: Icons.book),
          AppTextField(label: 'Title', controller: title, prefixIcon: Icons.title),
          AppTextField(label: 'Description', controller: desc, maxLines: 3, prefixIcon: Icons.notes),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.calendar_today),
            label: Text(dueDate != null
                ? 'Due: ${DateFormat('dd MMM yyyy').format(dueDate!)}'
                : 'Select Due Date'),
            onPressed: () async {
              final d = await showDatePicker(
                context: context, initialDate: DateTime.now().add(const Duration(days: 1)),
                firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 90)),
              );
              if (d != null) setS(() => dueDate = d);
            },
          ),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: () async {
            if (title.text.isEmpty || subject.text.isEmpty) return;
            Navigator.pop(context);
            final res = await ApiService.addHomework({
              'classNo': _classNo, 'subject': subject.text, 'title': title.text,
              'description': desc.text, 'dueDate': dueDate?.toIso8601String(),
            });
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(res['message'] ?? 'Added'),
              backgroundColor: AppTheme.success,
            ));
            if (res['success'] == true) _load();
          }, child: const Text('Add')),
        ],
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Homework — Class ${_classNo ?? ''}'),
        actions: [IconButton(icon: const Icon(Icons.add), onPressed: _showAddDialog)],
      ),
      body: _loading
          ? const LoadingWidget()
          : _homework.isEmpty
              ? const EmptyState(message: 'No homework assigned yet', icon: Icons.assignment_outlined)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _homework.length,
                    itemBuilder: (_, i) {
                      final h = _homework[i];
                      final due = h['dueDate'] != null
                          ? DateFormat('dd MMM yyyy').format(DateTime.parse(h['dueDate']))
                          : 'No due date';
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppTheme.primary.withOpacity(0.1),
                            child: const Icon(Icons.assignment, color: AppTheme.primary),
                          ),
                          title: Text(h['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${h['subject']} • Due: $due'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            onPressed: () async {
                              await ApiService.deleteHomework(h['_id']);
                              _load();
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
