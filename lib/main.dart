import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/presentation/login_page.dart';
import 'features/auth/presentation/onboarding_view.dart';
import 'features/auth/presentation/store_setup_page.dart';
import 'features/auth/services/auth_service.dart';
import 'shared/widgets/saas_layout_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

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
  bool _isDark = false;
  bool _hasStarted = false;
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
      title: 'IM - Inventory Management',
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      theme: _buildTheme(false),
      darkTheme: _buildTheme(true),
      home: StreamBuilder<AuthSession?>(
        stream: _authService.authStateChanges,
        builder: (context, snapshot) {
          Widget currentWidget;

          if (snapshot.connectionState == ConnectionState.waiting && _authService.currentSession == null) {
            currentWidget = Scaffold(
              key: const ValueKey('loading'),
              backgroundColor: AppColors.bg(_isDark),
              body: const Center(child: CircularProgressIndicator()),
            );
          } else {
            final session = _authService.currentSession ?? snapshot.data;

            if (session == null) {
              if (!_hasStarted) {
                currentWidget = OnboardingView(
                  key: const ValueKey('onboarding'),
                  isDark: _isDark,
                  toggleTheme: _toggleTheme,
                  onSignIn: () => setState(() => _hasStarted = true),
                  onGetStarted: () => setState(() => _hasStarted = true),
                  onExploreDemo: () {
                    _authService.signInAsDemo();
                    setState(() => _authRefreshKey++);
                  },
                );
              } else {
                currentWidget = LoginPage(
                  key: ValueKey('login_$_authRefreshKey'),
                  isDark: _isDark,
                  authService: _authService,
                  onBackToHome: () => setState(() => _hasStarted = false),
                  onLoginSuccess: () => setState(() => _authRefreshKey++),
                  onExploreDemo: () {
                    _authService.signInAsDemo();
                    setState(() => _authRefreshKey++);
                  },
                );
              }
            } else if (session.storeId == null && !session.isDemo) {
              currentWidget = StoreSetupPage(
                key: ValueKey('store_setup_$_authRefreshKey'),
                isDark: _isDark,
                authService: _authService,
                onSetupComplete: () => setState(() => _authRefreshKey++),
              );
            } else {
              currentWidget = SaasLayoutScreen(
                key: ValueKey('saas_layout_${session.isDemo ? 'demo' : 'live'}'),
                isDark: _isDark,
                toggleTheme: _toggleTheme,
                onLogout: _onLogout,
                authService: _authService,
              );
            }
          }

          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: child,
              );
            },
            child: currentWidget,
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
        seedColor: AppColors.primaryVibrant,
        primary: AppColors.primaryVibrant,
        surface: AppColors.surface(isDark),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface(isDark),
        elevation: isDark ? 4 : 2,
        shadowColor: isDark ? Colors.black54 : const Color(0x1A000000),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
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
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.border(isDark)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.border(isDark)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primaryVibrant, width: 2),
        ),
        labelStyle: TextStyle(color: AppColors.textMuted(isDark)),
        hintStyle: TextStyle(color: AppColors.textMuted(isDark)),
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStateProperty.all(
          isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
        ),
        headingTextStyle: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: isDark ? AppColors.darkTextMain : AppColors.slate700,
          letterSpacing: 0.4,
        ),
        dataTextStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppColors.textMain(isDark),
        ),
      ),
    );
  }
}
