import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/auth_service.dart';
import 'quiz/quiz_module.dart';
import 'screens/welcome.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FinoraApp());
}

class FinoraApp extends StatelessWidget {
  const FinoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FINORA',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: lavender,
        colorScheme: ColorScheme.fromSeed(seedColor: purple),
        appBarTheme: const AppBarTheme(backgroundColor: lavender, foregroundColor: darkText, elevation: 0),
        filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
          backgroundColor: purple, foregroundColor: Colors.white,
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        )),
        inputDecorationTheme: InputDecorationTheme(
          filled: true, fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: palePurple)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: palePurple)),
        ),
      ),
      home: const AppGate(),
    );
  }
}

class AppGate extends StatefulWidget {
  const AppGate({super.key});
  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  final auth = AuthService();
  FinoraUser? user;
  bool loading = true;
  bool onboarded = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() { loading = true; error = null; });
    try {
      final prefs = await SharedPreferences.getInstance();
      await auth.initialize();
      await Future<void>.delayed(const Duration(milliseconds: 750));
      final restored = await auth.restore();
      if (!mounted) return;
      setState(() {
        onboarded = prefs.getBool('finora_onboarding_seen') ?? false;
        user = restored;
        loading = false;
      });
    } catch (e) {
      if (mounted) setState(() { loading = false; error = e.toString(); });
    }
  }

  Future<void> _finishOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('finora_onboarding_seen', true);
    if (mounted) setState(() => onboarded = true);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const SplashScreen();
    if (error != null) {
      return Scaffold(body: Center(child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const FinoMascot(size: 110, mood: FinoMood.thinking),
          const Text('FINORA could not start', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Text(error!, textAlign: TextAlign.center),
          const SizedBox(height: 18),
          FilledButton(onPressed: _start, child: const Text('Try again')),
        ]),
      )));
    }
    if (!onboarded) return OnboardingScreen(onDone: _finishOnboarding);
    if (user == null) return AuthScreen(auth: auth, onSignedIn: (value) => setState(() => user = value));
    return HomeShell(
      key: ValueKey(user!.uid ?? 'demo'),
      user: user!, auth: auth,
      onLogout: () => setState(() => user = null),
    );
  }
}
