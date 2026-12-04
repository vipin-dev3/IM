import 'dart:convert' as convert;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../../../core/config/app_config.dart';
import '../../../core/demo/demo_store.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/barcode_label_dialog.dart';
import '../../../core/utils/csv_helper.dart';
import '../../../core/utils/feedback_utils.dart';
import '../../../core/utils/file_export.dart';

class ProductListView extends StatefulWidget {
  final List<dynamic> products;
  final bool isDark;
  final Function(String) onDelete;
  final Function(Map<String, dynamic>) onEdit;
  final VoidCallback? onRefresh;

  const ProductListView({
    super.key,
    required this.products,
    required this.isDark,
    required this.onDelete,
    required this.onEdit,
    this.onRefresh,
  });

  @override
  State<ProductListView> createState() => _ProductListViewState();
}

class _ProductListViewState extends State<ProductListView> {
  String _searchQuery = '';
  String _selectedStockFilter = 'All';
  final _storage = const FlutterSecureStorage();

  Future<void> _exportProductsCsv() async {
    final csv = CsvHelper.toCsv(
      ['product_name', 'brand', 'category_id', 'sub_category_id', 'hsn_code', 'uom', 'color', 'size', 'sku', 'cost', 'mrp', 'quantity'],
      widget.products.map((p) {
        final qty = int.tryParse(p['total_quantity']?.toString() ?? '') ?? int.tryParse(p['quantity']?.toString() ?? '') ?? 0;
        return [
          p['product_name'],
          p['brand'],
          p['category_id'],
          p['sub_category_id'],
          p['hsn_code'],
          p['uom'],
          p['color'],
          p['size'],
          p['sku'],
          p['cost'],
          p['mrp'],
          qty,
        ];
      }).toList(),
    );

    final path = await downloadExportFile(
      fileName: 'im-catalog-export.csv',
      bytes: convert.utf8.encode(csv),
      mimeType: 'text/csv',
    );
    if (mounted) {
      AppFeedback.showSuccess(context, 'Catalog exported to $path');
    }
  }

