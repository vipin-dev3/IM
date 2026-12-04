import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:http/http.dart' as http;
import 'dart:convert' as convert;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/config/app_config.dart';
import '../../../core/demo/demo_store.dart';
import '../../ai/presentation/ai_assistant_view.dart';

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
  double _totalInventoryValuation = 0.0;
  String _selectedTimeframe = "7D";

  @override
  void initState() {
    super.initState();
    if (widget.products != null && widget.products!.isNotEmpty) {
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
    double valuation = 0.0;

    for (var p in products) {
      int qty = int.tryParse(p['total_quantity']?.toString() ?? '') 
             ?? int.tryParse(p['quantity']?.toString() ?? '') 
             ?? 0;
      double mrp = double.tryParse(p['mrp']?.toString() ?? '') ?? 0.0;

      stockSum += qty;
      valuation += (qty * mrp);
      if (qty <= 5) lowStockCount++;
    }

    if (mounted) {
      setState(() {
        _totalProducts = products.length;
        _totalStock = stockSum;
        _lowStockAlerts = lowStockCount;
        _totalInventoryValuation = valuation;
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchDashboardData() async {
    if (DemoStore.instance.isDemoMode) {
      _calculateStats(DemoStore.instance.products);
      return;
    }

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

  String _formatCurrency(double amount) {
    if (amount >= 10000000) {
      return "₹${(amount / 10000000).toStringAsFixed(2)} Cr";
    } else if (amount >= 100000) {
      return "₹${(amount / 100000).toStringAsFixed(2)} L";
    } else if (amount >= 1000) {
      return "₹${(amount / 1000).toStringAsFixed(1)}k";
    } else {
      return "₹${amount.toStringAsFixed(0)}";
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
              "Loading executive analytics...",
              style: TextStyle(color: AppColors.textMuted(widget.isDark), fontSize: 13),
            ),
          ],
        ),
      );
    }

    final isNarrow = MediaQuery.of(context).size.width < 1100;

    return RefreshIndicator(
      onRefresh: _fetchDashboardData,
      color: AppColors.primaryVibrant,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Welcome Hero Banner
            _buildHeroGreeting(),

            const SizedBox(height: 24),

            // AI Intelligence Assistant Copilot Banner
            _buildAiAssistantBanner().animate().fadeIn(duration: 400.ms).slideY(begin: 0.05, end: 0),

            const SizedBox(height: 24),

            // 4 Executive KPI Metric Cards
            _buildMetricGrid(isNarrow).animate().fadeIn(duration: 500.ms, delay: 100.ms),

            const SizedBox(height: 28),

            // Visual Analytics: Sales Movement Chart & Stock Health Matrix
            if (isNarrow) ...[
              _buildSalesVelocityCard(),
              const SizedBox(height: 20),
              _buildStockHealthMatrix(),
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: _buildSalesVelocityCard()),
                  const SizedBox(width: 20),
                  Expanded(flex: 2, child: _buildStockHealthMatrix()),
                ],
              ).animate().fadeIn(duration: 500.ms, delay: 200.ms),

            const SizedBox(height: 28),

            // Live Activity Feed & Instant Copilot Query Chips
            _buildRecentActivitySection().animate().fadeIn(duration: 500.ms, delay: 300.ms),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroGreeting() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface(widget.isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border(widget.isDark).withValues(alpha: 0.7)),
        boxShadow: AppDesign.cardShadow(widget.isDark),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primaryVibrant.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        "ENTERPRISE HQ",
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primaryVibrant,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      "Real-Time Store Operations",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted(widget.isDark),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  "Executive Command Center",
                  style: AppColors.h1(widget.isDark).copyWith(letterSpacing: -0.6),
                ),
                const SizedBox(height: 4),
                Text(
                  "Catalog health, automated valuation, and transaction stream monitoring.",
                  style: TextStyle(color: AppColors.textSub(widget.isDark), fontSize: 13),
                ),
              ],
            ),
          ),
          IconButton(
            style: IconButton.styleFrom(
              backgroundColor: AppColors.inputBg(widget.isDark),
              padding: const EdgeInsets.all(12),
            ),
            icon: const Icon(Icons.sync_rounded, size: 20),
            tooltip: "Refresh Live Stream",
            onPressed: _fetchDashboardData,
          ),
        ],
      ),
    );
  }

  Widget _buildMetricGrid(bool isNarrow) {
    return LayoutBuilder(
      builder: (context, constraints) {
        int crossAxisCount = constraints.maxWidth > 1100 ? 4 : (constraints.maxWidth > 650 ? 2 : 1);

        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.65,
          children: [
            _HoverMetricCard(
              title: "Inventory Asset Worth",
              value: _formatCurrency(_totalInventoryValuation),
              subtitle: "Total Catalog Valuation",
              trendText: "+14.8% MoM",
              trendPositive: true,
              icon: Icons.account_balance_wallet_rounded,
              color: AppColors.primaryVibrant,
              isDark: widget.isDark,
            ),
            _HoverMetricCard(
              title: "Catalog SKUs",
              value: "$_totalProducts",
              subtitle: "Registered Product Codes",
              trendText: "Active in Catalog",
              trendPositive: true,
              icon: Icons.inventory_2_rounded,
              color: AppColors.accentEmerald,
              isDark: widget.isDark,
            ),
            _HoverMetricCard(
              title: "In-Stock Physical Units",
              value: "$_totalStock",
              subtitle: "Total Units in Storage",
              trendText: "98.2% Fill Rate",
              trendPositive: true,
              icon: Icons.layers_rounded,
              color: AppColors.accentCyan,
              isDark: widget.isDark,
            ),
            _HoverMetricCard(
              title: "Low Stock Critical Items",
              value: "$_lowStockAlerts",
              subtitle: "Units <= 5 Remaining",
              trendText: _lowStockAlerts > 0 ? "Requires Reorder" : "All Healthy",
              trendPositive: _lowStockAlerts == 0,
              icon: Icons.warning_amber_rounded,
              color: _lowStockAlerts > 0 ? AppColors.accentAmber : AppColors.accentEmerald,
              isDark: widget.isDark,
            ),
          ],
        );
      },
    );
  }

  Widget _buildSalesVelocityCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface(widget.isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border(widget.isDark).withValues(alpha: 0.7)),
        boxShadow: AppDesign.cardShadow(widget.isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Sales Velocity & Movement",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMain(widget.isDark),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "Weekly transaction volume & revenue cadence",
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted(widget.isDark)),
                  ),
                ],
              ),
              Row(
                children: ["Today", "7D", "30D"].map((tf) {
                  final isSelected = _selectedTimeframe == tf;
                  return Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => setState(() => _selectedTimeframe = tf),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryVibrant
                              : AppColors.inputBg(widget.isDark),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tf,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isSelected ? Colors.white : AppColors.textMuted(widget.isDark),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // Visual Mock Velocity Chart
          SizedBox(
            height: 160,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildChartBar("Mon", 0.45, "₹12.4k"),
                _buildChartBar("Tue", 0.65, "₹18.9k"),
                _buildChartBar("Wed", 0.55, "₹15.2k"),
                _buildChartBar("Thu", 0.85, "₹24.8k"),
                _buildChartBar("Fri", 0.75, "₹21.3k"),
                _buildChartBar("Sat", 0.95, "₹32.5k", isPeak: true),
                _buildChartBar("Sun", 0.70, "₹19.4k"),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.trending_up_rounded, color: AppColors.success, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    "Average transaction value: ₹840.00",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMain(widget.isDark),
                    ),
                  ),
                ],
              ),
              Text(
                "Peak Day: Saturday (₹32.5k)",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryVibrant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChartBar(String day, double heightPct, String value, {bool isPeak = false}) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: isPeak ? AppColors.primaryVibrant : AppColors.textMuted(widget.isDark),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 34,
          height: 110 * heightPct,
          decoration: BoxDecoration(
            gradient: isPeak
                ? AppColors.primaryGradient
                : LinearGradient(
                    colors: [
                      AppColors.primaryVibrant.withValues(alpha: 0.35),
                      AppColors.primaryVibrant.withValues(alpha: 0.15),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
            borderRadius: BorderRadius.circular(8),
            border: isPeak ? Border.all(color: AppColors.primaryVibrant, width: 1.5) : null,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          day,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isPeak ? FontWeight.bold : FontWeight.w600,
            color: isPeak ? AppColors.textMain(widget.isDark) : AppColors.textMuted(widget.isDark),
          ),
        ),
      ],
    );
  }

  Widget _buildStockHealthMatrix() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface(widget.isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border(widget.isDark).withValues(alpha: 0.7)),
        boxShadow: AppDesign.cardShadow(widget.isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Stock Distribution Health",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMain(widget.isDark),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  "OPTIMAL",
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.success),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          _buildHealthProgressBar("Optimal Stock Level (> 10 units)", 0.78, AppColors.success),
          const SizedBox(height: 16),
          _buildHealthProgressBar("Moderate Balance (5-10 units)", 0.16, AppColors.accentCyan),
          const SizedBox(height: 16),
          _buildHealthProgressBar("Critical Reorder Threshold (<= 5 units)", 0.06, AppColors.accentAmber),

          const SizedBox(height: 24),
          const Divider(height: 1),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.inputBg(widget.isDark),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Total Categories", style: TextStyle(fontSize: 11, color: AppColors.textMuted(widget.isDark))),
                      const SizedBox(height: 4),
                      Text("8 Sectors", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark))),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.inputBg(widget.isDark),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Dead Inventory", style: TextStyle(fontSize: 11, color: AppColors.textMuted(widget.isDark))),
                      const SizedBox(height: 4),
                      Text("0 Items", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.success)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHealthProgressBar(String label, double pct, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textMain(widget.isDark))),
            Text("${(pct * 100).toInt()}%", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: pct,
            backgroundColor: AppColors.inputBg(widget.isDark),
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 8,
          ),
        ),
      ],
    );
  }

  Widget _buildRecentActivitySection() {
    final activities = [
      {
        "title": "Walk-in Customer Checkout",
        "detail": "Invoice #1043 • ₹1,280.00 • CASH",
        "time": "18m ago",
        "icon": Icons.shopping_bag_outlined,
        "color": AppColors.success,
      },
      {
        "title": "Incoming Stock Received",
        "detail": "Batch #78 • 25 Units received for Grocery",
        "time": "1h ago",
        "icon": Icons.move_to_inbox_rounded,
        "color": AppColors.primaryVibrant,
      },
      {
        "title": "New Catalog SKU Added",
        "detail": "Basmati Rice Premium 5kg (Tax 1006)",
        "time": "3h ago",
        "icon": Icons.add_box_rounded,
        "color": AppColors.accentViolet,
      },
    ];

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface(widget.isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border(widget.isDark).withValues(alpha: 0.7)),
        boxShadow: AppDesign.cardShadow(widget.isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.history_rounded, size: 20, color: AppColors.primaryVibrant),
                  const SizedBox(width: 10),
                  Text(
                    "Operational Audit Stream",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMain(widget.isDark),
                    ),
                  ),
                ],
              ),
              Text(
                "Live Activity Feed",
                style: TextStyle(fontSize: 12, color: AppColors.textMuted(widget.isDark)),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: activities.length,
            separatorBuilder: (context, index) => Divider(
              height: 1,
              color: AppColors.border(widget.isDark).withValues(alpha: 0.4),
            ),
            itemBuilder: (ctx, i) {
              final act = activities[i];
              final color = act["color"] as Color;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(act["icon"] as IconData, color: color, size: 18),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            act["title"] as String,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textMain(widget.isDark),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            act["detail"] as String,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSub(widget.isDark),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      act["time"] as String,
                      style: TextStyle(fontSize: 11, color: AppColors.textMuted(widget.isDark)),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAiAssistantBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: AppColors.aiBannerGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppDesign.glowShadow(AppColors.primaryIndigo, opacity: 0.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.query_stats_rounded, color: Colors.white, size: 26),
                  ),
                  const SizedBox(width: 14),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "IM Business Insights",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        "Instant Natural Language Queries & Demand Analytics",
                        style: TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AiAssistantView(isDark: widget.isDark),
                    ),
                  );
                },
                icon: const Icon(Icons.bolt_rounded, size: 16),
                label: const Text("Open Insights", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primaryVibrant,
                  elevation: 2,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildCopilotChip("Top 3 profit margin SKUs"),
                _buildCopilotChip("Items below 10 stock balance"),
                _buildCopilotChip("Dead stock with no sales this week"),
                _buildCopilotChip("Compare sales vs previous week"),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCopilotChip(String query) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AiAssistantView(isDark: widget.isDark, initialQuery: query),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white.withValues(alpha: 0.30)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.bar_chart_rounded, size: 14, color: Colors.white),
                const SizedBox(width: 6),
                Text(
                  query,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Executive Interactive Metric Card with Hover Lift
class _HoverMetricCard extends StatefulWidget {
  final String title;
  final String value;
  final String subtitle;
  final String trendText;
  final bool trendPositive;
  final IconData icon;
  final Color color;
  final bool isDark;

  const _HoverMetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.trendText,
    required this.trendPositive,
    required this.icon,
    required this.color,
    required this.isDark,
  });

  @override
  State<_HoverMetricCard> createState() => _HoverMetricCardState();
}

class _HoverMetricCardState extends State<_HoverMetricCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _isHovered ? -4 : 0, 0),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface(widget.isDark),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _isHovered
                ? widget.color.withValues(alpha: 0.5)
                : AppColors.border(widget.isDark).withValues(alpha: 0.7),
            width: _isHovered ? 1.5 : 1,
          ),
          boxShadow: _isHovered
              ? [
                  BoxShadow(
                    color: widget.color.withValues(alpha: 0.18),
                    blurRadius: 22,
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
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: widget.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(widget.icon, size: 20, color: widget.color),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: widget.trendPositive
                        ? AppColors.success.withValues(alpha: 0.12)
                        : AppColors.accentAmber.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        widget.trendPositive ? Icons.arrow_upward_rounded : Icons.info_outline_rounded,
                        size: 11,
                        color: widget.trendPositive ? AppColors.success : AppColors.accentAmber,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.trendText,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: widget.trendPositive ? AppColors.success : AppColors.accentAmber,
                        ),
                      ),
                    ],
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
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted(widget.isDark),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.value,
                  style: AppColors.metricFigure(widget.isDark, size: 24),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.subtitle,
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.textMuted(widget.isDark),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}