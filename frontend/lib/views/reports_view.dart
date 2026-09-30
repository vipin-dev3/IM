import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../core/theme.dart';

class ReportsView extends StatelessWidget {
  final List<dynamic> products;
  final bool isDark;
  const ReportsView({super.key, required this.products, required this.isDark});

  @override
  Widget build(BuildContext context) {
    // --- 1. LOW STOCK ANALYSIS ---
    final lowStock = products.where((item) {
      int qty = int.tryParse(item['total_quantity']?.toString() ?? '') ?? int.tryParse(item['quantity']?.toString() ?? '') ?? 0;
      return qty <= 5;
    }).toList();

    // Financial risk of low stock (Lost Revenue Potential based on MRP)
    double lowStockPotentialRevenue = lowStock.fold(0.0, (sum, item) {
      int qty = int.tryParse(item['total_quantity']?.toString() ?? '') ?? int.tryParse(item['quantity']?.toString() ?? '') ?? 0;
      double mrp = double.tryParse(item['mrp']?.toString() ?? '') ?? 0.0;
      return sum + (qty * mrp);
    });

    // --- 2. HIGH VALUE ASSET ANALYSIS ---
    final highValue = products.where((item) {
      double mrp = double.tryParse(item['mrp']?.toString() ?? '') ?? 0.0;
      return mrp >= 1000.0;
    }).toList();

    // Tied-up capital in high value items (Based on Cost Price)
    double highValueCapital = highValue.fold(0.0, (sum, item) {
      int qty = int.tryParse(item['total_quantity']?.toString() ?? '') ?? int.tryParse(item['quantity']?.toString() ?? '') ?? 0;
      double cost = double.tryParse(item['cost']?.toString() ?? '') ?? 0.0;
      return sum + (qty * cost);
    });

    bool isMobile = MediaQuery.of(context).size.width < 900;

    List<Widget> cards = [
      _buildReportCard(
        title: "Critical Low Stock", 
        subtitle: "Remaining Value: ₹${lowStockPotentialRevenue.toStringAsFixed(2)}",
        icon: Icons.warning_amber_rounded, 
        color: Colors.red, 
        items: lowStock, 
        isMobile: isMobile
      ),
      if (isMobile) const SizedBox(height: 24) else const SizedBox(width: 24),
      _buildReportCard(
        title: "High Value Assets", 
        subtitle: "Tied-Up Capital: ₹${highValueCapital.toStringAsFixed(2)}",
        icon: Icons.diamond_rounded, 
        color: Colors.green, 
        items: highValue, 
        isMobile: isMobile
      ),
    ];

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Insights & Reports", style: AppColors.h1(isDark)),
                  const SizedBox(height: 4),
                  Text("Financial valuation and stock movement auditing", style: TextStyle(color: AppColors.textMuted(isDark), fontSize: 13)),
                ],
              ),
            ],
          ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.1, end: 0),
          const SizedBox(height: 28),
          isMobile 
            ? Column(children: cards) 
            : Row(crossAxisAlignment: CrossAxisAlignment.start, children: cards.map((c) => c is SizedBox ? c : Expanded(child: c)).toList())
        ],
      ),
    );
  }

  Widget _buildReportCard({required String title, required String subtitle, required IconData icon, required MaterialColor color, required List<dynamic> items, required bool isMobile}) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border(isDark).withValues(alpha: 0.8)),
        boxShadow: AppDesign.cardShadow(isDark),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(22.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12), 
                  decoration: BoxDecoration(color: color.withValues(alpha: isDark ? 0.2 : 0.1), borderRadius: BorderRadius.circular(12)), 
                  child: Icon(icon, color: color, size: 26)
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textMain(isDark))),
                      const SizedBox(height: 4),
                      Text(subtitle, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textMuted(isDark))),
                    ],
                  )
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          _buildResponsiveList(items, isMobile),
        ],
      ),
    ).animate().fadeIn(duration: 500.ms, delay: 100.ms).slideY(begin: 0.05, end: 0);
  }

  Widget _buildResponsiveList(List<dynamic> items, bool isMobile) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(32.0), 
        child: Center(
          child: Text(
            "All clear. No catalog items trigger this condition.", 
            style: TextStyle(color: AppColors.textMuted(isDark), fontSize: 13),
          ),
        ),
      );
    }

    if (isMobile) {
      return ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length > 10 ? 10 : items.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final product = items[index];
          int qty = int.tryParse(product['total_quantity']?.toString() ?? '') ?? int.tryParse(product['quantity']?.toString() ?? '') ?? 0;
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            title: Text(product['product_name'] ?? '-', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textMain(isDark))),
            subtitle: Text("MRP: ₹${product['mrp'] ?? '0'}", style: TextStyle(color: AppColors.textMuted(isDark), fontSize: 12)),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: qty <= 5 ? Colors.red.withValues(alpha: 0.12) : Colors.green.withValues(alpha: 0.12), 
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                "$qty in stock", 
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: qty <= 5 ? Colors.redAccent : Colors.green),
              ),
            ),
          );
        },
      );
    }

    return SizedBox(
      width: double.infinity,
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(AppColors.inputBg(isDark)),
        columns: [
          DataColumn(label: Text('Product Name', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textMuted(isDark)))),
          DataColumn(label: Text('Stock Balance', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textMuted(isDark)))),
          DataColumn(label: Text('Unit MRP', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textMuted(isDark)))),
        ],
        rows: items.take(10).map((product) {
          int qty = int.tryParse(product['total_quantity']?.toString() ?? '') ?? int.tryParse(product['quantity']?.toString() ?? '') ?? 0;
          return DataRow(cells: [
            DataCell(Text(product['product_name'] ?? '-', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.textMain(isDark)))),
            DataCell(Text(qty.toString(), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textMain(isDark)))),
            DataCell(Text("₹${product['mrp'] ?? '0'}", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.primaryVibrant))),
          ]);
        }).toList(),
      ),
    );
  }
}