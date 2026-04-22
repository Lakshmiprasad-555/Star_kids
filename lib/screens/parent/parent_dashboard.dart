import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_provider.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';
import '../auth/login_screen.dart';
import '../shared/events_screen.dart';
import '../shared/leave_screen.dart';
import '../shared/profile_screen.dart';
import '../shared/timetable_screen.dart';
import '../shared/transport_screen.dart';

class ParentDashboard extends StatefulWidget {
  const ParentDashboard({super.key});
  @override
  State<ParentDashboard> createState() => _ParentDashboardState();
}

class _ParentDashboardState extends State<ParentDashboard> {
  Map<String, dynamic>? _data;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.getDashboard('parent');
      if (res['success'] == true) setState(() => _data = res['data']);
    } catch (e) {
      debugPrint('Parent dashboard error: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final children = _data?['children'] as List? ?? [];
    final child = children.isNotEmpty ? children[0] : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Parent Dashboard'),
        actions: [
          IconButton(
              icon: const Icon(Icons.person_outline),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()))),
          IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await context.read<AuthProvider>().logout();
                if (!mounted) return;
                Navigator.pushReplacement(context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()));
              }),
        ],
      ),
      body: _loading
          ? const LoadingWidget()
          : RefreshIndicator(
              onRefresh: _load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Welcome Banner
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                              colors: [AppTheme.primary, AppTheme.accent]),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Welcome, ${auth.name}!',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold)),
                              if (child != null) ...[
                                const SizedBox(height: 8),
                                Row(children: [
                                  const Icon(Icons.child_care,
                                      color: Colors.white70, size: 16),
                                  const SizedBox(width: 6),
                                  Text(
                                      '${child['name']} • Class ${child['class']}-${child['section']}',
                                      style: const TextStyle(
                                          color: Colors.white70)),
                                ]),
                                Row(children: [
                                  const Icon(Icons.badge_outlined,
                                      color: Colors.white70, size: 16),
                                  const SizedBox(width: 6),
                                  Text('Adm: ${child['admissionNo']}',
                                      style: const TextStyle(
                                          color: Colors.white70)),
                                ]),
                              ],
                            ]),
                      ),
                      const SizedBox(height: 16),

                      // Child Stats
                      const SectionHeader(title: "Today's Summary"),
                      Row(children: [
                        Expanded(
                            child: StatCard(
                          title: "Today's Attendance",
                          icon: Icons.check_circle_outline,
                          value: (_data?['todayAttendance'] ?? 'Not Marked')
                              .toString()
                              .toUpperCase(),
                          color: _data?['todayAttendance'] == 'present'
                              ? AppTheme.success
                              : AppTheme.danger,
                        )),
                        const SizedBox(width: 12),
                        Expanded(
                            child: StatCard(
                          title: 'Pending Fees',
                          icon: Icons.payments_outlined,
                          value: 'Rs. ${_data?['totalDue'] ?? 0}',
                          color: (_data?['pendingFees'] ?? 0) > 0
                              ? AppTheme.danger
                              : AppTheme.success,
                        )),
                      ]),

                      // Quick Actions
                      const SectionHeader(title: 'Quick Access'),
                      GridView.count(
                        crossAxisCount: 3,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        children: [
                          _Tile(
                              icon: Icons.schedule,
                              label: 'Timetable',
                              color: Colors.teal,
                              onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const TimetableScreen()))),
                          _Tile(
                              icon: Icons.event,
                              label: 'Events',
                              color: Colors.purple,
                              onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const EventsScreen()))),
                          _Tile(
                              icon: Icons.beach_access,
                              label: 'Apply Leave',
                              color: Colors.orange,
                              onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const LeaveScreen()))),
                          _Tile(
                              icon: Icons.directions_bus,
                              label: 'Transport',
                              color: Colors.indigo,
                              onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const TransportScreen()))),
                          _Tile(
                              icon: Icons.grade,
                              label: 'Marks',
                              color: Colors.green,
                              onTap: () => _goMarks(context, child)),
                        ],
                      ),

                      // Recent Homework
                      if (_data?['recentHomework'] != null &&
                          (_data!['recentHomework'] as List).isNotEmpty) ...[
                        const SectionHeader(title: 'Recent Homework'),
                        ...(_data!['recentHomework'] as List).map((h) => Card(
                              child: ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor: Color(0xFFE3F2FD),
                                  child: Icon(Icons.assignment,
                                      color: AppTheme.primary),
                                ),
                                title: Text(h['title'] ?? '',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold)),
                                subtitle: Text(
                                    '${h['subject']} • Due: ${h['dueDate']?.toString().substring(0, 10) ?? 'N/A'}'),
                              ),
                            )),
                      ],

                      // Notices
                      if (_data?['notices'] != null &&
                          (_data!['notices'] as List).isNotEmpty) ...[
                        const SectionHeader(title: 'School Notices'),
                        ...(_data!['notices'] as List)
                            .map((n) => NoticeCard(notice: n)),
                      ],
                    ]),
              ),
            ),
    );
  }

  void _goMarks(BuildContext context, dynamic child) {
    if (child == null) return;
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) =>
                _MarksView(studentId: child['_id'], name: child['name'])));
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _Tile(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6)
          ],
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: color.withOpacity(0.1), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
          Text(label,
              style:
                  const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

class _MarksView extends StatefulWidget {
  final String studentId;
  final String name;
  const _MarksView({required this.studentId, required this.name});
  @override
  State<_MarksView> createState() => _MarksViewState();
}

class _MarksViewState extends State<_MarksView> {
  List _marks = [];
  Map<String, dynamic>? _summary;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await ApiService.getMarksByStudent(widget.studentId);
    if (res['success'] == true)
      setState(() {
        _marks = res['data'] ?? [];
        _summary = res['summary'];
        _loading = false;
      });
    else
      setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.name} — Marks')),
      body: _loading
          ? const LoadingWidget()
          : _marks.isEmpty
              ? const EmptyState(message: 'No marks recorded yet')
              : Column(children: [
                  if (_summary != null)
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(16),
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _S('Total Scored', '${_summary!['totalScored']}',
                                AppTheme.primary),
                            _S('Total Max', '${_summary!['totalMax']}',
                                Colors.grey),
                            _S('Overall %', _summary!['percentage'] ?? '0%',
                                AppTheme.success),
                          ]),
                    ),
                  Expanded(
                      child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _marks.length,
                    itemBuilder: (_, i) {
                      final m = _marks[i];
                      return Card(
                          child: ListTile(
                        title: Text(
                            '${m['subject']} — ${m['examType']}'
                                .replaceAll('_', ' ')
                                .toUpperCase(),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 13)),
                        subtitle:
                            Text('Scored: ${m['scored']} / ${m['maxMarks']}'),
                        trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(m['grade'] ?? '',
                                  style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primary)),
                              Text('${m['percentage']}%',
                                  style: const TextStyle(
                                      fontSize: 11, color: Colors.grey)),
                            ]),
                      ));
                    },
                  )),
                ]),
    );
  }
}

class _S extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _S(this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) => Column(children: [
        Text(value,
            style: TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ]);
}
