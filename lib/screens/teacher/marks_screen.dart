import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';

class MarksScreen extends StatefulWidget {
  const MarksScreen({super.key});
  @override
  State<MarksScreen> createState() => _MarksScreenState();
}

class _MarksScreenState extends State<MarksScreen> {
  List _students = [];
  List _results = [];
  bool _loading = true;
  int? _classNo;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final classRes = await ApiService.getMyClass();
    if (classRes['success'] == true) {
      _classNo = classRes['assignedClass'];
      _students = classRes['data'] ?? [];
    }
    if (_classNo != null) {
      final res = await ApiService.getMarksByClass(_classNo!);
      if (res['success'] == true) _results = res['data'] ?? [];
    }
    setState(() => _loading = false);
  }

  void _showEnterMarksDialog() {
    final subject = TextEditingController();
    final maxMarks = TextEditingController(text: '100');
    String examType = 'unit_test';
    final Map<String, TextEditingController> scored = {
      for (final s in _students) s['_id']: TextEditingController()
    };

    showDialog(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        title: const Text('Enter Marks'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              value: examType,
              decoration: const InputDecoration(labelText: 'Exam Type'),
              items: const [
                DropdownMenuItem(value: 'unit_test', child: Text('Unit Test')),
                DropdownMenuItem(value: 'midterm', child: Text('Midterm')),
                DropdownMenuItem(value: 'final', child: Text('Final Exam')),
              ],
              onChanged: (v) => setS(() => examType = v!),
            ),
            const SizedBox(height: 10),
            AppTextField(label: 'Subject', controller: subject, prefixIcon: Icons.book),
            AppTextField(label: 'Max Marks', controller: maxMarks, keyboardType: TextInputType.number),
            const Divider(),
            const Text('Enter scored marks:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ..._students.map((s) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                Expanded(child: Text(s['name'] ?? '')),
                SizedBox(width: 80, child: TextFormField(
                  controller: scored[s['_id']],
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(hintText: '0', contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                )),
              ]),
            )),
          ])),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: () async {
            if (subject.text.isEmpty) return;
            Navigator.pop(context);
            final records = _students.map((s) => {
              'studentId': s['_id'],
              'scored': double.tryParse(scored[s['_id']]?.text ?? '0') ?? 0,
            }).toList();
            final res = await ApiService.enterMarksBulk({
              'examType': examType,
              'subject': subject.text,
              'maxMarks': double.tryParse(maxMarks.text) ?? 100,
              'records': records,
            });
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(res['message'] ?? 'Marks saved'),
              backgroundColor: AppTheme.success,
            ));
            _load();
          }, child: const Text('Save Marks')),
        ],
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Marks — Class ${_classNo ?? ''}'),
        actions: [IconButton(icon: const Icon(Icons.add), onPressed: _showEnterMarksDialog)],
      ),
      body: _loading
          ? const LoadingWidget()
          : _results.isEmpty
              ? const EmptyState(message: 'No marks entered yet', icon: Icons.grade_outlined)
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _results.length,
                  itemBuilder: (_, i) {
                    final r = _results[i];
                    final pct = double.tryParse(r['percentage']?.toString() ?? '0') ?? 0;
                    Color c = pct >= 70 ? AppTheme.success : pct >= 50 ? AppTheme.warning : AppTheme.danger;
                    return Card(
                      child: ListTile(
                        title: Text(r['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('Roll: ${r['rollNo'] ?? '-'}'),
                        trailing: Text('${r['percentage']}',
                            style: TextStyle(color: c, fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
                    );
                  },
                ),
    );
  }
}