  void _showBulkImportDialog() {
    const sampleCsv = 'product_name,brand,category_id,sub_category_id,hsn_code,color,size,cost,mrp,quantity\n'
        'USB-C Braided Cable 2m,Ankerz,Electronics,Chargers & Cables,8504,Black,2M,280,599,25\n'
        'Wireless Ergonomic Mouse,LogiTech,Electronics,Mobile Phones,8518,Grey,STD,650,1299,15';
    final csvCtrl = TextEditingController(text: sampleCsv);
    bool isImporting = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          backgroundColor: AppColors.surface(widget.isDark),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.upload_file_rounded, color: AppColors.primaryVibrant),
              const SizedBox(width: 10),
              Text('Bulk CSV Product Import', style: AppColors.h2(widget.isDark)),
            ],
          ),
          content: SizedBox(
            width: 560,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Paste CSV rows with headers (product_name, brand, category_id, sub_category_id, hsn_code, color, size, cost, mrp, quantity). Edit or test with the pre-filled sample:',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted(widget.isDark)),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: csvCtrl,
                  maxLines: 7,
                  style: TextStyle(fontFamily: 'monospace', fontSize: 11, color: AppColors.textMain(widget.isDark)),
                  decoration: const InputDecoration(
                    hintText: 'Paste CSV here...',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isImporting ? null : () => Navigator.pop(ctx),
              child: Text('Cancel', style: TextStyle(color: AppColors.textMuted(widget.isDark))),
            ),
            ElevatedButton.icon(
              onPressed: isImporting
                  ? null
                  : () async {
                      final parsed = CsvHelper.parseCsv(csvCtrl.text);
                      if (parsed.isEmpty) {
                        AppFeedback.showWarning(context, 'No valid CSV rows found.');
                        return;
                      }
                      setModalState(() => isImporting = true);
                      try {
                        if (DemoStore.instance.isDemoMode) {
                          for (final row in parsed) {
                            DemoStore.instance.addProduct(row);
                          }
                          if (ctx.mounted) Navigator.pop(ctx);
                          widget.onRefresh?.call();
                          if (context.mounted) AppFeedback.showSuccess(context, 'Imported ${parsed.length} SKUs into Demo Catalog!');
                          return;
                        }

                        final token = await _storage.read(key: 'jwt_token');
                        final response = await http.post(
                          Uri.parse('${AppConfig.baseUrl}/products/bulk'),
                          headers: {
                            'Content-Type': 'application/json',
                            if (token != null) 'Authorization': 'Bearer $token',
                          },
                          body: convert.jsonEncode({'products': parsed}),
                        );
                        if (response.statusCode == 201) {
                          final res = convert.jsonDecode(response.body);
                          if (ctx.mounted) Navigator.pop(ctx);
                          widget.onRefresh?.call();
                          if (context.mounted) AppFeedback.showSuccess(context, 'Imported ${res['imported']} SKUs (${(res['skipped'] as List).length} skipped).');
                        } else {
                          setModalState(() => isImporting = false);
                          if (context.mounted) AppFeedback.showError(context, 'CSV import failed.');
                        }
                      } catch (e) {
                        setModalState(() => isImporting = false);
                        if (context.mounted) AppFeedback.showError(context, 'CSV import failed.');
                      }
                    },
              icon: isImporting
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.check_rounded, size: 16),
              label: Text(isImporting ? 'Importing...' : 'Import Products'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryVibrant,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, String productId, String productName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface(widget.isDark),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
            const SizedBox(width: 12),
            Text("Confirm Deletion", style: TextStyle(color: AppColors.textMain(widget.isDark), fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          "Are you sure you want to permanently delete \"$productName\"? This action will remove it from the master catalog.", 
          style: TextStyle(color: AppColors.textSub(widget.isDark)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text("Cancel", style: TextStyle(color: AppColors.textMuted(widget.isDark))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent, 
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              widget.onDelete(productId);
            },
            child: const Text("Delete Product"),
          )
        ],
      ),
    );
  }

  void _showProductDetails(BuildContext context, dynamic product) {
    int qty = int.tryParse(product['total_quantity']?.toString() ?? '') 
           ?? int.tryParse(product['quantity']?.toString() ?? '') 
           ?? 0;
    double mrp = double.tryParse(product['mrp']?.toString() ?? '') ?? 0.0;
    double cost = double.tryParse(product['cost']?.toString() ?? '') ?? 0.0;
    double margin = (mrp > 0 && cost > 0) ? (((mrp - cost) / mrp) * 100) : 0.0;

    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: AppColors.surface(widget.isDark),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(28.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primaryVibrant.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              product['product_code'] ?? 'CODE',
                              style: const TextStyle(color: AppColors.primaryVibrant, fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (product['category_id'] != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.inputBg(widget.isDark),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                product['category_id'].toString(),
                                style: TextStyle(fontSize: 11, color: AppColors.textMuted(widget.isDark)),
                              ),
                            ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    product['product_name'] ?? 'Unknown Product',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textMain(widget.isDark),
                    ),
                  ),
                  Text(
                    "SKU: ${product['sku'] ?? 'N/A'}",
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted(widget.isDark)),
                  ),
                  const SizedBox(height: 20),

                  // Financial Matrix Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.inputBg(widget.isDark),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildDetailStat("Base Cost", "₹${cost.toStringAsFixed(2)}"),
                        _buildDetailStat("Selling MRP", "₹${mrp.toStringAsFixed(2)}"),
                        _buildDetailStat("Profit Margin", "${margin.toStringAsFixed(1)}%", color: AppColors.success),
                        _buildDetailStat("Current Stock", "$qty Units", color: qty <= 5 ? AppColors.accentAmber : AppColors.success),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),
                  const Divider(height: 1),
                  const SizedBox(height: 16),

                  _buildDetailRow("Brand", product['brand']),
                  _buildDetailRow("Category", product['category_id'] ?? product['category']),
                  _buildDetailRow("Sub-Category", product['sub_category_id'] ?? product['sub_category']),
                  _buildDetailRow("HSN Tax Code", product['hsn_code']),
                  _buildDetailRow("Barcode / GTIN", product['gtin']),
                  _buildDetailRow("Unit of Measure", product['uom']),

                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.qr_code_2_rounded, size: 16),
                        label: const Text("Print Label"),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textMain(widget.isDark),
                          side: BorderSide(color: AppColors.border(widget.isDark)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          BarcodeLabelDialog.show(context, Map<String, dynamic>.from(product), widget.isDark);
                        },
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.edit_rounded, size: 16),
                        label: const Text("Edit SKU", style: TextStyle(fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryVibrant,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          widget.onEdit(product);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailStat(String label, String value, {Color? color}) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 10, color: AppColors.textMuted(widget.isDark))),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: color ?? AppColors.textMain(widget.isDark),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, dynamic value) {
    String displayValue = (value == null || value.toString().trim().isEmpty) ? '—' : value.toString();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: AppColors.textMuted(widget.isDark))),
          Text(displayValue, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isMobile = MediaQuery.of(context).size.width < 800;

    // Filter by Search Query
    final filteredProducts = widget.products.where((product) {
      final name = (product['product_name'] ?? '').toString().toLowerCase();
      final pCode = (product['product_code'] ?? '').toString().toLowerCase();
      final sku = (product['sku'] ?? '').toString().toLowerCase();
      final cat = (product['category'] ?? product['category_id'] ?? '').toString();
      final query = _searchQuery.toLowerCase();

      final matchesQuery = query.isEmpty || name.contains(query) || pCode.contains(query) || sku.contains(query) || cat.toLowerCase().contains(query);

      int qty = int.tryParse(product['total_quantity']?.toString() ?? '') 
             ?? int.tryParse(product['quantity']?.toString() ?? '') 
             ?? 0;

      bool matchesStock = true;
      if (_selectedStockFilter == 'In Stock') {
        matchesStock = qty > 5;
      } else if (_selectedStockFilter == 'Low Stock') {
        matchesStock = qty > 0 && qty <= 5;
      } else if (_selectedStockFilter == 'Depleted') {
        matchesStock = qty <= 0;
      }

      return matchesQuery && matchesStock;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header & Search Filter Bar
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface(widget.isDark),
            borderRadius: BorderRadius.circular(18),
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
                      Row(
                        children: [
                          Text("Master Catalog", style: AppColors.h2(widget.isDark)),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primaryVibrant.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              "${widget.products.length} SKUs",
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primaryVibrant),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text("Search, inspect, and update retail master inventory items.", style: TextStyle(fontSize: 12, color: AppColors.textMuted(widget.isDark))),
                    ],
                  ),
                  if (!isMobile)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _showBulkImportDialog,
                          icon: const Icon(Icons.upload_file_rounded, size: 16),
                          label: const Text('Import CSV', style: TextStyle(fontSize: 12)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textMain(widget.isDark),
                            side: BorderSide(color: AppColors.border(widget.isDark)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: _exportProductsCsv,
                          icon: const Icon(Icons.download_rounded, size: 16),
                          label: const Text('Export CSV', style: TextStyle(fontSize: 12)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryVibrant,
                            side: BorderSide(color: AppColors.primaryVibrant.withValues(alpha: 0.4)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 240,
                          child: TextField(
                            onChanged: (val) => setState(() => _searchQuery = val),
                            style: TextStyle(fontSize: 13, color: AppColors.textMain(widget.isDark)),
                            decoration: InputDecoration(
                              hintText: "Filter by name or SKU...",
                              prefixIcon: const Icon(Icons.search_rounded, size: 18),
                              filled: true,
                              fillColor: AppColors.inputBg(widget.isDark),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              if (isMobile) ...[
                const SizedBox(height: 14),
                TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  style: TextStyle(fontSize: 13, color: AppColors.textMain(widget.isDark)),
                  decoration: InputDecoration(
                    hintText: "Filter by name or SKU...",
                    prefixIcon: const Icon(Icons.search_rounded, size: 18),
                    filled: true,
                    fillColor: AppColors.inputBg(widget.isDark),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
              ],
              const SizedBox(height: 14),

              // Stock Status Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ...["All", "In Stock", "Low Stock", "Depleted"].map((status) {
                      final isSelected = _selectedStockFilter == status;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(status),
                          selected: isSelected,
                          showCheckmark: false,
                          color: WidgetStateProperty.resolveWith((states) =>
                              states.contains(WidgetState.selected) ? AppColors.primaryVibrant : AppColors.inputBg(widget.isDark)),
                          side: BorderSide(
                            color: isSelected ? AppColors.primaryVibrant : AppColors.border(widget.isDark),
                          ),
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : AppColors.textMain(widget.isDark),
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            fontSize: 11,
                          ),
                          onSelected: (val) {
                            if (val) setState(() => _selectedStockFilter = status);
                          },
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Product Table or Cards
        Expanded(
          child: widget.products.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inventory_2_outlined, size: 54, color: AppColors.textMuted(widget.isDark)),
                      const SizedBox(height: 14),
                      Text("Your master catalog is empty.", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark))),
                      const SizedBox(height: 4),
                      Text("Use \"Add Product\" to register your first retail item.", style: TextStyle(fontSize: 12, color: AppColors.textMuted(widget.isDark))),
                    ],
                  ),
                )
              : filteredProducts.isEmpty
                  ? Center(
                      child: Text("No items match your filter criteria.", style: TextStyle(fontSize: 14, color: AppColors.textMuted(widget.isDark))),
                    )
                  : _buildDataTable(filteredProducts),
        ),
      ],
    );
  }

  Widget _buildDataTable(List<dynamic> filteredProducts) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface(widget.isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border(widget.isDark).withValues(alpha: 0.7)),
        boxShadow: AppDesign.cardShadow(widget.isDark),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListView.separated(
        itemCount: filteredProducts.length,
        separatorBuilder: (context, index) => Divider(
          height: 1,
          color: AppColors.border(widget.isDark).withValues(alpha: 0.4),
        ),
        itemBuilder: (ctx, i) {
          final product = filteredProducts[i];
          final safeId = product['product_code'] ?? '';
          final name = product['product_name'] ?? 'Unnamed Product';
          final sku = product['sku'] ?? 'N/A';
          final mrp = double.tryParse(product['mrp']?.toString() ?? '') ?? 0.0;
          final cost = double.tryParse(product['cost']?.toString() ?? '') ?? 0.0;
          final qty = int.tryParse(product['total_quantity']?.toString() ?? '') 
                   ?? int.tryParse(product['quantity']?.toString() ?? '') 
                   ?? 0;

          final isLowStock = qty <= 5 && qty > 0;
          final isDepleted = qty <= 0;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              children: [
                // Product Avatar / Leading Icon
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primaryVibrant.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.inventory_2_rounded, color: AppColors.primaryVibrant, size: 20),
                ),
                const SizedBox(width: 16),

                // Name & SKU
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: AppColors.textMain(widget.isDark),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppColors.inputBg(widget.isDark),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              sku,
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textMuted(widget.isDark)),
                            ),
                          ),
                          if (product['category_id'] != null) ...[
                            const SizedBox(width: 6),
                            Text("• ${product['category_id']}", style: TextStyle(fontSize: 11, color: AppColors.textMuted(widget.isDark))),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                // MRP & Cost
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "₹${mrp.toStringAsFixed(2)}",
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                          color: AppColors.textMain(widget.isDark),
                        ),
                      ),
                      if (cost > 0)
                        Text(
                          "Cost: ₹${cost.toStringAsFixed(0)}",
                          style: TextStyle(fontSize: 10, color: AppColors.textMuted(widget.isDark)),
                        ),
                    ],
                  ),
                ),

                // Live Stock Level Badge
                Expanded(
                  flex: 3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDepleted
                          ? Colors.redAccent.withValues(alpha: 0.12)
                          : (isLowStock ? AppColors.accentAmber.withValues(alpha: 0.12) : AppColors.success.withValues(alpha: 0.12)),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isDepleted ? Icons.cancel_outlined : (isLowStock ? Icons.warning_amber_rounded : Icons.check_circle_outline_rounded),
                          size: 14,
                          color: isDepleted ? Colors.redAccent : (isLowStock ? AppColors.accentAmber : AppColors.success),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isDepleted ? "Out of Stock" : "$qty in Stock",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isDepleted ? Colors.redAccent : (isLowStock ? AppColors.accentAmber : AppColors.success),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Action Buttons
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                      tooltip: "Barcode Label",
                      onPressed: () => BarcodeLabelDialog.show(context, Map<String, dynamic>.from(product), widget.isDark),
                    ),
                    IconButton(
                      icon: const Icon(Icons.visibility_outlined, size: 18),
                      tooltip: "Inspect Details",
                      onPressed: () => _showProductDetails(context, product),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      tooltip: "Edit Item",
                      onPressed: () => widget.onEdit(product),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 18),
                      tooltip: "Delete SKU",
                      onPressed: () => _confirmDelete(context, safeId, name),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}