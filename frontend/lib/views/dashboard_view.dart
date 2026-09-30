import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:http/http.dart' as http;
import 'dart:convert' as convert;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/theme.dart';
import '../core/config.dart';
import 'ai_assistant_view.dart';

class DashboardView extends StatefulWidget {
  final bool isDark;
  final List<dynamic>? products;
  final VoidCallback? onRefresh;

  const DashboardView({
    super.key, 
    required this.isDark, 
    this.products,
    this.onRefresh,
  });

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  final String _baseUrl = AppConfig.baseUrl;
  final _storage = const FlutterSecureStorage();
  
  bool _isLoading = false;
  int _totalProducts = 0;
  int _totalStock = 0;
  int _lowStockAlerts = 0;

  @override
  void initState() {
    super.initState();
    if (widget.products != null) {
      _calculateStats(widget.products!);
    } else {
      _fetchDashboardData();
    }
  }

  @override
  void didUpdateWidget(DashboardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.products != null && oldWidget.products != widget.products) {
      _calculateStats(widget.products!);
    }
  }

  void _calculateStats(List<dynamic> products) {
    int stockSum = 0;
    int lowStockCount = 0;

    for (var p in products) {
      int qty = int.tryParse(p['total_quantity']?.toString() ?? '') 
             ?? int.tryParse(p['quantity']?.toString() ?? '') 
             ?? 0;
      stockSum += qty;
      if (qty <= 5) lowStockCount++;
    }

    setState(() {
      _totalProducts = products.length;
      _totalStock = stockSum;
      _lowStockAlerts = lowStockCount;
      _isLoading = false;
    });
  }

  Future<void> _fetchDashboardData() async {
    if (widget.onRefresh != null) {
      widget.onRefresh!();
      return;
    }

    setState(() => _isLoading = true);
    try {
      String? token = await _storage.read(key: 'jwt_token');
      final response = await http.get(
        Uri.parse('$_baseUrl/products'),
        headers: {
          "Content-Type": "application/json",
          if (token != null) "Authorization": "Bearer $token"
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> products = convert.jsonDecode(response.body);
        if (mounted) {
          _calculateStats(products);
        }
      } else if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppColors.primaryVibrant),
            const SizedBox(height: 16),
            Text(
              "Loading inventory analytics...",
              style: TextStyle(color: AppColors.textMuted(widget.isDark), fontSize: 13),
            ),
          ],
        ),
      );
    }

    bool isMobile = MediaQuery.of(context).size.width < 800;

    return RefreshIndicator(
      onRefresh: _fetchDashboardData,
      color: AppColors.primaryVibrant,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Executive Overview", style: AppColors.h1(widget.isDark)),
                    const SizedBox(height: 4),
                    Text(
                      "Real-time catalog metrics and live inventory balances",
                      style: TextStyle(color: AppColors.textMuted(widget.isDark), fontSize: 13),
                    ),
                  ],
                ),
                if (!isMobile)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryVibrant.withValues(alpha: 0.12),
                      foregroundColor: AppColors.primaryVibrant,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    icon: const Icon(Icons.sync_rounded, size: 16), 
                    label: const Text("Refresh Stream", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    onPressed: _fetchDashboardData, 
                  ),
              ],
            ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.1, end: 0),

            const SizedBox(height: 24),

            // AI Assistant Banner with Gradient Glow
            _buildAiAssistantBanner().animate().fadeIn(duration: 500.ms, delay: 100.ms).slideY(begin: 0.1, end: 0),

            const SizedBox(height: 28),

            // Quick Insights Chips
            Row(
              children: [
                Icon(Icons.bolt_rounded, size: 18, color: AppColors.primaryVibrant),
                const SizedBox(width: 8),
                Text(
                  "Instant Intelligence Queries",
                  style: TextStyle(color: AppColors.textMain(widget.isDark), fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildQuickActionChip("Top Performing SKUs", "What were our top 3 selling items in last month?"),
                  _buildQuickActionChip("Low Stock Thresholds", "Show me items with less than 10 units in stock"),
                  _buildQuickActionChip("Sales Volume Trend", "Compare sales between this week and last week"),
                  _buildQuickActionChip("Dead Stock Report", "Which catalog products had zero movement this week?"),
                ],
              ),
            ).animate().fadeIn(duration: 500.ms, delay: 150.ms),

            const SizedBox(height: 28),

            // Stat Cards Grid
            LayoutBuilder(
              builder: (context, constraints) {
                int crossAxisCount = 1;
                if (constraints.maxWidth > 1100) {
                  crossAxisCount = 3;
                } else if (constraints.maxWidth > 650) {
                  crossAxisCount = 2;
                }

                return GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 18,
                  mainAxisSpacing: 18,
                  childAspectRatio: isMobile ? 2.4 : 1.9,
                  children: [
                    _HoverStatCard(
                      title: "Catalog Master SKUs",
                      value: _totalProducts.toString(),
                      icon: Icons.inventory_2_rounded,
                      color: const Color(0xFF2563EB),
                      badgeText: "Active Master",
                      isDark: widget.isDark,
                    ),
                    _HoverStatCard(
                      title: "Total Physical Stock Units",
                      value: _totalStock.toString(),
                      icon: Icons.layers_rounded,
                      color: const Color(0xFF10B981),
                      badgeText: "In Stock",
                      isDark: widget.isDark,
                    ),
                    _HoverStatCard(
                      title: "Low Stock Action Items",
                      value: _lowStockAlerts.toString(),
                      icon: Icons.warning_amber_rounded,
                      color: const Color(0xFFF59E0B),
                      badgeText: _lowStockAlerts > 0 ? "Urgent Reorder" : "All Healthy",
                      isDark: widget.isDark,
                    ),
                  ],
                );
              },
            ).animate().fadeIn(duration: 600.ms, delay: 200.ms),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionChip(String label, String query) {
    return Padding(
      padding: const EdgeInsets.only(right: 10.0),
      child: ActionChip(
        avatar: Icon(Icons.psychology_rounded, size: 16, color: AppColors.primaryVibrant),
        label: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AiAssistantView(isDark: widget.isDark, initialQuery: query),
            ),
          );
        },
        backgroundColor: AppColors.surface(widget.isDark),
        labelStyle: TextStyle(color: AppColors.textMain(widget.isDark)),
        side: BorderSide(color: AppColors.border(widget.isDark)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildAiAssistantBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: AppColors.aiBannerGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withValues(alpha: 0.3),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 650;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Image.asset('assets/images/ai_logo.png', width: 28, height: 28),
                      ),
                      const SizedBox(width: 14),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "IMA Intelligence Copilot",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            "Natural Language Enterprise Analytics",
                            style: TextStyle(color: Colors.white70, fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (!isCompact)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        "Groq LLM Active",
                        style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                "Query stock movements, top profit margins, and dead inventory using conversational natural language prompts.",
                style: TextStyle(color: Colors.white, fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AiAssistantView(isDark: widget.isDark),
                    ),
                  );
                },
                icon: Icon(Icons.chat_bubble_rounded, color: AppColors.primaryVibrant, size: 16),
                label: const Text("Launch AI Query Console", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primaryVibrant,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 2,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HoverStatCard extends StatefulWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String badgeText;
  final bool isDark;

  const _HoverStatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.badgeText,
    required this.isDark,
  });

  @override
  State<_HoverStatCard> createState() => _HoverStatCardState();
}

class _HoverStatCardState extends State<_HoverStatCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _isHovered ? -4 : 0, 0),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppColors.surface(widget.isDark),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _isHovered
                ? widget.color.withValues(alpha: 0.5)
                : AppColors.border(widget.isDark).withValues(alpha: 0.8),
            width: _isHovered ? 1.5 : 1,
          ),
          boxShadow: _isHovered
              ? [
                  BoxShadow(
                    color: widget.color.withValues(alpha: 0.18),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ]
              : AppDesign.cardShadow(widget.isDark),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: widget.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(widget.icon, size: 24, color: widget.color),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: widget.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    widget.badgeText,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: widget.color,
                    ),
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: TextStyle(
                    color: AppColors.textMuted(widget.isDark),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  widget.value,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textMain(widget.isDark),
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}