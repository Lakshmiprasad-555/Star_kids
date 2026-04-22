import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_provider.dart';
import '../../utils/theme.dart';
import '../../widgets/common_widgets.dart';
import '../auth/login_screen.dart';
import '../shared/leave_screen.dart';
import '../shared/profile_screen.dart';
import '../shared/timetable_screen.dart';
import 'teacher_attendance_marking_screen.dart';

class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({super.key});
  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  bool _canMarkTeacherAttendance = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.getDashboard('teacher');
      debugPrint(
          'Teacher dashboard response: $res'); // remove after fix confirmed
      if (res['success'] == true) {
        setState(() {
          _data = res['data'];
          _canMarkTeacherAttendance =
              res['data']?['canMarkTeacherAttendance'] == true;
        });
      }
    } catch (e) {
      debugPrint(
          'Teacher dashboard error: $e'); // this will tell you the real cause
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Teacher Dashboard'),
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
                              const SizedBox(height: 4),
                              Text(
                                  'Class Teacher — Class ${_data?['assignedClass'] ?? ''}',
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 13)),
                            ]),
                      ),
                      const SizedBox(height: 16),

                      // Teacher attendance permission banner
                      if (_canMarkTeacherAttendance)
                        GestureDetector(
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      const TeacherAttendanceMarkingScreen())),
                          child: Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: [
                                AppTheme.success.withOpacity(0.85),
                                AppTheme.success,
                              ]),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(children: [
                              Icon(Icons.how_to_reg,
                                  color: Colors.white, size: 22),
                              SizedBox(width: 12),
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    Text('Mark Teacher Attendance',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15)),
                                    Text(
                                        'You are authorised to mark all teachers\' attendance',
                                        style: TextStyle(
                                            color: Colors.white70,
                                            fontSize: 12)),
                                  ])),
                              Icon(Icons.arrow_forward_ios,
                                  color: Colors.white, size: 16),
                            ]),
                          ),
                        ),

                      const SectionHeader(title: "Today's Overview"),
                      Row(children: [
                        Expanded(
                            child: StatCard(
                                title: 'My Students',
                                icon: Icons.people,
                                value: '${_data?['totalStudents'] ?? 0}',
                                color: AppTheme.primary)),
                        const SizedBox(width: 12),
                        Expanded(
                            child: StatCard(
                                title: 'Present Today',
                                icon: Icons.check_circle,
                                value:
                                    '${_data?['attendance']?['present'] ?? 0}',
                                color: AppTheme.success)),
                      ]),
                      Row(children: [
                        Expanded(
                            child: StatCard(
                                title: 'Absent Today',
                                icon: Icons.cancel,
                                value:
                                    '${_data?['attendance']?['absent'] ?? 0}',
                                color: AppTheme.danger)),
                        const SizedBox(width: 12),
                        Expanded(
                            child: StatCard(
                                title: 'Active Homework',
                                icon: Icons.assignment,
                                value: '${_data?['pendingHomework'] ?? 0}',
                                color: AppTheme.warning)),
                      ]),

                      const SectionHeader(title: 'Quick Actions'),
                      Row(children: [
                        Expanded(
                            child: _ActionBtn(
                                icon: Icons.schedule,
                                label: 'Timetable',
                                onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const TimetableScreen())))),
                        const SizedBox(width: 10),
                        Expanded(
                            child: _ActionBtn(
                                icon: Icons.beach_access,
                                label: 'Apply Leave',
                                onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => const LeaveScreen())))),
                      ]),

                      if (_data?['notices'] != null) ...[
                        const SectionHeader(title: 'School Notices'),
                        ...(_data!['notices'] as List)
                            .map((n) => NoticeCard(notice: n)),
                      ],
                    ]),
              ),
            ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _ActionBtn(
      {required this.icon, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6)
          ],
        ),
        child: Row(children: [
          Icon(icon, color: AppTheme.primary),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}
