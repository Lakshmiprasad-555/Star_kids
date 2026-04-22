import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_provider.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';

class LeaveScreen extends StatefulWidget {
  const LeaveScreen({super.key});
  @override
  State<LeaveScreen> createState() => _LeaveScreenState();
}

class _LeaveScreenState extends State<LeaveScreen> with SingleTickerProviderStateMixin {
  late TabController _tab;
  List _myLeaves = [];
  List _allLeaves = [];
  bool _loading = true;
  String? _role;

  @override
  void initState() {
    super.initState();
    _role = context.read<AuthProvider>().role;
    _tab = TabController(length: _role == 'principal' ? 2 : 1, vsync: this);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final myRes = await ApiService.getMyLeaves();
    if (myRes['success'] == true) _myLeaves = myRes['data'] ?? [];
    if (_role == 'principal') {
      final allRes = await ApiService.getAllLeaves();
      if (allRes['success'] == true) _allLeaves = allRes['data'] ?? [];
    }
    setState(() => _loading = false);
  }

  void _showApplyDialog() {
    final reason = TextEditingController();
    DateTime? from;
    DateTime? to;
    String type = _role == 'teacher' ? 'teacher_leave' : 'student_leave';

    showDialog(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        title: const Text('Apply for Leave'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          AppTextField(label: 'Reason', controller: reason, maxLines: 3, prefixIcon: Icons.notes),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: OutlinedButton.icon(
              icon: const Icon(Icons.date_range),
              label: Text(from != null ? DateFormat('dd MMM').format(from!) : 'From Date'),
              onPressed: () async {
                final d = await showDatePicker(context: context,
                    initialDate: DateTime.now(), firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)));
                if (d != null) setS(() => from = d);
              },
            )),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(
              icon: const Icon(Icons.date_range),
              label: Text(to != null ? DateFormat('dd MMM').format(to!) : 'To Date'),
              onPressed: () async {
                final d = await showDatePicker(context: context,
                    initialDate: from ?? DateTime.now(), firstDate: from ?? DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)));
                if (d != null) setS(() => to = d);
              },
            )),
          ]),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: () async {
            if (reason.text.isEmpty || from == null || to == null) return;
            Navigator.pop(context);
            final res = await ApiService.applyLeave({
              'type': type, 'reason': reason.text,
              'fromDate': from!.toIso8601String(), 'toDate': to!.toIso8601String(),
            });
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(res['message'] ?? 'Leave applied'),
              backgroundColor: AppTheme.success,
            ));
            if (res['success'] == true) _load();
          }, child: const Text('Apply')),
        ],
      ),
    ));
  }

  Widget _leaveCard(dynamic l, {bool showActions = false}) {
    final from = DateTime.tryParse(l['fromDate'] ?? '');
    final to = DateTime.tryParse(l['toDate'] ?? '');
    final fmt = DateFormat('dd MMM yyyy');
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.primary.withOpacity(0.1),
          child: const Icon(Icons.beach_access, color: AppTheme.primary),
        ),
        title: Text(l['reason'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${from != null ? fmt.format(from) : '-'} → ${to != null ? fmt.format(to) : '-'}'),
          if (showActions && l['userId'] != null)
            Text(l['userId']['name'] ?? '', style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ]),
        trailing: showActions && l['status'] == 'pending'
            ? Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  icon: const Icon(Icons.check_circle, color: AppTheme.success),
                  onPressed: () async {
                    await ApiService.updateLeave(l['_id'], 'approved');
                    _load();
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.cancel, color: AppTheme.danger),
                  onPressed: () async {
                    await ApiService.updateLeave(l['_id'], 'rejected');
                    _load();
                  },
                ),
              ])
            : StatusChip(status: l['status'] ?? 'pending'),
        isThreeLine: showActions,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Leave'),
        actions: [IconButton(icon: const Icon(Icons.add), onPressed: _showApplyDialog)],
        bottom: _role == 'principal'
            ? TabBar(
                controller: _tab,
                indicatorColor: AppTheme.gold,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                tabs: const [Tab(text: 'My Leaves'), Tab(text: 'All Requests')],
              )
            : null,
      ),
      body: _loading
          ? const LoadingWidget()
          : _role == 'principal'
              ? TabBarView(controller: _tab, children: [
                  _myLeaves.isEmpty
                      ? const EmptyState(message: 'No leave history', icon: Icons.beach_access)
                      : ListView.builder(padding: const EdgeInsets.all(12), itemCount: _myLeaves.length,
                          itemBuilder: (_, i) => _leaveCard(_myLeaves[i])),
                  _allLeaves.isEmpty
                      ? const EmptyState(message: 'No leave requests', icon: Icons.beach_access)
                      : ListView.builder(padding: const EdgeInsets.all(12), itemCount: _allLeaves.length,
                          itemBuilder: (_, i) => _leaveCard(_allLeaves[i], showActions: true)),
                ])
              : _myLeaves.isEmpty
                  ? const EmptyState(message: 'No leave history', icon: Icons.beach_access)
                  : ListView.builder(padding: const EdgeInsets.all(12), itemCount: _myLeaves.length,
                      itemBuilder: (_, i) => _leaveCard(_myLeaves[i])),
    );
  }
}
