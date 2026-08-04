import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert' as convert;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/theme.dart';
import '../core/config.dart';
import 'ai_assistant_view.dart';

class DashboardView extends StatefulWidget {
  final bool isDark;
  final List<dynamic> products;
  final VoidCallback onRefresh;

  const DashboardView({
    super.key, 
    required this.isDark, 
    required this.products,
    required this.onRefresh,
  });

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  int _totalProducts = 0;
  int _totalStock = 0;
  int _lowStockAlerts = 0;

  @override
  void initState() {
    super.initState();
    _calculateStats();
  }

  @override
  void didUpdateWidget(DashboardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.products != widget.products) {
      _calculateStats();
    }
  }

  void _calculateStats() {
    int stockSum = 0;
    int lowStockCount = 0;

    for (var p in widget.products) {
      int qty = int.tryParse(p['total_quantity']?.toString() ?? '') 
             ?? int.tryParse(p['quantity']?.toString() ?? '') 
             ?? 0;
      stockSum += qty;
      if (qty <= 5) lowStockCount++;
    }

    setState(() {
      _totalProducts = widget.products.length;
      _totalStock = stockSum;
      _lowStockAlerts = lowStockCount;
    });
  }

  @override
  Widget build(BuildContext context) {
    bool isMobile = MediaQuery.of(context).size.width < 800;

    return RefreshIndicator(
      onRefresh: () async => widget.onRefresh(),
      color: Theme.of(context).colorScheme.primary,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("System Overview", style: Theme.of(context).textTheme.headlineLarge),
                if (!isMobile)
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                      foregroundColor: Theme.of(context).colorScheme.primary,
                    ),
                    icon: const Icon(Icons.sync_rounded), 
                    onPressed: widget.onRefresh, 
                    tooltip: "Refresh Data"
                  ),
              ],
            ),
            const SizedBox(height: 24),

            // AI Assistant Banner
            _buildAiAssistantBanner(),

            const SizedBox(height: 24),
            LayoutBuilder(
              builder: (context, constraints) {
                int crossAxisCount = 1;
                if (constraints.maxWidth > 1200) {
                  crossAxisCount = 3;
                } else if (constraints.maxWidth > 700) {
                  crossAxisCount = 2;
                }

                return GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: isMobile ? 2.5 : 2.0,
                  children: [
                    _buildStatCard("Total Master Products", _totalProducts.toString(), Icons.inventory_2, Colors.blue),
                    _buildStatCard("Total Physical Stock", _totalStock.toString(), Icons.layers, Colors.green),
                    _buildStatCard("Low Stock Alerts", _lowStockAlerts.toString(), Icons.warning_amber_rounded, Colors.orange),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAiAssistantBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Theme.of(context).colorScheme.primary, Theme.of(context).colorScheme.primary.withBlue(255)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset('assets/images/ai_logo.png', width: 32, height: 32),
              const SizedBox(width: 12),
              const Text(
                "Ask ERP Assistant",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            "Query your sales and inventory data using natural language.",
            style: TextStyle(color: Colors.white70, fontSize: 14),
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
            icon: Icon(Icons.chat_bubble_outline_rounded, color: Theme.of(context).colorScheme.primary),
            label: const Text("Start Chatting"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Theme.of(context).colorScheme.primary,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface(widget.isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border(widget.isDark).withOpacity(0.5)),
        boxShadow: AppDesign.softShadow,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 32, color: color),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, 
                  style: TextStyle(color: AppColors.textMuted(widget.isDark), fontSize: 12, fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(value, 
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.textMain(widget.isDark), letterSpacing: -0.5)
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
} // End of class