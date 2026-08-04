import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/theme.dart';
import 'layout/saas_layout_screen.dart';
import 'services/auth_service.dart';
import 'views/login_page.dart';
import 'views/store_setup_page.dart';
import 'views/onboarding_view.dart';

void main() async {
  // Ensure Flutter bindings are initialized before accessing native storage
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive and open a permanent "box" (table) on the device
  await Hive.initFlutter();
  await Hive.openBox('offline_inventory');

  runApp(const ProductCatalogApp());
}

class ProductCatalogApp extends StatefulWidget {
  const ProductCatalogApp({super.key});

  @override
  State<ProductCatalogApp> createState() => _ProductCatalogAppState();
}

class _ProductCatalogAppState extends State<ProductCatalogApp> {
  bool _isDark = false; // REVERTED: Now starts in Light Mode by default
  bool _hasStarted = false; // Track if user clicked "Get Started"
  final _authService = AuthService();
  int _authRefreshKey = 0;

  void _toggleTheme() {
    setState(() {
      _isDark = !_isDark;
    });
  }

  Future<void> _onLogout() async {
    await _authService.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IMA',
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      theme: _buildTheme(false),
      darkTheme: _buildTheme(true),

      home: StreamBuilder<AuthSession?>(
        stream: _authService.authStateChanges,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Scaffold(
              backgroundColor: AppColors.bg(_isDark),
              body: const Center(child: CircularProgressIndicator()),
            );
          }

          final session = _authService.currentSession ?? snapshot.data;

          if (session == null) {
            if (!_hasStarted) {
              return OnboardingView(
                isDark: _isDark,
                onGetStarted: () => setState(() => _hasStarted = true),
              );
            }
            return LoginPage(
              key: ValueKey(_authRefreshKey),
              isDark: _isDark,
              authService: _authService,
              onLoginSuccess: () => setState(() => _authRefreshKey++),
            );
          }

          if (session.storeId == null) {
            return StoreSetupPage(
              isDark: _isDark,
              authService: _authService,
              onSetupComplete: () => setState(() => _authRefreshKey++),
            );
          }

          return SaasLayoutScreen(
            isDark: _isDark,
            toggleTheme: _toggleTheme,
            onLogout: _onLogout,
            authService: _authService, // Pass it down
          );
        },
      ),

      debugShowCheckedModeBanner: false,
    );
  }

  ThemeData _buildTheme(bool isDark) {
    final baseTextTheme = isDark 
      ? Typography.material2021().white 
      : Typography.material2021().black;

    return ThemeData(
      useMaterial3: true,
      textTheme: GoogleFonts.poppinsTextTheme(baseTextTheme),
      brightness: isDark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: AppColors.bg(isDark),
      colorScheme: ColorScheme.fromSeed(
        brightness: isDark ? Brightness.dark : Brightness.light,
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        surface: AppColors.surface(isDark),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface(isDark),
        elevation: isDark ? 4 : 2,
        shadowColor: isDark ? Colors.black45 : const Color(0x1A000000),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.inputBg(isDark),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: AppColors.border(isDark)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: AppColors.primary, width: 2),
        ),
        labelStyle: TextStyle(color: AppColors.textMuted(isDark)),
        hintStyle: TextStyle(color: AppColors.textMuted(isDark)),
      ),
    );
  }
}
