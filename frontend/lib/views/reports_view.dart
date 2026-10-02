import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../core/feedback_utils.dart';
import '../core/theme.dart';

class ReportsView extends StatefulWidget {
  final List<dynamic> products;
  final bool isDark;

  const ReportsView({
    super.key,
    required this.products,
    required this.isDark,
  });

  @override
  State<ReportsView> createState() => _ReportsViewState();
}

class _ReportsViewState extends State<ReportsView> {
  String _selectedTab = 'low_stock'; // 'low_stock', 'high_value', 'depleted', 'all'
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final isMobile = MediaQuery.of(context).size.width < 900;

    // Financial Metrics Calculation
    double totalCostCapital = 0.0;
    double totalTurnoverPotential = 0.0;
    int totalUnits = 0;
    int criticalCount = 0;
    double criticalLostRevenue = 0.0;
    int highValueCount = 0;
    double highValueCapital = 0.0;

    final Map<String, double> categoryValuations = {};

    for (var item in widget.products) {
      final qty = int.tryParse(item['total_quantity']?.toString() ?? '') ??
          int.tryParse(item['quantity']?.toString() ?? '') ?? 0;
      final cost = double.tryParse(item['cost']?.toString() ?? '') ?? 0.0;
      final mrp = double.tryParse(item['mrp']?.toString() ?? '') ?? 0.0;
      final cat = item['category_id']?.toString() ?? 'General';

      totalUnits += qty;
      totalCostCapital += (qty * cost);
      totalTurnoverPotential += (qty * mrp);

      categoryValuations[cat] = (categoryValuations[cat] ?? 0.0) + (qty * mrp);

      if (qty <= 5) {
        criticalCount++;
        criticalLostRevenue += (qty * mrp);
      }
      if (mrp >= 1000.0) {
        highValueCount++;
        highValueCapital += (qty * cost);
      }
    }

    final grossMargin = totalTurnoverPotential - totalCostCapital;
    final marginRate = totalTurnoverPotential > 0 ? (grossMargin / totalTurnoverPotential) * 100 : 0.0;

