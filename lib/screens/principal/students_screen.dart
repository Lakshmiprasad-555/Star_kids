import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/api_service.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});
  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  List _students = [];
  bool _loading = true;
  int? _filterClass;
  final _search = TextEditingController();

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.getStudents(classNo: _filterClass);
    if (res['success'] == true) setState(() { _students = res['data'] ?? []; _loading = false; });
    else setState(() => _loading = false);
  }

  List get _filtered {
    final q = _search.text.toLowerCase();
    if (q.isEmpty) return _students;
    return _students.where((s) =>
      (s['name'] ?? '').toLowerCase().contains(q) ||
      (s['admissionNo'] ?? '').toLowerCase().contains(q) ||
      ((s['parentId']?['name'] ?? '')).toLowerCase().contains(q) ||
      ((s['parentId']?['phone'] ?? '')).toLowerCase().contains(q)).toList();
  }

  void _showAddDialog() {
    final name = TextEditingController();
    final classNo = TextEditingController();
    final section = TextEditingController(text: 'A');
    final rollNo = TextEditingController();
    final parentName = TextEditingController();
    final parentEmail = TextEditingController();
    final parentPhone = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add Student'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          AppTextField(label: 'Student Name', controller: name, prefixIcon: Icons.person),
          AppTextField(label: 'Class (1-7)', controller: classNo, keyboardType: TextInputType.number, prefixIcon: Icons.class_),
          AppTextField(label: 'Section', controller: section, prefixIcon: Icons.abc),
          AppTextField(label: 'Roll No', controller: rollNo, prefixIcon: Icons.numbers),
          const Divider(),
          AppTextField(label: 'Parent Name', controller: parentName, prefixIcon: Icons.family_restroom),
          AppTextField(label: 'Parent Phone *', controller: parentPhone, keyboardType: TextInputType.phone, prefixIcon: Icons.phone),
          AppTextField(label: 'Parent Email (optional)', controller: parentEmail, keyboardType: TextInputType.emailAddress, prefixIcon: Icons.email),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(children: [
              Icon(Icons.info_outline, size: 16, color: Colors.blue),
              SizedBox(width: 8),
              Expanded(child: Text(
                'If no email, credentials will be shown on screen for manual sharing.',
                style: TextStyle(fontSize: 12, color: Colors.blue),
              )),
            ]),
          ),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: () async {
            if (parentPhone.text.trim().isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Parent phone is required'),
                backgroundColor: AppTheme.danger,
              ));
              return;
            }
            Navigator.pop(context);
            final res = await ApiService.addStudent({
              'name': name.text, 'classNo': int.tryParse(classNo.text) ?? 1,
              'section': section.text, 'rollNo': rollNo.text,
              'parentName': parentName.text,
              'parentEmail': parentEmail.text.trim(),
              'parentPhone': parentPhone.text.trim(),
            });
            if (!mounted) return;
            if (res['success'] == true) {
              final creds = res['credentials'];
              final hasEmail = creds?['hasEmail'] == true;
              // Show credentials dialog
              _showCredentialDialog(
                loginId: creds?['loginId'] ?? '',
                password: creds?['password'] ?? '',
                hasEmail: hasEmail,
                isNew: true,
              );
              _load();
            } else {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(res['message'] ?? 'Failed'),
                backgroundColor: AppTheme.danger,
              ));
            }
          }, child: const Text('Add')),
        ],
      ),
    );
  }

  void _showCredentialDialog({
    required String loginId,
    required String password,
    required bool hasEmail,
    bool isNew = false,
  }) {
    showDialog(context: context, builder: (_) => AlertDialog(
      title: Row(children: [
        Icon(hasEmail ? Icons.email : Icons.key, color: AppTheme.primary),
        const SizedBox(width: 8),
        Text(isNew ? 'Student Added!' : 'Login Credentials'),
      ]),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        if (hasEmail)
          const Text('Credentials have been sent to the parent\'s email.',
              style: TextStyle(color: Colors.grey))
        else
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.warning.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(children: [
              Icon(Icons.warning_amber, color: AppTheme.warning, size: 18),
              SizedBox(width: 8),
              Expanded(child: Text('No email — share credentials manually with parent.',
                  style: TextStyle(fontSize: 12, color: AppTheme.warning))),
            ]),
          ),
        const SizedBox(height: 16),
        _CredentialRow(label: hasEmail ? 'Login Email' : 'Login Phone', value: loginId),
        const SizedBox(height: 8),
        _CredentialRow(label: 'Password', value: password),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: 'Login: $loginId\nPassword: $password'));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Copied to clipboard!')),
            );
          },
          icon: const Icon(Icons.copy, size: 16),
          label: const Text('Copy Credentials'),
        ),
      ]),
      actions: [
        ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
      ],
    ));
  }

  void _showStudentOptions(dynamic student) {
    showModalBottomSheet(context: context, builder: (_) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: const Icon(Icons.key, color: AppTheme.primary),
          title: const Text('View Credentials'),
          subtitle: const Text('See login ID and password'),
          onTap: () async {
            Navigator.pop(context);
            final res = await ApiService.getStudentCredentials(student['_id']);
            if (!mounted) return;
            if (res['success'] == true) {
              final d = res['data'];
              _showCredentialDialog(
                loginId: d['loginId'] ?? '',
                password: '(hidden — reset to get new one)',
                hasEmail: d['hasEmail'] == true,
              );
            }
          },
        ),
        ListTile(
          leading: const Icon(Icons.lock_reset, color: AppTheme.warning),
          title: const Text('Reset Password'),
          subtitle: const Text('Generate a new password for parent'),
          onTap: () async {
            Navigator.pop(context);
            final confirm = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
              title: const Text('Reset Password?'),
              content: Text('Generate a new password for ${student['name']}\'s parent?'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Reset')),
              ],
            ));
            if (confirm != true || !mounted) return;
            final res = await ApiService.resetStudentParentPassword(student['_id']);
            if (!mounted) return;
            if (res['success'] == true) {
              _showCredentialDialog(
                loginId: res['loginId'] ?? '',
                password: res['newPassword'] ?? '',
                hasEmail: !(res['loginId'] ?? '').contains('@starkids.local'),
              );
            }
          },
        ),
        ListTile(
          leading: const Icon(Icons.delete, color: AppTheme.danger),
          title: const Text('Remove Student'),
          onTap: () { Navigator.pop(context); _confirmDelete(student); },
        ),
        ListTile(
          leading: const Icon(Icons.close),
          title: const Text('Cancel'),
          onTap: () => Navigator.pop(context),
        ),
      ]),
    ));
  }

  void _confirmDelete(dynamic student) {
    showDialog(context: context, builder: (_) => AlertDialog(
      title: const Text('Remove Student'),
      content: Text('Remove ${student['name']}? Their account will be deactivated.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
          onPressed: () async {
            Navigator.pop(context);
            await ApiService.removeStudent(student['_id']);
            _load();
          },
          child: const Text('Remove'),
        ),
      ],
    ));
  }

  void _showPromoteDialog() {
    showDialog(context: context, builder: (_) => AlertDialog(
      title: const Text('Promote All Students'),
      content: const Text('This will promote ALL students from Class 1-6 to the next class. Cannot be undone!'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.warning),
          onPressed: () async {
            Navigator.pop(context);
            final res = await ApiService.promoteAll();
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(res['message'] ?? 'Done'),
              backgroundColor: AppTheme.success,
            ));
            _load();
          },
          child: const Text('Promote All'),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Students'),
        actions: [
          IconButton(icon: const Icon(Icons.upgrade), onPressed: _showPromoteDialog, tooltip: 'Promote All'),
          IconButton(icon: const Icon(Icons.person_add), onPressed: _showAddDialog),
        ],
      ),
      body: Column(children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Search name, admission no, parent…',
                prefixIcon: Icon(Icons.search), contentPadding: EdgeInsets.zero,
              ),
            )),
            const SizedBox(width: 10),
            DropdownButton<int?>(
              value: _filterClass,
              hint: const Text('Class'),
              items: [
                const DropdownMenuItem(value: null, child: Text('All')),
                ...[1,2,3,4,5,6,7].map((c) => DropdownMenuItem(value: c, child: Text('Class $c'))),
              ],
              onChanged: (v) { setState(() => _filterClass = v); _load(); },
            ),
          ]),
        ),
        Expanded(
          child: _loading
              ? const LoadingWidget()
              : _filtered.isEmpty
                  ? const EmptyState(message: 'No students found', icon: Icons.people_outline)
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _filtered.length,
                      itemBuilder: (_, i) {
                        final s = _filtered[i];
                        final parent = s['parentId'] ?? {};
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppTheme.primary.withOpacity(0.1),
                              child: Text('${s['class']}', style: const TextStyle(
                                  color: AppTheme.primary, fontWeight: FontWeight.bold)),
                            ),
                            title: Text(s['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${s['admissionNo']} • Class ${s['class']}-${s['section']} • Roll: ${s['rollNo']}'),
                              if (parent['name'] != null)
                                Text('Parent: ${parent['name']} • ${parent['phone'] ?? ''}',
                                    style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                            ]),
                            isThreeLine: true,
                            trailing: IconButton(
                              icon: const Icon(Icons.more_vert),
                              onPressed: () => _showStudentOptions(s),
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

class _CredentialRow extends StatefulWidget {
  final String label;
  final String value;
  const _CredentialRow({required this.label, required this.value});
  @override
  State<_CredentialRow> createState() => _CredentialRowState();
}

class _CredentialRowState extends State<_CredentialRow> {
  bool _hidden = true;
  @override
  Widget build(BuildContext context) {
    final isPassword = widget.label.toLowerCase().contains('password');
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
          const SizedBox(height: 2),
          Text(
            isPassword && _hidden ? '••••••••' : widget.value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
        ])),
        if (isPassword)
          IconButton(
            icon: Icon(_hidden ? Icons.visibility : Icons.visibility_off, size: 18),
            onPressed: () => setState(() => _hidden = !_hidden),
          ),
      ]),
    );
  }
}
