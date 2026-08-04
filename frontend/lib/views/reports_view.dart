import 'package:flutter/material.dart';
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

    // NEW: Calculate financial risk of low stock (Lost Revenue Potential based on MRP)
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

    // NEW: Calculate tied-up capital in high value items (Based on Cost Price)
    double highValueCapital = highValue.fold(0.0, (sum, item) {
      int qty = int.tryParse(item['total_quantity']?.toString() ?? '') ?? int.tryParse(item['quantity']?.toString() ?? '') ?? 0;
      double cost = double.tryParse(item['cost']?.toString() ?? '') ?? 0.0;
      return sum + (qty * cost);
    });

    bool isMobile = MediaQuery.of(context).size.width < 900;

    List<Widget> cards = [
      _buildReportCard(
        context,
        title: "Critical Low Stock", 
        subtitle: "Remaining Value: ₹${lowStockPotentialRevenue.toStringAsFixed(2)}",
        icon: Icons.warning_amber_rounded, 
        color: Colors.red, 
        items: lowStock, 
        isMobile: isMobile
      ),
      if (isMobile) const SizedBox(height: 24) else const SizedBox(width: 24),
      _buildReportCard(
        context,
        title: "High Value Assets", 
        subtitle: "Tied-Up Capital: ₹${highValueCapital.toStringAsFixed(2)}",
        icon: Icons.diamond_rounded, 
        color: Colors.green, 
        items: highValue, 
        isMobile: isMobile
      ),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Insights & Reports", style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -1)),
          const SizedBox(height: 32),
          isMobile 
            ? Column(children: cards) 
            : Row(crossAxisAlignment: CrossAxisAlignment.start, children: cards.map((c) => c is SizedBox ? c : Expanded(child: c)).toList()),
        ],
      ),
    );
  }

  // UPDATED: Added subtitle for financial aggregation display
  Widget _buildReportCard(BuildContext context, {required String title, required String subtitle, required IconData icon, required MaterialColor color, required List<dynamic> items, required bool isMobile}) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border(isDark).withOpacity(0.5)),
        boxShadow: AppDesign.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12), 
                  decoration: BoxDecoration(color: color.withOpacity(isDark ? 0.2 : 0.1), borderRadius: BorderRadius.circular(12)), 
                  child: Icon(icon, color: color, size: 28)
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(subtitle, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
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
    );
  }

  Widget _buildResponsiveList(List<dynamic> items, bool isMobile) {
    if (items.isEmpty) {
      return Padding(padding: const EdgeInsets.all(32.0), child: Center(child: Text("All clear. No items match this condition.", style: TextStyle(color: AppColors.textMuted(isDark)))));
    }

    // Elegant Mobile Card Layout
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
            contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            title: Text(product['product_name'] ?? '-', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textMain(isDark))),
            subtitle: Text("MRP: ₹${product['mrp'] ?? '0'}", style: TextStyle(color: AppColors.textMuted(isDark))),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: qty <= 5 ? Colors.red.withOpacity(0.1) : Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
              child: Text("$qty in stock", style: TextStyle(fontWeight: FontWeight.bold, color: qty <= 5 ? Colors.red : Colors.green)),
            ),
          );
        },
      );
    }

    // Elegant Desktop Table Layout
    return SizedBox(
      width: double.infinity,
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(AppColors.inputBg(isDark)),
        columns: [
          DataColumn(label: Text('Product Name', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textMuted(isDark)))),
          DataColumn(label: Text('Stock', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textMuted(isDark)))),
          DataColumn(label: Text('MRP', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textMuted(isDark)))),
        ],
        rows: items.take(10).map((product) {
          int qty = int.tryParse(product['total_quantity']?.toString() ?? '') ?? int.tryParse(product['quantity']?.toString() ?? '') ?? 0;
          return DataRow(cells: [
            DataCell(Text(product['product_name'] ?? '-', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textMain(isDark)))),
            DataCell(Text(qty.toString(), style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textMain(isDark)))),
            DataCell(Text("₹${product['mrp'] ?? '0'}", style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textMain(isDark)))),
          ]);
        }).toList(),
      ),
    );
  }
}