import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/auth_provider.dart';
import 'utils/theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/principal/principal_home.dart';
import 'screens/teacher/teacher_home.dart';
import 'screens/parent/parent_home.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: const StarKidsApp(),
    ),
  );
}

class StarKidsApp extends StatelessWidget {
  const StarKidsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Star Kids Connect',
      theme: AppTheme.theme,
      debugShowCheckedModeBanner: false,
      home: const SplashRouter(),
    );
  }
}

class SplashRouter extends StatefulWidget {
  const SplashRouter({super.key});
  @override
  State<SplashRouter> createState() => _SplashRouterState();
}

class _SplashRouterState extends State<SplashRouter> {
  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    await auth.tryAutoLogin();
    if (!mounted) return;
    _navigate();
  }

  void _navigate() {
    final auth = context.read<AuthProvider>();
    Widget home;
    if (!auth.isLoggedIn) {
      home = const LoginScreen();
    } else if (auth.role == 'principal') {
      home = const PrincipalHome();
    } else if (auth.role == 'teacher') {
      home = const TeacherHome();
    } else {
      home = const ParentHome();
    }
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => home));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A237E),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: const Color(0xFFFFD700),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(Icons.school, size: 60, color: Color(0xFF1A237E)),
            ),
            const SizedBox(height: 24),
            const Text('Star Kids Connect',
                style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Star Kids English Medium School',
                style: TextStyle(color: Color(0xFFFFD700), fontSize: 14)),
            const SizedBox(height: 48),
            const CircularProgressIndicator(color: Color(0xFFFFD700)),
          ],
        ),
      ),
    );
  }
}
