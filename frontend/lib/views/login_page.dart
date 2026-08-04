import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../services/auth_service.dart';
import 'verification_pending_view.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.isDark,
    required this.onLoginSuccess,
    this.authService,
  });

  final bool isDark;
  final VoidCallback onLoginSuccess;
  final AuthService? authService;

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
  bool _isVerificationPending = false;
  String _pendingEmail = '';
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
        setState(() {
          _pendingEmail = _emailController.text.trim();
          _isVerificationPending = true;
        });
      } else {
        await _authService.signInWithEmailAndPassword(
          email: _emailController.text,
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
        _errorMessage = "An unexpected error occurred.";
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
    if (_isVerificationPending) {
      return VerificationPendingView(
        email: _pendingEmail,
        isDark: widget.isDark,
        onGoToLogin: () => setState(() {
          _isVerificationPending = false;
          _isSignUpMode = false;
        }),
      );
    }

    final title = _isSignUpMode ? 'Create Account' : 'Welcome Back';
    final actionLabel = _isSignUpMode ? 'Create Account' : 'Login';
    final switchLabelPart1 = _isSignUpMode ? 'Already have an account? ' : "Don't have an account? ";
    final switchLabelPart2 = _isSignUpMode ? 'Login' : 'Sign Up';

    return Scaffold(
      backgroundColor: AppColors.bg(widget.isDark),
      appBar: _isSignUpMode 
        ? AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: AppColors.textMain(widget.isDark)),
              onPressed: _toggleMode,
            ),
          )
        : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 450),
              child: Column(
                children: [
                  if (!_isSignUpMode) ...[
                    // Logo centered at top
                    Image.asset('assets/images/app_icon.png', height: 120, width: 120),
                    const SizedBox(height: 24),
                    // App Branding
                    Text(
                      "IMA",
                      style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const Text(
                      "Inventory Management Application",
                      style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 48),
                  ],
                  // Header
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _isSignUpMode ? "Start managing your retail store efficiently" : "Login to continue your journey",
                          style: TextStyle(color: AppColors.textMuted(widget.isDark), fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Error Message Box
                  if (_errorMessage != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      margin: const EdgeInsets.only(bottom: 24),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red.shade100),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline, color: Colors.red.shade400),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Form Fields
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        if (_isSignUpMode) ...[
                          TextFormField(
                            controller: _nameController,
                            style: TextStyle(color: AppColors.textMain(widget.isDark)),
                            decoration: InputDecoration(
                              labelText: 'Full Name',
                              prefixIcon: Icon(Icons.person_outline_rounded, color: Colors.black54),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.grey.shade200),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.grey.shade200),
                              ),
                              filled: true,
                              fillColor: Colors.blueGrey.shade50.withOpacity(0.3),
                            ),
                            validator: (value) => value?.isEmpty == true ? 'Name is required' : null,
                          ),
                          const SizedBox(height: 24),
                        ],
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          style: TextStyle(color: AppColors.textMain(widget.isDark)),
                          decoration: InputDecoration(
                            labelText: 'Email Address',
                            prefixIcon: Icon(_isSignUpMode ? Icons.email_outlined : Icons.person_outline_rounded, color: Colors.black54),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey.shade200),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey.shade200),
                            ),
                            filled: true,
                            fillColor: Colors.blueGrey.shade50.withOpacity(0.3),
                          ),
                          validator: _validateEmail,
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _isPasswordHidden,
                          style: TextStyle(color: AppColors.textMain(widget.isDark)),
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: Icon(Icons.lock_outline_rounded, color: Colors.black54),
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _isPasswordHidden = !_isPasswordHidden),
                              icon: Icon(_isPasswordHidden ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Theme.of(context).colorScheme.primary.withOpacity(0.5), width: 1.5),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                            ),
                            filled: true,
                            fillColor: Colors.blueGrey.shade50.withOpacity(0.3),
                          ),
                          validator: _validatePassword,
                        ),
                        const SizedBox(height: 16),
                        if (!_isSignUpMode)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Checkbox(
                                    value: true, 
                                    onChanged: (_) {},
                                    activeColor: Theme.of(context).colorScheme.primary,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                  ),
                                  Text("Remember Me", style: TextStyle(color: AppColors.textMuted(widget.isDark), fontSize: 13, fontWeight: FontWeight.w600)),
                                ],
                              ),
                              TextButton(
                                onPressed: () {},
                                child: Text("Forgot Password?", style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 13, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        const SizedBox(height: 40),
                        // Main Action Button
                        SizedBox(
                          height: 60,
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context).colorScheme.primary,
                              foregroundColor: Theme.of(context).colorScheme.onPrimary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 0,
                            ),
                            onPressed: _isLoading ? null : _submit,
                            child: _isLoading
                                ? const CircularProgressIndicator(color: Colors.white)
                                : Text(actionLabel, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                          ),
                        ),
                        const SizedBox(height: 24),
                        // Switch between Login/Signup
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(switchLabelPart1, style: TextStyle(color: AppColors.textMuted(widget.isDark))),
                            GestureDetector(
                              onTap: _toggleMode,
                              child: Text(switchLabelPart2, style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w900)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
