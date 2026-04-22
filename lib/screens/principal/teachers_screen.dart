import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';

class TeachersScreen extends StatefulWidget {
  const TeachersScreen({super.key});
  @override
  State<TeachersScreen> createState() => _TeachersScreenState();
}

class _TeachersScreenState extends State<TeachersScreen> {
  List _teachers = [];
  bool _loading = true;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.getTeachers();
    if (res['success'] == true)
      setState(() {
        _teachers = res['data'] ?? [];
        _loading = false;
      });
    else
      setState(() => _loading = false);
  }

  List get _filtered {
    final q = _search.text.toLowerCase();
    if (q.isEmpty) return _teachers;
    return _teachers.where((t) {
      final u = t['userId'] ?? {};
      return (u['name'] ?? '').toLowerCase().contains(q) ||
          (u['email'] ?? '').toLowerCase().contains(q) ||
          (t['subject'] ?? '').toLowerCase().contains(q) ||
          (t['employeeId'] ?? '').toLowerCase().contains(q);
    }).toList();
  }

  void _showAddDialog() {
    final name = TextEditingController();
    final email = TextEditingController();
    final phone = TextEditingController();
    final subject = TextEditingController();
    final qual = TextEditingController();
    int selectedClass = 1;

    showDialog(
        context: context,
        builder: (ctx) => StatefulBuilder(
              builder: (ctx, setS) => AlertDialog(
                title: const Text('Add Teacher'),
                content: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                  AppTextField(
                      label: 'Full Name',
                      controller: name,
                      prefixIcon: Icons.person),
                  AppTextField(
                      label: 'Email',
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      prefixIcon: Icons.email),
                  AppTextField(
                      label: 'Phone',
                      controller: phone,
                      keyboardType: TextInputType.phone,
                      prefixIcon: Icons.phone),
                  AppTextField(
                      label: 'Subject',
                      controller: subject,
                      prefixIcon: Icons.book),
                  AppTextField(
                      label: 'Qualification',
                      controller: qual,
                      prefixIcon: Icons.school),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    value: selectedClass,
                    decoration:
                        const InputDecoration(labelText: 'Assigned Class'),
                    items: [1, 2, 3, 4, 5, 6, 7]
                        .map((c) =>
                            DropdownMenuItem(value: c, child: Text('Class $c')))
                        .toList(),
                    onChanged: (v) => setS(() => selectedClass = v!),
                  ),
                ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel')),
                  ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        final res = await ApiService.addTeacher({
                          'name': name.text,
                          'email': email.text,
                          'phone': phone.text,
                          'subject': subject.text,
                          'assignedClass': selectedClass,
                          'qualification': qual.text,
                        });
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(res['message'] ??
                              (res['success'] == true
                                  ? 'Teacher added!'
                                  : 'Failed')),
                          backgroundColor: res['success'] == true
                              ? AppTheme.success
                              : AppTheme.danger,
                        ));
                        if (res['success'] == true) _load();
                      },
                      child: const Text('Add')),
                ],
              ),
            ));
  }

  // ─── NEW: Edit Dialog ────────────────────────────────────────────────────────
  void _showEditDialog(dynamic teacher) {
    final u = teacher['userId'] ?? {};

    final name = TextEditingController(text: u['name'] ?? '');
    final phone = TextEditingController(text: u['phone'] ?? '');
    final subject = TextEditingController(text: teacher['subject'] ?? '');
    final qual = TextEditingController(text: teacher['qualification'] ?? '');
    int selectedClass = teacher['assignedClass'] ?? 1;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Row(children: [
            const Icon(Icons.edit, size: 20),
            const SizedBox(width: 8),
            const Text('Edit Teacher'),
          ]),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              // Email shown as read-only info
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(children: [
                  Icon(Icons.email, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      u['email'] ?? '',
                      style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[700],
                          fontStyle: FontStyle.italic),
                    ),
                  ),
                  Tooltip(
                    message: 'Email cannot be changed',
                    child: Icon(Icons.lock_outline,
                        size: 14, color: Colors.grey[400]),
                  ),
                ]),
              ),
              const SizedBox(height: 10),
              AppTextField(
                  label: 'Full Name',
                  controller: name,
                  prefixIcon: Icons.person),
              AppTextField(
                  label: 'Phone',
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  prefixIcon: Icons.phone),
              AppTextField(
                  label: 'Subject',
                  controller: subject,
                  prefixIcon: Icons.book),
              AppTextField(
                  label: 'Qualification',
                  controller: qual,
                  prefixIcon: Icons.school),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                value: selectedClass,
                decoration: const InputDecoration(labelText: 'Assigned Class'),
                items: [1, 2, 3, 4, 5, 6, 7]
                    .map((c) =>
                        DropdownMenuItem(value: c, child: Text('Class $c')))
                    .toList(),
                onChanged: (v) => setS(() => selectedClass = v!),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            ElevatedButton.icon(
              icon: const Icon(Icons.save, size: 16),
              label: const Text('Save'),
              onPressed: () async {
                Navigator.pop(context);
                final res = await ApiService.updateTeacher(teacher['_id'], {
                  'name': name.text.trim(),
                  'phone': phone.text.trim(),
                  'subject': subject.text.trim(),
                  'qualification': qual.text.trim(),
                  'assignedClass': selectedClass,
                });
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(res['message'] ??
                      (res['success'] == true
                          ? 'Teacher updated!'
                          : 'Update failed')),
                  backgroundColor: res['success'] == true
                      ? AppTheme.success
                      : AppTheme.danger,
                ));
                if (res['success'] == true) _load();
              },
            ),
          ],
        ),
      ),
    );
  }
  // ────────────────────────────────────────────────────────────────────────────

  void _togglePermission(dynamic teacher) async {
    final u = teacher['userId'] ?? {};
    final name = u['name'] ?? 'this teacher';
    final current = teacher['canMarkTeacherAttendance'] == true;
    final action = current ? 'Revoke' : 'Grant';

    final confirm = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
              title: Text('$action Attendance Permission'),
              content: Text(current
                  ? 'Remove "$name" from marking teacher attendance?'
                  : 'Allow "$name" to mark attendance for all teachers?'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel')),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor:
                          current ? AppTheme.danger : AppTheme.success),
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(action),
                ),
              ],
            ));

    if (confirm != true) return;
    final res =
        await ApiService.toggleTeacherAttendancePermission(teacher['_id']);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(res['message'] ?? 'Done'),
      backgroundColor: AppTheme.success,
    ));
    _load();
  }

  void _confirmDelete(dynamic teacher) {
    final u = teacher['userId'] ?? {};
    showDialog(
        context: context,
        builder: (_) => AlertDialog(
              title: const Text('Remove Teacher'),
              content: Text('Deactivate ${u['name']}?'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel')),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.danger),
                  onPressed: () async {
                    Navigator.pop(context);
                    await ApiService.removeTeacher(teacher['_id']);
                    _load();
                  },
                  child: const Text('Remove'),
                ),
              ],
            ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Teachers (${_filtered.length})'),
        actions: [
          IconButton(
              icon: const Icon(Icons.person_add), onPressed: _showAddDialog)
        ],
      ),
      body: Column(children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search by name, subject or email…',
              prefixIcon: Icon(Icons.search),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
        Expanded(
          child: _loading
              ? const LoadingWidget()
              : _filtered.isEmpty
                  ? const EmptyState(
                      message: 'No teachers found', icon: Icons.school)
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _filtered.length,
                        itemBuilder: (_, i) {
                          final t = _filtered[i];
                          final u = t['userId'] ?? {};
                          final active = u['isActive'] == true;
                          final canMark = t['canMarkTeacherAttendance'] == true;
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(children: [
                                CircleAvatar(
                                  backgroundColor: active
                                      ? AppTheme.primary.withOpacity(0.12)
                                      : Colors.grey.withOpacity(0.1),
                                  radius: 24,
                                  child: Text(
                                    (u['name'] ?? 'T')[0].toUpperCase(),
                                    style: TextStyle(
                                        color: active
                                            ? AppTheme.primary
                                            : Colors.grey,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                      Row(children: [
                                        Expanded(
                                            child: Text(u['name'] ?? '',
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 15))),
                                        StatusChip(
                                            status:
                                                active ? 'active' : 'inactive'),
                                      ]),
                                      const SizedBox(height: 2),
                                      Text(
                                          '${t['subject']} • Class ${t['assignedClass']}',
                                          style: const TextStyle(fontSize: 13)),
                                      Text(u['email'] ?? '',
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600])),
                                      const SizedBox(height: 6),
                                      Row(children: [
                                        GestureDetector(
                                          onTap: () => _togglePermission(t),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: canMark
                                                  ? AppTheme.success
                                                      .withOpacity(0.12)
                                                  : Colors.grey
                                                      .withOpacity(0.1),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              border: Border.all(
                                                  color: canMark
                                                      ? AppTheme.success
                                                      : Colors.grey.shade300),
                                            ),
                                            child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                      canMark
                                                          ? Icons.how_to_reg
                                                          : Icons.no_accounts,
                                                      size: 14,
                                                      color: canMark
                                                          ? AppTheme.success
                                                          : Colors.grey),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    canMark
                                                        ? 'Can Mark Attendance'
                                                        : 'Tap to Grant Attendance',
                                                    style: TextStyle(
                                                        fontSize: 11,
                                                        color: canMark
                                                            ? AppTheme.success
                                                            : Colors.grey[600],
                                                        fontWeight:
                                                            FontWeight.w600),
                                                  ),
                                                ]),
                                          ),
                                        ),
                                      ]),
                                    ])),
                                // ─── Updated popup menu with Edit ───────────
                                PopupMenuButton(
                                  itemBuilder: (_) => [
                                    const PopupMenuItem(
                                        value: 'edit',
                                        child: Row(children: [
                                          Icon(Icons.edit,
                                              color: Colors.orange),
                                          SizedBox(width: 8),
                                          Text('Edit'),
                                        ])),
                                    const PopupMenuItem(
                                        value: 'permission',
                                        child: Row(children: [
                                          Icon(Icons.how_to_reg,
                                              color: Colors.blue),
                                          SizedBox(width: 8),
                                          Text('Toggle Attendance'),
                                        ])),
                                    const PopupMenuItem(
                                        value: 'delete',
                                        child: Row(children: [
                                          Icon(Icons.delete, color: Colors.red),
                                          SizedBox(width: 8),
                                          Text('Remove'),
                                        ])),
                                  ],
                                  onSelected: (v) {
                                    if (v == 'edit') _showEditDialog(t);
                                    if (v == 'permission') _togglePermission(t);
                                    if (v == 'delete') _confirmDelete(t);
                                  },
                                ),
                                // ────────────────────────────────────────────
                              ]),
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ]),
    );
  }
}
