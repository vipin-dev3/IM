import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_theme.dart';

class OnboardingView extends StatefulWidget {
  final VoidCallback onGetStarted;
  final VoidCallback? onSignIn;
  final VoidCallback? onExploreDemo;
  final VoidCallback? toggleTheme;
  final bool isDark;

  const OnboardingView({
    super.key,
    required this.onGetStarted,
    this.onSignIn,
    this.onExploreDemo,
    this.toggleTheme,
    required this.isDark,
  });

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _featuresKey = GlobalKey();
  final GlobalKey _techKey = GlobalKey();

  int _activeModuleIndex = 0;

  final List<Map<String, dynamic>> _modules = [
    {
      'title': 'High-Speed Billing Desk',
      'tag': 'BILLING DESK',
      'icon': Icons.point_of_sale_rounded,
      'color': const Color(0xFF2563EB),
      'desc': 'Scan barcodes, adjust item discounts, calculate exact GST/CGST splits, and generate professional tax invoices in under 3 seconds.',
      'metrics': ['0.2s Barcode Lookup', 'Instant Print/Download', 'Split Cash/Card'],
    },
    {
      'title': 'Real-Time Stock & Batch Receiving',
      'tag': 'INVENTORY ENGINE',
      'icon': Icons.inventory_2_rounded,
      'color': const Color(0xFF0284C7),
      'desc': 'Automated inventory balance tracking with threshold notifications, batch-based receiving, and multi-unit catalog controls.',
      'metrics': ['Threshold Alerts', 'Batch Receiving', 'Auto Reconciliation'],
    },
    {
      'title': 'Natural Language Insights Assistant',
      'tag': 'SMART INSIGHTS',
      'icon': Icons.query_stats_rounded,
      'color': const Color(0xFF8B5CF6),
      'desc': 'Ask complex business questions in plain English: "Which items had lowest turnover this month?" using local semantic retrieval.',
      'metrics': ['Semantic Retrieval', 'Sales Trend Queries', 'Dead Stock Detection'],
    },
    {
      'title': 'Tax Rules & Compliance Engine',
      'tag': 'COMPLIANCE',
      'icon': Icons.account_balance_rounded,
      'color': const Color(0xFF10B981),
      'desc': 'Centralized tax code management with automated bracket assignments (0%, 5%, 12%, 18%, 28%) and auditable invoicing records.',
      'metrics': ['100% Tax Compliant', 'Automated SGST/CGST', 'Audit Ready'],
    },
  ];

