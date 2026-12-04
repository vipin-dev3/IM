import 'dart:convert' as convert;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/csv_helper.dart';
import '../../../core/utils/feedback_utils.dart';
import '../../../core/utils/file_export.dart';
import '../services/analytics_service.dart';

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
  final _analyticsService = AnalyticsService();

  String _sectionMode = 'valuation'; // 'valuation' | 'gst_summary' | 'audit_logs'
  String _selectedTab = 'low_stock'; // 'low_stock', 'high_value', 'depleted', 'all'
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  List<Map<String, dynamic>> _gstSummary = [];
  List<Map<String, dynamic>> _auditLogs = [];
  bool _isAnalyticsLoading = false;

  @override
  void initState() {
    super.initState();
    _loadComplianceData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadComplianceData() async {
    setState(() => _isAnalyticsLoading = true);
    try {
      final results = await Future.wait([
        _analyticsService.getGstSummary(),
        _analyticsService.getAuditLogs(),
      ]);
      if (mounted) {
        setState(() {
          _gstSummary = results[0];
          _auditLogs = results[1];
          _isAnalyticsLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isAnalyticsLoading = false);
    }
  }

  Future<void> _exportCsv() async {
    String csvText;
    String fileName;

    if (_sectionMode == 'gst_summary') {
      csvText = CsvHelper.toCsv(
        ['HSN Code', 'GST Rate (%)', 'Invoices', 'Qty', 'Taxable Value', 'CGST', 'SGST', 'Total Tax', 'Gross Total'],
        _gstSummary.map((r) => [
          r['hsn_code'],
          r['gst_rate'],
          r['invoice_count'],
          r['total_qty'],
          (double.tryParse(r['taxable_value']?.toString() ?? '') ?? 0).toStringAsFixed(2),
          (double.tryParse(r['cgst']?.toString() ?? '') ?? 0).toStringAsFixed(2),
          (double.tryParse(r['sgst']?.toString() ?? '') ?? 0).toStringAsFixed(2),
          (double.tryParse(r['total_tax']?.toString() ?? '') ?? 0).toStringAsFixed(2),
          (double.tryParse(r['gross_total']?.toString() ?? '') ?? 0).toStringAsFixed(2),
        ]).toList(),
      );
      fileName = 'gstr1-tax-summary.csv';
    } else if (_sectionMode == 'audit_logs') {
      csvText = CsvHelper.toCsv(
        ['Timestamp', 'Actor', 'Role', 'Action', 'Entity Type', 'Entity ID', 'Details'],
        _auditLogs.map((l) => [
          l['created_at'],
          l['actor_email'],
          l['actor_role'],
          l['action'],
          l['entity_type'],
          l['entity_id'],
          l['details'],
        ]).toList(),
      );
      fileName = 'erp-audit-log.csv';
    } else {
      csvText = CsvHelper.toCsv(
        ['Product Code', 'Product Name', 'Brand', 'Category', 'SKU', 'HSN', 'Qty', 'Cost', 'MRP', 'Valuation'],
        widget.products.map((p) {
          final qty = int.tryParse(p['total_quantity']?.toString() ?? '') ?? 0;
          final mrp = double.tryParse(p['mrp']?.toString() ?? '') ?? 0.0;
          return [
            p['product_code'],
            p['product_name'],
            p['brand'],
            p['category_id'],
            p['sku'],
            p['hsn_code'],
            qty,
            p['cost'],
            mrp,
            (qty * mrp).toStringAsFixed(2),
          ];
        }).toList(),
      );
      fileName = 'inventory-valuation-report.csv';
    }

    final path = await downloadExportFile(
      fileName: fileName,
      bytes: convert.utf8.encode(csvText),
      mimeType: 'text/csv',
    );
    if (mounted) {
      AppFeedback.showSuccess(context, 'Exported report to $path');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final isMobile = MediaQuery.of(context).size.width < 900;

    double totalCostCapital = 0.0;
    double totalTurnoverPotential = 0.0;
    int totalUnits = 0;
    int criticalCount = 0;
    double criticalLostRevenue = 0.0;
    int highValueCount = 0;
    double highValueCapital = 0.0;

    for (var item in widget.products) {
      final qty = int.tryParse(item['total_quantity']?.toString() ?? '') ??
          int.tryParse(item['quantity']?.toString() ?? '') ?? 0;
      final cost = double.tryParse(item['cost']?.toString() ?? '') ?? 0.0;
      final mrp = double.tryParse(item['mrp']?.toString() ?? '') ?? 0.0;

      totalUnits += qty;
      totalCostCapital += (qty * cost);
      totalTurnoverPotential += (qty * mrp);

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
                            "Reports & Tax Audit Log",
                            style: AppColors.h1(isDark).copyWith(fontSize: isMobile ? 20 : 26),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Portfolio valuation, monthly tax code breakdown, and operational audit trail.",
                      style: AppColors.muted(isDark),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: _exportCsv,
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

          const SizedBox(height: 20),

          // Primary Section Mode Switcher
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _modeButton('valuation', 'Portfolio Valuation', Icons.pie_chart_rounded, isDark),
                const SizedBox(width: 10),
                _modeButton('gst_summary', 'Monthly Tax Summary (${_gstSummary.length})', Icons.account_balance_rounded, isDark),
                const SizedBox(width: 10),
                _modeButton('audit_logs', 'Activity Audit Log (${_auditLogs.length})', Icons.security_rounded, isDark),
              ],
            ),
          ),

          const SizedBox(height: 24),

          if (_sectionMode == 'valuation') ...[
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
            ),
            const SizedBox(height: 28),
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
                  SingleChildScrollView(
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
                  const SizedBox(height: 20),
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
                  if (filteredItems.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(40.0),
                      child: Center(
                        child: Text(
                          "No inventory records matching current filter",
                          style: TextStyle(color: AppColors.textMuted(isDark), fontWeight: FontWeight.w600),
                        ),
                      ),
                    )
                  else
                    isMobile
                        ? _buildMobileReportList(filteredItems, isDark)
                        : _buildDesktopReportTable(filteredItems, isDark),
                ],
              ),
            ),
          ] else if (_sectionMode == 'gst_summary') ...[
            _buildGstSummarySection(isDark),
          ] else ...[
            _buildAuditLogsSection(isDark),
          ],
        ],
      ),
    );
  }

  Widget _modeButton(String key, String label, IconData icon, bool isDark) {
    final active = _sectionMode == key;
    return InkWell(
      onTap: () {
        setState(() => _sectionMode = key);
        _loadComplianceData();
      },
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(
          color: active ? AppColors.primaryVibrant : AppColors.surface(isDark),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? AppColors.primaryVibrant : AppColors.border(isDark)),
          boxShadow: active ? AppDesign.glowShadow(AppColors.primaryVibrant, opacity: 0.25) : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: active ? Colors.white : AppColors.textMuted(isDark)),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : AppColors.textMain(isDark),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGstSummarySection(bool isDark) {
    if (_isAnalyticsLoading) {
      return const Center(child: Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator()));
    }

    final totalTaxable = _gstSummary.fold<double>(0.0, (s, r) => s + (double.tryParse(r['taxable_value']?.toString() ?? '') ?? 0));
    final totalTax = _gstSummary.fold<double>(0.0, (s, r) => s + (double.tryParse(r['total_tax']?.toString() ?? '') ?? 0));

    return Container(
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Category & Tax Code Summary', style: AppColors.h2(isDark)),
                  const SizedBox(height: 4),
                  Text(
                    'Taxable Value: ₹${totalTaxable.toStringAsFixed(2)} • Total CGST+SGST Liability: ₹${totalTax.toStringAsFixed(2)}',
                    style: AppColors.muted(isDark),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (_gstSummary.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Center(child: Text('No GST sales transactions recorded yet.', style: AppColors.muted(isDark))),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9)),
                headingTextStyle: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: isDark ? AppColors.darkTextMain : AppColors.slate700,
                  letterSpacing: 0.4,
                ),
                dataTextStyle: TextStyle(
                  fontSize: 13,
                  color: AppColors.textMain(isDark),
                ),
                columns: const [
                  DataColumn(label: Text('TAX CODE')),
                  DataColumn(label: Text('GST %')),
                  DataColumn(label: Text('QTY SOLD')),
                  DataColumn(label: Text('TAXABLE VALUE')),
                  DataColumn(label: Text('CGST (50%)')),
                  DataColumn(label: Text('SGST (50%)')),
                  DataColumn(label: Text('TOTAL TAX')),
                  DataColumn(label: Text('GROSS VALUE')),
                ],
                rows: _gstSummary.map((r) {
                  return DataRow(cells: [
                    DataCell(Text(r['hsn_code']?.toString() ?? '0000', style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w800))),
                    DataCell(Text('${r['gst_rate']}%', style: const TextStyle(fontWeight: FontWeight.w700))),
                    DataCell(Text('${r['total_qty']}')),
                    DataCell(Text('₹${(double.tryParse(r['taxable_value']?.toString() ?? '') ?? 0).toStringAsFixed(2)}')),
                    DataCell(Text('₹${(double.tryParse(r['cgst']?.toString() ?? '') ?? 0).toStringAsFixed(2)}')),
                    DataCell(Text('₹${(double.tryParse(r['sgst']?.toString() ?? '') ?? 0).toStringAsFixed(2)}')),
                    DataCell(Text('₹${(double.tryParse(r['total_tax']?.toString() ?? '') ?? 0).toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.amber500))),
                    DataCell(Text('₹${(double.tryParse(r['gross_total']?.toString() ?? '') ?? 0).toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.emerald500))),
                  ]);
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAuditLogsSection(bool isDark) {
    if (_isAnalyticsLoading) {
      return const Center(child: Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator()));
    }

    return Container(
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
          Text('System Security & Activity Audit Trail', style: AppColors.h2(isDark)),
          const SizedBox(height: 4),
          Text('Immutable log of inventory adjustments, Billing Desk checkouts, Purchase Order receipts, and store updates.', style: AppColors.muted(isDark)),
          const SizedBox(height: 20),
          if (_auditLogs.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Center(child: Text('No audit events captured yet.', style: AppColors.muted(isDark))),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _auditLogs.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, idx) {
                final log = _auditLogs[idx];
                final action = log['action']?.toString() ?? 'ACTION';
                final Color badgeColor = action.contains('DELETE')
                    ? AppColors.rose500
                    : action.contains('POS') || action.contains('RECEIVE')
                        ? AppColors.emerald500
                        : AppColors.indigo500;

                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.history_toggle_off_rounded, color: badgeColor, size: 18),
                  ),
                  title: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(action, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: badgeColor)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          log['details']?.toString() ?? '',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textMain(isDark)),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Actor: ${log['actor_email'] ?? 'system'} (${log['actor_role'] ?? 'owner'}) • Ref: ${log['entity_id'] ?? '-'}',
                      style: TextStyle(fontSize: 11, color: AppColors.textMuted(isDark)),
                    ),
                  ),
                );
              },
            ),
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
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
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
                DataCell(Text(p['product_name'] ?? 'Product', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textMain(isDark)))),
                DataCell(Text(p['sku'] ?? 'N/A', style: const TextStyle(fontFamily: 'monospace', fontSize: 12, fontWeight: FontWeight.w600))),
                DataCell(Text("$qty units", style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMain(isDark)))),
                DataCell(Text("₹${cost.toStringAsFixed(2)}", style: TextStyle(color: AppColors.textMuted(isDark)))),
                DataCell(Text("₹${mrp.toStringAsFixed(2)}", style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textMain(isDark)))),
                DataCell(Text("₹${valuation.toStringAsFixed(2)}", style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary(isDark)))),
                DataCell(
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(12)),
                    child: Text(badgeText, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: badgeFg)),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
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
                    Text(p['product_name'] ?? 'Product', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textMain(isDark))),
                    const SizedBox(height: 4),
                    Text("SKU: ${p['sku'] ?? 'N/A'} • MRP: ₹${mrp.toStringAsFixed(2)}", style: TextStyle(fontSize: 12, color: AppColors.textMuted(isDark))),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text("₹${valuation.toStringAsFixed(0)}", style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.primary(isDark))),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: qty <= 5 ? AppColors.rose500.withValues(alpha: 0.14) : AppColors.emerald500.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      "$qty in stock",
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: qty <= 5 ? AppColors.rose500 : AppColors.emerald500),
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
