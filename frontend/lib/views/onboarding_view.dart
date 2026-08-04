import 'package:flutter/material.dart';
import '../core/theme.dart';

class OnboardingView extends StatelessWidget {
  final VoidCallback onGetStarted;
  final bool isDark;

  const OnboardingView({
    super.key,
    required this.onGetStarted,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 40),
                child: Column(
                  children: [
                    // App Logo with Circular Glow (Matching MedAidConnect Style)
                    Container(
                      height: 180,
                      width: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary(isDark).withOpacity(0.2),
                            blurRadius: 50,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(40),
                      child: Image.asset(
                        'assets/images/app_icon.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 48),
                    // App Name (Styled like MedAidConnect)
                    Text(
                      "IMA",
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary(isDark),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Slogan
                    const Text(
                      "Inventory Management Application",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 48),
                    // Feature Card (High-Contrast White Card)
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.surface(isDark),
                        borderRadius: BorderRadius.circular(40),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 30,
                            offset: const Offset(0, 15),
                          )
                        ],
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 32),
                      child: Column(
                        children: [
                          _buildSimpleFeature(Icons.sync_rounded, "Real-time Stock Updates"),
                          const SizedBox(height: 24),
                          _buildSimpleFeature(Icons.verified_rounded, "GST Verified Billing"),
                          const SizedBox(height: 24),
                          _buildSimpleFeature(Icons.security_rounded, "Secure & Private Cloud"),
                          const SizedBox(height: 24),
                          _buildSimpleFeature(Icons.insights_rounded, "100% Growth Analytics"),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Primary "Get Started" Button
            Padding(
              padding: const EdgeInsets.all(32),
              child: SizedBox(
                width: double.infinity,
                height: 64,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary(isDark),
                    foregroundColor: AppColors.slate900, // Dark text on light blue
                    shape: const StadiumBorder(),
                    elevation: 0,
                  ),
                  onPressed: onGetStarted,
                  child: const Text(
                    "Get Started",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSimpleFeature(IconData icon, String label) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.primary(isDark).withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.primary(isDark), size: 22),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }
}
