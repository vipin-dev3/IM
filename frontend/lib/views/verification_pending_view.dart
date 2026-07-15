import 'package:flutter/material.dart';
import '../core/theme.dart';

class VerificationPendingView extends StatelessWidget {
  final String email;
  final VoidCallback onGoToLogin;
  final bool isDark;

  const VerificationPendingView({
    super.key,
    required this.email,
    required this.onGoToLogin,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 450),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.mark_email_read_rounded,
                    size: 80,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  "Verify Your Email",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textMain(isDark),
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  "We've sent a verification link to:",
                  style: TextStyle(color: AppColors.textMuted(isDark), fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  style: TextStyle(
                    color: AppColors.textMain(isDark),
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 40),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surface(isDark),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.border(isDark).withOpacity(0.5)),
                    boxShadow: AppDesign.softShadow,
                  ),
                  child: Column(
                    children: [
                      _buildStepRow(Icons.looks_one_rounded, "Check your inbox (and spam folder)"),
                      const SizedBox(height: 16),
                      _buildStepRow(Icons.looks_two_rounded, "Click the activation link in the email"),
                      const SizedBox(height: 16),
                      _buildStepRow(Icons.looks_3_rounded, "Return here to sign in to your store"),
                    ],
                  ),
                ),
                const SizedBox(height: 48),
                SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: const StadiumBorder(),
                      elevation: 0,
                    ),
                    onPressed: onGoToLogin,
                    child: const Text(
                      "Back to Sign In",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 24),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
          ),
        ),
      ],
    );
  }
}
