import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'services/api_service.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR', null);
  runApp(const EssiviviApp());
}

class EssiviviApp extends StatelessWidget {
  const EssiviviApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ESSIVIVI Agent',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _loading = true;
  bool _loggedIn = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final token = await ApiService.getToken();
    if (token != null) {
      try {
        await ApiService.getAgentMe();
        _loggedIn = true;
      } catch (_) {
        await ApiService.clearToken();
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: Color(0xFF1E3A8A))),
      );
    }
    return _loggedIn ? const HomeScreen() : const LoginScreen();
  }
}