    // Filter Items by active Tab & search query
    List<dynamic> filteredItems = widget.products.where((item) {
      final qty = int.tryParse(item['total_quantity']?.toString() ?? '') ??
          int.tryParse(item['quantity']?.toString() ?? '') ?? 0;
      final mrp = double.tryParse(item['mrp']?.toString() ?? '') ?? 0.0;
      final name = (item['product_name'] ?? '').toString().toLowerCase();
      final sku = (item['sku'] ?? '').toString().toLowerCase();

      final matchesSearch = _searchQuery.isEmpty ||
          name.contains(_searchQuery.toLowerCase()) ||
          sku.contains(_searchQuery.toLowerCase());

      if (!matchesSearch) return false;

      switch (_selectedTab) {
        case 'low_stock':
          return qty > 0 && qty <= 5;
        case 'high_value':
          return mrp >= 1000.0;
        case 'depleted':
          return qty <= 0;
        case 'all':
        default:
          return true;
      }
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primary(isDark).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(Icons.analytics_rounded, color: AppColors.primary(isDark), size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            "Valuation & Financial Reports",
                            style: AppColors.h1(isDark).copyWith(fontSize: isMobile ? 20 : 26),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Executive portfolio auditing, stock turnover projections, and margin analysis.",
                      style: AppColors.muted(isDark),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  AppFeedback.showSuccess(context, "Exporting report as CSV spreadsheet...");
                },
                icon: const Icon(Icons.file_download_outlined, size: 18),
                label: const Text("Export CSV"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary(isDark),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ],
          ).animate().fadeIn(duration: 350.ms).slideY(begin: -0.05, end: 0),

          const SizedBox(height: 24),

          // 4 Executive Financial Metrics
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _metricTile(
                title: "Capital Tied Up",
                value: "₹${totalCostCapital.toStringAsFixed(0)}",
                subtitle: "$totalUnits units in inventory",
                icon: Icons.account_balance_wallet_rounded,
                color: AppColors.indigo500,
                isDark: isDark,
                width: isMobile ? double.infinity : 220,
              ),
              _metricTile(
                title: "Turnover Potential",
                value: "₹${totalTurnoverPotential.toStringAsFixed(0)}",
                subtitle: "At full catalog MRP",
                icon: Icons.trending_up_rounded,
                color: AppColors.emerald500,
                isDark: isDark,
                width: isMobile ? double.infinity : 220,
              ),
              _metricTile(
                title: "Gross Margin",
                value: "₹${grossMargin.toStringAsFixed(0)}",
                subtitle: "${marginRate.toStringAsFixed(1)}% profit spread",
                icon: Icons.pie_chart_outline_rounded,
                color: const Color(0xFF0EA5E9),
                isDark: isDark,
                width: isMobile ? double.infinity : 220,
              ),
              _metricTile(
                title: "Reorder Exposure",
                value: "$criticalCount SKUs",
                subtitle: "₹${criticalLostRevenue.toStringAsFixed(0)} risk capital",
                icon: Icons.warning_amber_rounded,
                color: AppColors.rose500,
                isDark: isDark,
                width: isMobile ? double.infinity : 220,
              ),
            ],
          ).animate().fadeIn(duration: 400.ms, delay: 100.ms),

          const SizedBox(height: 28),

          // Main Intelligence Data View Card
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface(isDark),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border(isDark)),
              boxShadow: AppDesign.cardShadow(isDark),
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Filter Tabs + Search
                Row(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _tabPill("low_stock", "Critical Low Stock ($criticalCount)", Icons.warning_amber_rounded, AppColors.rose500, isDark),
                            const SizedBox(width: 8),
                            _tabPill("high_value", "High Value Assets ($highValueCount • ₹${highValueCapital.toStringAsFixed(0)})", Icons.diamond_rounded, AppColors.emerald500, isDark),
                            const SizedBox(width: 8),
                            _tabPill("depleted", "Stock-Outs", Icons.remove_circle_outline_rounded, AppColors.amber500, isDark),
                            const SizedBox(width: 8),
                            _tabPill("all", "All Catalog (${widget.products.length})", Icons.list_alt_rounded, AppColors.primary(isDark), isDark),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Search Filter Bar
                TextField(
                  controller: _searchCtrl,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  style: TextStyle(color: AppColors.textMain(isDark), fontSize: 13),
                  decoration: InputDecoration(
                    hintText: "Filter report items by SKU, product name...",
                    prefixIcon: Icon(Icons.search_rounded, size: 20, color: AppColors.textMuted(isDark)),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
                const SizedBox(height: 20),

                // Table or Empty State
                if (filteredItems.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(40.0),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.inventory_rounded, size: 48, color: AppColors.textMuted(isDark).withValues(alpha: 0.4)),
                          const SizedBox(height: 12),
                          Text(
                            "No inventory records matching current filter",
                            style: TextStyle(color: AppColors.textMuted(isDark), fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  isMobile
                      ? _buildMobileReportList(filteredItems, isDark)
                      : _buildDesktopReportTable(filteredItems, isDark),
              ],
            ),
          ).animate().fadeIn(duration: 400.ms, delay: 200.ms),
        ],
      ),
    );
  }

  Widget _tabPill(String key, String label, IconData icon, Color color, bool isDark) {
    final isSelected = _selectedTab == key;
    return InkWell(
      onTap: () => setState(() => _selectedTab = key),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.14) : (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : AppColors.border(isDark),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: isSelected ? color : AppColors.textMuted(isDark)),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? color : AppColors.textMain(isDark),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricTile({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required bool isDark,
    required double width,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border(isDark)),
        boxShadow: AppDesign.cardShadow(isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted(isDark),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: color),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppColors.textMain(isDark),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted(isDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopReportTable(List<dynamic> items, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border(isDark)),
      ),
      clipBehavior: Clip.antiAlias,
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(
          isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        ),
        headingTextStyle: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: AppColors.textMuted(isDark),
          letterSpacing: 0.5,
        ),
        horizontalMargin: 20,
        columnSpacing: 24,
        columns: const [
          DataColumn(label: Text("PRODUCT")),
          DataColumn(label: Text("SKU")),
          DataColumn(label: Text("STOCK LEVEL")),
          DataColumn(label: Text("UNIT COST")),
          DataColumn(label: Text("UNIT MRP")),
          DataColumn(label: Text("VALUATION (MRP)")),
          DataColumn(label: Text("STATUS")),
        ],
        rows: items.take(25).map((p) {
          final qty = int.tryParse(p['total_quantity']?.toString() ?? '') ??
              int.tryParse(p['quantity']?.toString() ?? '') ?? 0;
          final cost = double.tryParse(p['cost']?.toString() ?? '') ?? 0.0;
          final mrp = double.tryParse(p['mrp']?.toString() ?? '') ?? 0.0;
          final valuation = qty * mrp;

          Color badgeBg;
          Color badgeFg;
          String badgeText;

          if (qty <= 0) {
            badgeBg = AppColors.rose500.withValues(alpha: 0.12);
            badgeFg = AppColors.rose500;
            badgeText = "Out of Stock";
          } else if (qty <= 5) {
            badgeBg = AppColors.amber500.withValues(alpha: 0.12);
            badgeFg = AppColors.amber500;
            badgeText = "Critical ($qty)";
          } else {
            badgeBg = AppColors.emerald500.withValues(alpha: 0.12);
            badgeFg = AppColors.emerald500;
            badgeText = "Healthy ($qty)";
          }

          return DataRow(
            cells: [
              DataCell(
                Text(
                  p['product_name'] ?? 'Product',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.textMain(isDark),
                  ),
                ),
              ),
              DataCell(
                Text(
                  p['sku'] ?? 'N/A',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              DataCell(
                Text(
                  "$qty units",
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMain(isDark),
                  ),
                ),
              ),
              DataCell(Text("₹${cost.toStringAsFixed(2)}", style: TextStyle(color: AppColors.textMuted(isDark)))),
              DataCell(Text("₹${mrp.toStringAsFixed(2)}", style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textMain(isDark)))),
              DataCell(
                Text(
                  "₹${valuation.toStringAsFixed(2)}",
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary(isDark),
                  ),
                ),
              ),
              DataCell(
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: badgeFg,
                    ),
                  ),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMobileReportList(List<dynamic> items, bool isDark) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length > 20 ? 20 : items.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final p = items[index];
        final qty = int.tryParse(p['total_quantity']?.toString() ?? '') ??
            int.tryParse(p['quantity']?.toString() ?? '') ?? 0;
        final mrp = double.tryParse(p['mrp']?.toString() ?? '') ?? 0.0;
        final valuation = qty * mrp;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border(isDark)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p['product_name'] ?? 'Product',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textMain(isDark)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "SKU: ${p['sku'] ?? 'N/A'} • MRP: ₹${mrp.toStringAsFixed(2)}",
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted(isDark)),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    "₹${valuation.toStringAsFixed(0)}",
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.primary(isDark)),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: qty <= 5 ? AppColors.rose500.withValues(alpha: 0.14) : AppColors.emerald500.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      "$qty in stock",
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: qty <= 5 ? AppColors.rose500 : AppColors.emerald500,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}