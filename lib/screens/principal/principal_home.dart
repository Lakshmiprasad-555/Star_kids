import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_provider.dart';
import '../../utils/theme.dart';
import 'principal_dashboard.dart';
import 'students_screen.dart';
import 'teachers_screen.dart';
import 'fees_screen.dart';
import 'principal_notices_screen.dart';
import '../shared/profile_screen.dart';

class PrincipalHome extends StatefulWidget {
  const PrincipalHome({super.key});
  @override
  State<PrincipalHome> createState() => _PrincipalHomeState();
}

class _PrincipalHomeState extends State<PrincipalHome> {
  int _idx = 0;

  final _screens = const [
    PrincipalDashboard(),
    StudentsScreen(),
    TeachersScreen(),
    FeesScreen(),
    PrincipalNoticesScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_idx],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _idx,
        onTap: (i) => setState(() => _idx = i),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppTheme.primary,
        unselectedItemColor: Colors.grey,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Students'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Teachers'),
          BottomNavigationBarItem(icon: Icon(Icons.payments), label: 'Fees'),
          BottomNavigationBarItem(icon: Icon(Icons.notifications), label: 'Notices'),
        ],
      ),
    );
  }
}