  void _scrollToSection(GlobalKey key) {
    final context = key.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 960;
    final isTablet = screenWidth > 640 && screenWidth <= 960;

    return Scaffold(
      backgroundColor: AppColors.bg(widget.isDark),
      body: Column(
        children: [
          // Sticky Professional Web Navbar
          _buildNavbar(isDesktop),

          // Scrollable Website Body
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  // Hero Section
                  _buildHeroSection(isDesktop, isTablet),

                  // Key Stat Counter Strip
                  _buildStatsStrip(isDesktop),

                  const SizedBox(height: 60),

                  // Interactive Interface Mockup
                  _buildInteractiveInterfaceMockup(isDesktop),

                  const SizedBox(height: 80),

                  // Interactive Feature Showcase
                  Container(
                    key: _featuresKey,
                    child: _buildFeaturesSection(isDesktop),
                  ),

                  const SizedBox(height: 80),

                  // Interactive Module Switcher
                  _buildInteractiveModuleTabs(isDesktop),

                  const SizedBox(height: 80),

                  // Full Stack Architecture / Tech Specs
                  Container(
                    key: _techKey,
                    child: _buildTechSpecs(isDesktop),
                  ),

                  const SizedBox(height: 80),

                  // Call To Action Banner
                  _buildCtaBanner(isDesktop),

                  const SizedBox(height: 60),

                  // Footer
                  _buildFooter(isDesktop),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- TOP NAVBAR ---
  Widget _buildNavbar(bool isDesktop) {
    return Container(
      height: 72,
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 48 : 20),
      decoration: BoxDecoration(
        color: AppColors.surface(widget.isDark).withValues(alpha: 0.95),
        border: Border(
          bottom: BorderSide(
            color: AppColors.border(widget.isDark).withValues(alpha: 0.6),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Logo & Branding
          InkWell(
            onTap: () {
              _scrollController.animateTo(
                0,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
              );
            },
            borderRadius: BorderRadius.circular(8),
            child: Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryVibrant.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/images/app_icon.png',
                      height: 40,
                      width: 40,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  "IM",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                    color: AppColors.textMain(widget.isDark),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primaryVibrant.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: AppColors.primaryVibrant.withValues(alpha: 0.25),
                      width: 1,
                    ),
                  ),
                  child: const Text(
                    "INVENTORY MANAGEMENT",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: AppColors.primaryVibrant,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          // Desktop Nav Links
          if (isDesktop) ...[
            _buildNavButton("Modules", () => _scrollToSection(_featuresKey)),
            const SizedBox(width: 16),
            _buildNavButton("Architecture", () => _scrollToSection(_techKey)),
            const SizedBox(width: 24),
          ],

          // Theme Toggle
          if (widget.toggleTheme != null)
            IconButton(
              icon: Icon(
                widget.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                color: AppColors.textMain(widget.isDark),
                size: 20,
              ),
              tooltip: widget.isDark ? "Switch to Light Mode" : "Switch to Dark Mode",
              onPressed: widget.toggleTheme,
            ),

          const SizedBox(width: 12),

          // Sign In / Workspace Action Buttons
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textMain(widget.isDark),
              side: BorderSide(color: AppColors.border(widget.isDark)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            ),
            onPressed: widget.onSignIn ?? widget.onGetStarted,
            child: const Text("Sign In", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          ),

          const SizedBox(width: 12),

          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryVibrant,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            ),
            onPressed: widget.onGetStarted,
            icon: const Icon(Icons.arrow_forward_rounded, size: 16),
            label: const Text(
              "Launch App",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavButton(String label, VoidCallback onTap) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.textMuted(widget.isDark),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      ),
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      ),
    );
  }

  // --- HERO SECTION ---
  Widget _buildHeroSection(bool isDesktop, bool isTablet) {
    final horizontalPad = isDesktop ? 64.0 : 24.0;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: horizontalPad, vertical: isDesktop ? 70 : 40),
      child: Column(
        children: [
          // Top Pill Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primaryVibrant.withValues(alpha: 0.15),
                  AppColors.accentCyan.withValues(alpha: 0.15),
                ],
              ),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: AppColors.primaryVibrant.withValues(alpha: 0.3),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.layers_rounded, size: 16, color: AppColors.primaryVibrant),
                SizedBox(width: 8),
                Text(
                  "Next-Gen Retail OS • Web & Cloud Edition",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryVibrant,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 500.ms).slideY(begin: -0.2, end: 0),

          const SizedBox(height: 24),

          // Main Headline
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Text(
              "Intelligent Retail Suite & Instant Billing Desk for High-Growth Commerce",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: isDesktop ? 48 : (isTablet ? 36 : 28),
                fontWeight: FontWeight.w900,
                letterSpacing: -1.2,
                height: 1.15,
                color: AppColors.textMain(widget.isDark),
              ),
            ),
          ).animate().fadeIn(duration: 600.ms, delay: 100.ms).slideY(begin: 0.1, end: 0),

          const SizedBox(height: 20),

          // Subtitle
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Text(
              "Unify multi-item catalog management, lightning-fast barcode billing, automated tax rules invoicing, and natural language business forecasting in one seamless web platform.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: isDesktop ? 16 : 14,
                color: AppColors.textMuted(widget.isDark),
                height: 1.6,
                fontWeight: FontWeight.w400,
              ),
            ),
          ).animate().fadeIn(duration: 600.ms, delay: 200.ms),

          const SizedBox(height: 36),

          // Action Buttons
          Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryVibrant,
                  foregroundColor: Colors.white,
                  elevation: 6,
                  shadowColor: AppColors.primaryVibrant.withValues(alpha: 0.4),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: widget.onGetStarted,
                icon: const Icon(Icons.rocket_launch_rounded, size: 18),
                label: const Text(
                  "Get Started Free",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
              if (widget.onExploreDemo != null)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.emerald500,
                    foregroundColor: Colors.white,
                    elevation: 6,
                    shadowColor: AppColors.emerald500.withValues(alpha: 0.35),
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: widget.onExploreDemo,
                  icon: const Icon(Icons.play_circle_filled_rounded, size: 18),
                  label: const Text(
                    "Explore Live Demo",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textMain(widget.isDark),
                  side: BorderSide(color: AppColors.border(widget.isDark), width: 1.5),
                  backgroundColor: AppColors.surface(widget.isDark),
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => _scrollToSection(_featuresKey),
                icon: const Icon(Icons.explore_rounded, size: 18),
                label: const Text(
                  "Explore Features",
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                ),
              ),
            ],
          ).animate().fadeIn(duration: 600.ms, delay: 300.ms).slideY(begin: 0.1, end: 0),
        ],
      ),
    );
  }

  // --- STATS STRIP ---
  Widget _buildStatsStrip(bool isDesktop) {
    final stats = [
      {'val': '0 ms', 'label': 'Offline-First Sync', 'sub': 'Hive local database engine'},
      {'val': '100%', 'label': 'Tax Rules Compliant', 'sub': 'Automated CGST/SGST/IGST'},
      {'val': '99.9%', 'label': 'Cloud Availability', 'sub': 'PostgreSQL & Express core'},
      {'val': 'Insights', 'label': 'Natural Querying', 'sub': 'Local Semantic Sales Analytics'},
    ];

    return Container(
      margin: EdgeInsets.symmetric(horizontal: isDesktop ? 64 : 20),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.surface(widget.isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border(widget.isDark)),
        boxShadow: AppDesign.cardShadow(widget.isDark),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 600) {
            return Column(
              children: stats.map((s) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: _buildStatItem(s['val']!, s['label']!, s['sub']!),
              )).toList(),
            );
          }
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: stats.map((s) => Expanded(
              child: _buildStatItem(s['val']!, s['label']!, s['sub']!),
            )).toList(),
          );
        },
      ),
    ).animate().fadeIn(duration: 600.ms, delay: 400.ms);
  }

  Widget _buildStatItem(String value, String label, String sub) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: AppColors.primaryVibrant,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppColors.textMain(widget.isDark),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          sub,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            color: AppColors.textMuted(widget.isDark),
          ),
        ),
      ],
    );
  }

  // --- INTERACTIVE INTERFACE MOCKUP ---
  Widget _buildInteractiveInterfaceMockup(bool isDesktop) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: isDesktop ? 64 : 20),
      constraints: const BoxConstraints(maxWidth: 1100),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.primaryVibrant.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryVibrant.withValues(alpha: 0.12),
            blurRadius: 40,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Browser Top bar
          Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            color: widget.isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
            child: Row(
              children: [
                _dot(const Color(0xFFEF4444)),
                const SizedBox(width: 8),
                _dot(const Color(0xFFF59E0B)),
                const SizedBox(width: 8),
                _dot(const Color(0xFF10B981)),
                const SizedBox(width: 16),
                Expanded(
                  child: Container(
                    height: 26,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppColors.surface(widget.isDark),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: [
                        const Icon(Icons.lock_rounded, size: 12, color: AppColors.success),
                        const SizedBox(width: 8),
                        Text(
                          "https://ima-erp.retail.cloud/workspace",
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted(widget.isDark),
                            fontFamily: 'Courier',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Icon(Icons.refresh_rounded, size: 16, color: AppColors.textMuted(widget.isDark)),
              ],
            ),
          ),

          // App Dashboard Simulation Frame
          Container(
            padding: EdgeInsets.all(isDesktop ? 28 : 16),
            color: AppColors.surface(widget.isDark),
            child: Column(
              children: [
                // Top Simulated Metric Cards
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isSmall = constraints.maxWidth < 650;
                    return isSmall
                        ? Column(
                            children: [
                              _simCard("Total Master SKUs", "1,248 Items", Icons.inventory_2_rounded, Colors.blue),
                              const SizedBox(height: 12),
                              _simCard("Today's Gross Sales", "₹64,820", Icons.point_of_sale_rounded, const Color(0xFF10B981)),
                              const SizedBox(height: 12),
                              _simCard("Low Stock Alerts", "4 Urgent", Icons.warning_amber_rounded, Colors.orange),
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(child: _simCard("Total Master SKUs", "1,248 Items", Icons.inventory_2_rounded, Colors.blue)),
                              const SizedBox(width: 16),
                              Expanded(child: _simCard("Today's Gross Sales", "₹64,820", Icons.point_of_sale_rounded, Colors.green)),
                              const SizedBox(width: 16),
                              Expanded(child: _simCard("Low Stock Alerts", "4 Urgent", Icons.warning_amber_rounded, Colors.orange)),
                            ],
                          );
                  },
                ),

                const SizedBox(height: 20),

                // Simulated POS / Inventory Table preview
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.bg(widget.isDark),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border(widget.isDark)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryVibrant.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.flash_on_rounded, size: 16, color: AppColors.primaryVibrant),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                "Live Billing Checkout Stream",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: AppColors.textMain(widget.isDark),
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: AppColors.success,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  "Real-time Sync Active",
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.success,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _simTableRow("Wireless Barcode Scanner XT", "SKU-9901", "1 Unit", "18% GST", "₹2,499.00"),
                      const Divider(height: 16),
                      _simTableRow("Thermal Receipt Paper 80mm", "SKU-4412", "10 Rolls", "12% GST", "₹850.00"),
                      const Divider(height: 16),
                      _simTableRow("Cash Drawer Lock Master", "SKU-7720", "2 Units", "18% GST", "₹1,800.00"),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 800.ms, delay: 300.ms).scale(begin: const Offset(0.96, 0.96), end: const Offset(1, 1));
  }

  Widget _dot(Color color) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _simCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bg(widget.isDark),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border(widget.isDark)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted(widget.isDark),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textMain(widget.isDark),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _simTableRow(String name, String sku, String qty, String gst, String price) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark)),
              ),
              Text(
                sku,
                style: TextStyle(fontSize: 10, color: AppColors.textMuted(widget.isDark), fontFamily: 'Courier'),
              ),
            ],
          ),
        ),
        Expanded(
          flex: 1,
          child: Text(qty, style: TextStyle(fontSize: 11, color: AppColors.textMain(widget.isDark))),
        ),
        Expanded(
          flex: 1,
          child: Text(gst, style: TextStyle(fontSize: 11, color: AppColors.textMuted(widget.isDark))),
        ),
        Expanded(
          flex: 2,
          child: Text(
            price,
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primaryVibrant),
          ),
        ),
      ],
    );
  }

  // --- FEATURES SECTION ---
  Widget _buildFeaturesSection(bool isDesktop) {
    final features = [
      {
        'title': 'Real-Time Inventory Engine',
        'desc': 'Track stock changes as transactions happen with batch receiving and instant threshold warning indicators.',
        'icon': Icons.swap_vert_circle_rounded,
        'badge': 'AUTOMATED',
      },
      {
        'title': 'High-Speed Billing Desk',
        'desc': 'Lightning-fast cashier counter with keyboard barcode scanning, cart calculations, and instant receipt generation.',
        'icon': Icons.point_of_sale_rounded,
        'badge': 'INSTANT',
      },
      {
        'title': 'Tax Rules Management',
        'desc': 'Comprehensive GST tax tier assignment (0% to 28%), itemized CGST/SGST breakdowns, and compliant tax invoice numbering.',
        'icon': Icons.account_balance_rounded,
        'badge': 'TAX READY',
      },
      {
        'title': 'Natural Language Insights',
        'desc': 'Query your retail sales, inventory velocity, and reorder forecasts using conversational English with instant read-only SQL.',
        'icon': Icons.insights_rounded,
        'badge': 'INSIGHTS',
      },
      {
        'title': 'Invoice Archive & HTML Print',
        'desc': 'Audit trail of every completed transaction with one-click print, PDF export, and historical customer lookup.',
        'icon': Icons.receipt_long_rounded,
        'badge': 'AUDITABLE',
      },
      {
        'title': 'Multi-Platform & Web Native',
        'desc': 'Runs natively on modern web browsers, desktop Windows, and mobile devices with Hive local-first caching.',
        'icon': Icons.devices_rounded,
        'badge': 'RESPONSIVE',
      },
    ];

    return Container(
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 64 : 20),
      child: Column(
        children: [
          const Text(
            "COMPREHENSIVE ERP CAPABILITIES",
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
              color: AppColors.primaryVibrant,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            "Everything Your Retail Business Needs to Scale",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: isDesktop ? 32 : 24,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
              color: AppColors.textMain(widget.isDark),
            ),
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Text(
              "Built for single stores and multi-location retail chains who demand zero lag, auditable compliance, and modern aesthetics.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.textMuted(widget.isDark), height: 1.5),
            ),
          ),
          const SizedBox(height: 48),

          // Feature Grid
          LayoutBuilder(
            builder: (context, constraints) {
              int columns = constraints.maxWidth > 900 ? 3 : (constraints.maxWidth > 600 ? 2 : 1);
              return Wrap(
                spacing: 20,
                runSpacing: 20,
                children: features.map((f) {
                  double itemWidth = (constraints.maxWidth - (columns - 1) * 20) / columns;
                  return _buildFeatureCard(
                    f['title'] as String,
                    f['desc'] as String,
                    f['icon'] as IconData,
                    f['badge'] as String,
                    itemWidth,
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCard(String title, String desc, IconData icon, String badge, double width) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface(widget.isDark),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border(widget.isDark)),
        boxShadow: AppDesign.cardShadow(widget.isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primaryVibrant.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.primaryVibrant, size: 24),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.border(widget.isDark).withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: AppColors.primaryVibrant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textMain(widget.isDark),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            desc,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textMuted(widget.isDark),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // --- INTERACTIVE MODULE TABS ---
  Widget _buildInteractiveModuleTabs(bool isDesktop) {
    final active = _modules[_activeModuleIndex];

    return Container(
      margin: EdgeInsets.symmetric(horizontal: isDesktop ? 64 : 20),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: widget.isDark
              ? [const Color(0xFF131D31), const Color(0xFF0F172A)]
              : [const Color(0xFFEFF6FF), Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primaryVibrant.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          const Text(
            "CORE MODULE BREAKDOWN",
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: AppColors.primaryVibrant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Deep Dive Into The Architecture",
            style: TextStyle(
              fontSize: isDesktop ? 28 : 20,
              fontWeight: FontWeight.w900,
              color: AppColors.textMain(widget.isDark),
            ),
          ),
          const SizedBox(height: 28),

          // Interactive Tab Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_modules.length, (index) {
                final isSelected = index == _activeModuleIndex;
                final m = _modules[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: ChoiceChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(m['icon'] as IconData, size: 16, color: isSelected ? Colors.white : AppColors.textMain(widget.isDark)),
                        const SizedBox(width: 8),
                        Text(m['title'] as String),
                      ],
                    ),
                    selected: isSelected,
                    showCheckmark: false,
                    color: WidgetStateProperty.resolveWith((states) =>
                        states.contains(WidgetState.selected) ? AppColors.primaryVibrant : AppColors.surface(widget.isDark)),
                    side: BorderSide(
                      color: isSelected ? AppColors.primaryVibrant : AppColors.border(widget.isDark),
                    ),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppColors.textMain(widget.isDark),
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      fontSize: 12,
                    ),
                    onSelected: (val) {
                      if (val) setState(() => _activeModuleIndex = index);
                    },
                  ),
                );
              }),
            ),
          ),

          const SizedBox(height: 32),

          // Active Module Detail
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Container(
              key: ValueKey(_activeModuleIndex),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface(widget.isDark),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border(widget.isDark)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (active['color'] as Color).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(active['icon'] as IconData, color: active['color'] as Color, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            active['tag'] as String,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                              color: active['color'] as Color,
                            ),
                          ),
                          Text(
                            active['title'] as String,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textMain(widget.isDark),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    active['desc'] as String,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textMuted(widget.isDark),
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: (active['metrics'] as List<String>).map((met) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.bg(widget.isDark),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border(widget.isDark)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.check_circle_rounded, size: 14, color: AppColors.success),
                          const SizedBox(width: 6),
                          Text(
                            met,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMain(widget.isDark),
                            ),
                          ),
                        ],
                      ),
                    )).toList(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- TECH SPECS & ARCHITECTURE ---
  Widget _buildTechSpecs(bool isDesktop) {
    final tech = [
      {'title': 'Flutter Web & App', 'desc': 'Compiled with high performance WebAssembly / CanvasKit for fluid 60FPS UI.'},
      {'title': 'Node.js & Express', 'desc': 'Lightweight MVC micro-services with JWT authentication & rate limiting.'},
      {'title': 'PostgreSQL Database', 'desc': 'ACID-compliant relational store with foreign key integrity & indexing.'},
      {'title': 'Semantic Query Engine', 'desc': 'Local MiniLM embeddings for fast, private conversational catalog analytics.'},
    ];

    return Container(
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 64 : 20),
      child: Column(
        children: [
          const Text(
            "ENGINEERED FOR SCALE & RESILIENCE",
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: AppColors.primaryVibrant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Enterprise Technology Stack",
            style: TextStyle(
              fontSize: isDesktop ? 28 : 22,
              fontWeight: FontWeight.w900,
              color: AppColors.textMain(widget.isDark),
            ),
          ),
          const SizedBox(height: 36),

          LayoutBuilder(
            builder: (context, constraints) {
              int columns = constraints.maxWidth > 800 ? 4 : (constraints.maxWidth > 500 ? 2 : 1);
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: tech.map((t) {
                  double itemWidth = (constraints.maxWidth - (columns - 1) * 16) / columns;
                  return Container(
                    width: itemWidth,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surface(widget.isDark),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border(widget.isDark)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.terminal_rounded, size: 20, color: AppColors.primaryVibrant),
                        const SizedBox(height: 12),
                        Text(
                          t['title']!,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textMain(widget.isDark),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          t['desc']!,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted(widget.isDark),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  // --- CTA BANNER ---
  Widget _buildCtaBanner(bool isDesktop) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: isDesktop ? 64 : 20),
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 48 : 24, vertical: 48),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryVibrant.withValues(alpha: 0.35),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            "Ready to Modernize Your Retail Store?",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: const Text(
              "Join stores taking control of inventory, accelerating counter checkout, and ensuring flawless GST compliance.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.white70, height: 1.5),
            ),
          ),
          const SizedBox(height: 28),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primaryVibrant,
              elevation: 4,
              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 20),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: widget.onGetStarted,
            icon: const Icon(Icons.arrow_forward_rounded, size: 20),
            label: const Text(
              "Launch IM Workspace Now",
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }

  // --- FOOTER ---
  Widget _buildFooter(bool isDesktop) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 64 : 20, vertical: 32),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.border(widget.isDark).withValues(alpha: 0.6)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.asset('assets/images/app_icon.png', height: 24, width: 24),
              ),
              const SizedBox(width: 10),
              Text(
                "IM • Inventory Management",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted(widget.isDark),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.success,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                "All Systems Operational",
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.slate600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

