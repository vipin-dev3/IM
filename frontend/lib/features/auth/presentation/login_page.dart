import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_theme.dart';
import '../services/auth_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.isDark,
    required this.onLoginSuccess,
    this.authService,
    this.onBackToHome,
    this.onExploreDemo,
  });

  final bool isDark;
  final VoidCallback onLoginSuccess;
  final AuthService? authService;
  final VoidCallback? onBackToHome;
  final VoidCallback? onExploreDemo;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late final AuthService _authService;

  bool _isLoading = false;
  bool _isSignUpMode = false;
  bool _isPasswordHidden = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (_isSignUpMode) {
        await _authService.signUpWithEmailAndPassword(
          fullName: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
        if (mounted) widget.onLoginSuccess();
      } else {
        await _authService.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
        if (mounted) widget.onLoginSuccess();
      }
    } on AuthServiceException catch (error) {
      setState(() {
        _errorMessage = error.message;
      });
    } catch (e) {
      setState(() {
        _errorMessage = "An unexpected error occurred. Please check network connection.";
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email is required';

    final emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    if (!emailRegex.hasMatch(email)) return 'Enter a valid email address';

    return null;
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return 'Password is required';
    if (password.length < 8) return 'Password must be at least 8 characters';
    if (!RegExp(r'\d').hasMatch(password)) {
      return 'Password must contain at least 1 number';
    }

    return null;
  }

  void _toggleMode() {
    setState(() {
      _isSignUpMode = !_isSignUpMode;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = _isSignUpMode ? 'Create Account' : 'Welcome to IMA';
    final actionLabel = _isSignUpMode ? 'Create Account' : 'Sign In';

    return Scaffold(
      backgroundColor: AppColors.bg(widget.isDark),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Container(
                padding: const EdgeInsets.all(36),
                decoration: BoxDecoration(
                  color: AppColors.surface(widget.isDark),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColors.border(widget.isDark).withValues(alpha: 0.8),
                  ),
                  boxShadow: AppDesign.cardShadow(widget.isDark),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.onBackToHome != null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: widget.onBackToHome,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.textMuted(widget.isDark),
                            padding: EdgeInsets.zero,
                          ),
                          icon: const Icon(Icons.arrow_back_rounded, size: 16),
                          label: const Text(
                            "Back to Website",
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),

                    const SizedBox(height: 12),

                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryVibrant.withValues(alpha: 0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          'assets/images/app_icon.png',
                          height: 52,
                          width: 52,
                        ),
                      ),
                    ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.8, 0.8)),

                    const SizedBox(height: 18),

                    Text(
                      title,
                      style: TextStyle(
                        color: AppColors.textMain(widget.isDark),
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isSignUpMode
                          ? "Join the retail management workspace"
                          : "Sign in to access your inventory & POS",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textMuted(widget.isDark),
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 24),

                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.bg(widget.isDark),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border(widget.isDark)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildAuthTab(
                              title: "Sign In",
                              isActive: !_isSignUpMode,
                              onTap: () {
                                if (_isSignUpMode) _toggleMode();
                              },
                            ),
                          ),
                          Expanded(
                            child: _buildAuthTab(
                              title: "Register",
                              isActive: _isSignUpMode,
                              onTap: () {
                                if (!_isSignUpMode) _toggleMode();
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    if (_errorMessage != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50.withValues(alpha: widget.isDark ? 0.15 : 1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  color: Colors.redAccent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.2),

                    Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          if (_isSignUpMode) ...[
                            TextFormField(
                              controller: _nameController,
                              style: TextStyle(color: AppColors.textMain(widget.isDark)),
                              decoration: const InputDecoration(
                                labelText: 'Full Name',
                                prefixIcon: Icon(Icons.person_outline_rounded, color: AppColors.primaryVibrant),
                              ),
                              validator: (val) => val == null || val.trim().isEmpty ? 'Full name is required' : null,
                            ).animate().fadeIn(duration: 300.ms),
                            const SizedBox(height: 16),
                          ],

                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            style: TextStyle(color: AppColors.textMain(widget.isDark)),
                            decoration: const InputDecoration(
                              labelText: 'Email Address',
                              prefixIcon: Icon(Icons.email_outlined, color: AppColors.primaryVibrant),
                            ),
                            validator: _validateEmail,
                          ),

                          const SizedBox(height: 16),

                          TextFormField(
                            controller: _passwordController,
                            obscureText: _isPasswordHidden,
                            style: TextStyle(color: AppColors.textMain(widget.isDark)),
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock_outline_rounded, color: AppColors.primaryVibrant),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _isPasswordHidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                  color: AppColors.textMuted(widget.isDark),
                                ),
                                onPressed: () => setState(() => _isPasswordHidden = !_isPasswordHidden),
                              ),
                            ),
                            validator: _validatePassword,
                          ),

                          const SizedBox(height: 24),

                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryVibrant,
                                foregroundColor: Colors.white,
                                elevation: 4,
                                shadowColor: AppColors.primaryVibrant.withValues(alpha: 0.4),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: _isLoading ? null : _submit,
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                                    )
                                  : Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          actionLabel,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                        ),
                                        const SizedBox(width: 8),
                                        const Icon(Icons.arrow_forward_rounded, size: 16),
                                      ],
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (widget.onExploreDemo != null) ...[
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(child: Divider(color: AppColors.border(widget.isDark))),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              "OR",
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMuted(widget.isDark),
                              ),
                            ),
                          ),
                          Expanded(child: Divider(color: AppColors.border(widget.isDark))),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          onPressed: widget.onExploreDemo,
                          icon: const Icon(Icons.play_circle_filled_rounded, color: AppColors.emerald500, size: 20),
                          label: const Text(
                            "Explore Live Interactive Demo",
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textMain(widget.isDark),
                            side: BorderSide(color: AppColors.emerald500.withValues(alpha: 0.5), width: 1.5),
                            backgroundColor: AppColors.emerald500.withValues(alpha: 0.08),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Try POS, Purchase Orders, CRM, & Reports instantly without a backend.",
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: AppColors.textMuted(widget.isDark)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAuthTab({
    required String title,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isActive ? AppColors.surface(widget.isDark) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isActive ? AppDesign.softShadow : null,
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
            color: isActive ? AppColors.primaryVibrant : AppColors.textMuted(widget.isDark),
          ),
        ),
      ),
    );
  }
}
