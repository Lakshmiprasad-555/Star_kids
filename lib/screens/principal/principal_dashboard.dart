import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_provider.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';
import '../auth/login_screen.dart';
import '../shared/attendance_report_screen.dart';
import 'principal_attendance_screen.dart';
import '../shared/events_screen.dart';
import '../shared/leave_screen.dart';
import '../shared/messages_screen.dart';
import '../shared/profile_screen.dart';
import '../shared/timetable_screen.dart';
import '../shared/transport_screen.dart';

class PrincipalDashboard extends StatefulWidget {
  const PrincipalDashboard({super.key});
  @override
  State<PrincipalDashboard> createState() => _PrincipalDashboardState();
}

class _PrincipalDashboardState extends State<PrincipalDashboard> {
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
      final res =
          await ApiService.getDashboard('principal'); // change role here
      debugPrint('Dashboard response: $res'); // remove after testing
      if (res['success'] == true) {
        setState(() => _data = res['data']);
      }
    } catch (e) {
      debugPrint('Dashboard error: $e');
    } finally {
      if (mounted) setState(() => _loading = false); // ALWAYS stops spinner
    }
  }

  Future<void> _logout() async {
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        title: const Text('Principal Dashboard'),
        actions: [
          IconButton(
              icon: const Icon(Icons.person_outline),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()))),
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout),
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
                      // Welcome
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppTheme.primary, AppTheme.accent],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Good Day, ${auth.name}!',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              const Text('Star Kids English Medium School',
                                  style: TextStyle(
                                      color: Colors.white70, fontSize: 13)),
                            ]),
                      ),
                      const SizedBox(height: 16),

                      // Stats
                      const SectionHeader(title: 'School Overview'),
                      Row(children: [
                        Expanded(
                            child: StatCard(
                          title: 'Total Students',
                          icon: Icons.people,
                          value: '${_data?['totalStudents'] ?? 0}',
                          color: AppTheme.primary,
                        )),
                        const SizedBox(width: 12),
                        Expanded(
                            child: StatCard(
                          title: 'Total Teachers',
                          icon: Icons.school,
                          value: '${_data?['totalTeachers'] ?? 0}',
                          color: AppTheme.success,
                        )),
                      ]),
                      Row(children: [
                        Expanded(
                            child: StatCard(
                          title: "Today's Present",
                          icon: Icons.check_circle_outline,
                          value: '${_data?['attendance']?['present'] ?? 0}',
                          color: AppTheme.success,
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      const AttendanceReportScreen())),
                        )),
                        const SizedBox(width: 12),
                        Expanded(
                            child: StatCard(
                          title: 'Pending Fees',
                          icon: Icons.payments_outlined,
                          value: '${_data?['pendingFees'] ?? 0}',
                          color: AppTheme.danger,
                        )),
                      ]),

                      // Quick Actions
                      const SectionHeader(title: 'Quick Actions'),
                      GridView.count(
                        crossAxisCount: 3,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        children: [
                          _QuickAction(
                              icon: Icons.message,
                              label: 'Messages',
                              color: Colors.blue,
                              onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const MessagesScreen()))),
                          _QuickAction(
                              icon: Icons.event,
                              label: 'Events',
                              color: Colors.purple,
                              onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const EventsScreen()))),
                          _QuickAction(
                              icon: Icons.calendar_today,
                              label: 'Leave',
                              color: Colors.orange,
                              onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const LeaveScreen()))),
                          _QuickAction(
                              icon: Icons.schedule,
                              label: 'Timetable',
                              color: Colors.teal,
                              onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const TimetableScreen()))),
                          _QuickAction(
                              icon: Icons.directions_bus,
                              label: 'Transport',
                              color: Colors.indigo,
                              onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const TransportScreen()))),
                          _QuickAction(
                              icon: Icons.bar_chart,
                              label: 'Attendance',
                              color: Colors.green,
                              onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const PrincipalAttendanceScreen()))),
                        ],
                      ),

                      // Recent Notices
                      if (_data?['recentNotices'] != null) ...[
                        const SectionHeader(title: 'Recent Notices'),
                        ...(_data!['recentNotices'] as List)
                            .map((n) => NoticeCard(notice: n)),
                      ],
                    ]),
              ),
            ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickAction(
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
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 8),
          Text(label,
              style:
                  const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}
