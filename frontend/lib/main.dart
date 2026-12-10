import 'package:flutter/material.dart';

import 'screens/admin_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/api_service.dart';
import 'widgets/app_widgets.dart';




void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BaksoApp());
}

class BaksoApp extends StatefulWidget {
  const BaksoApp({super.key});

  @override
  State<BaksoApp> createState() => _BaksoAppState();
}

class _BaksoAppState extends State<BaksoApp> {
  AppUser? _user;
  bool _booting = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final user = await ApiService.restoreSession();
      if (mounted) setState(() => _user = user);
    } catch (_) {
      // Token rusak dibersihkan oleh ApiService; tetap arahkan ke login.
    } finally {
      if (mounted) setState(() => _booting = false);
    }
  }

  void _onAuthenticated(AppUser user) {
    setState(() => _user = user);
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (mounted) setState(() => _user = null);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bakso Cahbumen',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kPrimary,
          primary: kPrimary,
          secondary: kAccent,
        ).copyWith(surface: kSurface),
        scaffoldBackgroundColor: kBackground,
        textTheme: ThemeData.light().textTheme.apply(
              bodyColor: const Color(0xFF1B211C),
              displayColor: kDeep,
            ),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          elevation: 0,
          scrolledUnderElevation: 0,
          backgroundColor: kDeep,
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        dividerTheme: const DividerThemeData(color: kBorder, thickness: 1),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: kPrimary,
            textStyle: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: kSurface,
          selectedItemColor: kPrimary,
          unselectedItemColor: kMuted,
          elevation: 8,
          type: BottomNavigationBarType.fixed,
          selectedLabelStyle: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: TextStyle(fontSize: 11),
        ),
      ),
      home: _booting
          ? const _SplashScreen()
          : _user == null
              ? LoginScreen(onAuthenticated: _onAuthenticated)
              : _user!.isAdmin
                  ? AdminScreen(onLogout: _logout)
                  : HomeScreen(user: _user!, onLogout: _logout),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: kPrimary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.restaurant, size: 38, color: Colors.white),
            ),
            const SizedBox(height: 16),
            const Text(
              'Bakso Cahbumen',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: kDeep,
              ),
            ),
            const SizedBox(height: 20),
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(color: kPrimary, strokeWidth: 2.4),
            ),
            
          ],
        ),
      ),
    );
  }
}
