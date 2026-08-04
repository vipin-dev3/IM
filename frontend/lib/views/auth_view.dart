import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/theme.dart';
import '../core/config.dart';
import '../core/feedback_utils.dart';

class AuthView extends StatefulWidget {
  final bool isDark;
  final VoidCallback onLoginSuccess; // FIX 1: Now accepts the callback from main.dart

  const AuthView({
    super.key, 
    required this.isDark,
    required this.onLoginSuccess, // FIX 1: Added to constructor
  });

  @override
  State<AuthView> createState() => _AuthViewState();
}

class _AuthViewState extends State<AuthView> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  
  // Implements Scenario 2 Secure Enclave Storage
  final _storage = const FlutterSecureStorage(); 
  
  bool _isLoginMode = true;
  bool _isLoading = false;

  // SCENARIO 1: Validation Rules
  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) return 'Email is required';
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value)) return 'Enter a valid email format';
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 8) return 'Minimum 8 characters';
    if (!value.contains(RegExp(r'[0-9]'))) return 'Must contain at least 1 number';
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final endpoint = _isLoginMode ? '/login' : '/signup';
    final url = Uri.parse('${AppConfig.baseUrl}$endpoint');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': _emailCtrl.text, 'password': _passCtrl.text}),
      );

      final responseData = jsonDecode(response.body);

      // SCENARIO 3: Rate Limiting Graceful Catch
      if (response.statusCode == 429) {
        _showAlert('Too many attempts. Please try again in a few minutes.');
        return;
      }

      if ((response.statusCode == 200 && _isLoginMode) ||
          (response.statusCode == 201 && !_isLoginMode)) {
        // Securely store JWT and route directly to the dashboard.
        await _storage.write(key: 'jwt_token', value: responseData['token']);
        await _storage.write(
          key: 'auth_email',
          value: responseData['user']?['email']?.toString() ?? _emailCtrl.text.trim(),
        );
        if (mounted) {
          widget.onLoginSuccess(); // FIX 1: Trigger the callback to unlock the app!
        }
      } else {
        _showAlert(responseData['error'] ?? 'Authentication failed');
      }
    } catch (e) {
      _showAlert('Network error. Please check your connection.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showAlert(String message) {
    if (!mounted) return;
    if (message.contains('connection')) {
      AppFeedback.showError(context, "Connection failed. Please check your internet and try again.");
    } else {
      AppFeedback.showError(context, message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg(widget.isDark), // FIX 2: Changed from .background to .bg
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Card(
            // FIX 3: Moved padding inside the Card using a Padding widget
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_isLoginMode ? "Store Owner Sign In" : "Retailer Sign Up", 
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark))),
                    const SizedBox(height: 24),
                    
                    TextFormField(
                      controller: _emailCtrl,
                      style: TextStyle(color: AppColors.textMain(widget.isDark)),
                      decoration: InputDecoration(
                        labelText: 'Email Address',
                        labelStyle: TextStyle(color: AppColors.textMuted(widget.isDark))
                      ),
                      validator: _validateEmail,
                    ),
                    const SizedBox(height: 16),
                    
                    TextFormField(
                      controller: _passCtrl,
                      obscureText: true,
                      style: TextStyle(color: AppColors.textMain(widget.isDark)),
                      decoration: InputDecoration(
                        labelText: 'Password',
                        labelStyle: TextStyle(color: AppColors.textMuted(widget.isDark))
                      ),
                      validator: _validatePassword,
                    ),
                    const SizedBox(height: 24),
                    
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary(widget.isDark), foregroundColor: Colors.white),
                        onPressed: _isLoading ? null : _submit,
                        child: _isLoading 
                            ? const CircularProgressIndicator(color: Colors.white) 
                            : Text(_isLoginMode ? "Sign In" : "Create Account"),
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () => setState(() => _isLoginMode = !_isLoginMode),
                      child: Text(_isLoginMode ? "Need an account? Sign Up" : "Already have an account? Sign In"),
                    )
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
