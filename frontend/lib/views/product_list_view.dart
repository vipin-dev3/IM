import 'package:flutter/material.dart';
import '../core/theme.dart';

class ProductListView extends StatefulWidget {
  final List<dynamic> products;
  final bool isDark;
  final Function(String) onDelete;
  final Function(Map<String, dynamic>) onEdit;

  const ProductListView({super.key, required this.products, required this.isDark, required this.onDelete, required this.onEdit});

  @override
  State<ProductListView> createState() => _ProductListViewState();
}

class _ProductListViewState extends State<ProductListView> {
  String _searchQuery = '';

  // NEW: Safety Guardrail for Destructive Actions
  void _confirmDelete(BuildContext context, String productId, String productName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface(widget.isDark),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
            const SizedBox(width: 12),
            Text("Confirm Deletion", style: Theme.of(context).textTheme.titleLarge),
          ],
        ),
        content: Text(
          "Are you sure you want to permanently delete $productName? This action cannot be undone and will remove it from the master catalog.", 
          style: Theme.of(context).textTheme.bodyMedium
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text("Cancel", style: TextStyle(color: AppColors.textMuted(widget.isDark))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(ctx);
              widget.onDelete(productId); // Execute the deletion only after confirmation
            },
            child: const Text("Delete Product"),
          )
        ],
      ),
    );
  }

  void _showProductDetails(BuildContext context, dynamic product) {
    int qty = int.tryParse(product['total_quantity']?.toString() ?? '') ?? int.tryParse(product['quantity']?.toString() ?? '') ?? 0;
    
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: AppColors.surface(widget.isDark),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 550),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, borderRadius: BorderRadius.circular(12)),
                            child: Text(product['product_code'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                          IconButton(
                            icon: Icon(Icons.close, color: AppColors.textMain(widget.isDark)),
                            onPressed: () => Navigator.of(ctx).pop(),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          )
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(product['product_name'] ?? 'Unknown Product', style: Theme.of(context).textTheme.headlineSmall?.copyWith(height: 1.2)),
                      const SizedBox(height: 4),
                      Text("SKU: ${product['sku'] ?? 'N/A'}", style: TextStyle(fontFamily: 'Courier', fontSize: 14, color: AppColors.textMuted(widget.isDark))),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionTitle("Classification"),
                        _buildDetailRow("Brand", product['brand']),
                        _buildDetailRow("Category", product['category_id']),
                        _buildDetailRow("Sub-Category", product['sub_category_id']),
                        _buildDetailRow("GTIN / Barcode", product['gtin']),
                        _buildDetailRow("HSN Code", product['hsn_code']),
                        
                        const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Divider(height: 1)),
                        
                        _buildSectionTitle("Physical Specifications"),
                        _buildDetailRow("Color", product['color']),
                        _buildDetailRow("Size", product['size']),
                        _buildDetailRow("Material", product['material']),
                        _buildDetailRow("Power/Rating", product['power']), 
                        _buildDetailRow("Unit of Measure", product['uom']),
                        
                        const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Divider(height: 1)),
                        
                        _buildSectionTitle("Financials & Stock"),
                        _buildDetailRow("Base Cost", "₹${product['cost'] ?? '0.00'}"),
                        _buildDetailRow("M.R.P", "₹${product['mrp'] ?? '0.00'}"),
                        
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: qty <= 5 ? Colors.red.withOpacity(0.05) : Colors.green.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: qty <= 5 ? Colors.red.withOpacity(0.3) : Colors.green.withOpacity(0.3))
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text("Available Physical Stock", style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
                              Text(qty.toString(), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: qty <= 5 ? Colors.red : Colors.green)),
                            ],
                          ),
                        )
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(title, style: Theme.of(context).textTheme.labelSmall?.copyWith(
        fontWeight: FontWeight.w800, 
        letterSpacing: 1.2, 
        color: Theme.of(context).colorScheme.primary.withOpacity(0.8)
      )),
    );
  }

  Widget _buildDetailRow(String label, dynamic value) {
    String displayValue = (value == null || value.toString().trim().isEmpty) ? 'N/A' : value.toString();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 140, child: Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500))),
          Expanded(child: Text(displayValue, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isMobile = MediaQuery.of(context).size.width < 700;

    final filteredProducts = widget.products.where((product) {
      final name = (product['product_name'] ?? '').toString().toLowerCase();
      final pCode = (product['product_code'] ?? '').toString().toLowerCase();
      final sku = (product['sku'] ?? '').toString().toLowerCase();
      final query = _searchQuery.toLowerCase();
      return name.contains(query) || pCode.contains(query) || sku.contains(query);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        isMobile 
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Inventory Table", style: Theme.of(context).textTheme.headlineLarge),
                const SizedBox(height: 16),
                _buildSearchBar(isMobile),
              ],
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Inventory Table", style: Theme.of(context).textTheme.headlineLarge),
                _buildSearchBar(isMobile),
              ],
            ),
        const SizedBox(height: 24),
        
        Expanded(
          child: widget.products.isEmpty 
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.inventory_2_outlined, size: 64, color: AppColors.border(widget.isDark)),
                    const SizedBox(height: 16),
                    Text("Your inventory is empty.", style: TextStyle(fontSize: 18, color: AppColors.textMuted(widget.isDark))),
                  ],
                )
              )
            : filteredProducts.isEmpty
              ? Center(child: Text("No products found matching your search.", style: TextStyle(fontSize: 16, color: AppColors.textMuted(widget.isDark))))
              : isMobile 
                  ? RefreshIndicator(
                      onRefresh: () async {
                        // This view depends on parent refreshing via onSaveComplete or similar
                        // For now we assume parent manages data, but we provide the UI
                      },
                      child: _buildMobileList(filteredProducts),
                    )
                  : _buildDesktopTable(filteredProducts),
        ),
      ],
    );
  }

  Widget _buildMobileList(List<dynamic> filteredProducts) {
    return ListView.builder(
      itemCount: filteredProducts.length,
      itemBuilder: (context, index) {
        final product = filteredProducts[index];
        int qty = int.tryParse(product['total_quantity']?.toString() ?? '') ?? int.tryParse(product['quantity']?.toString() ?? '') ?? 0;
        bool isLowStock = qty <= 5;
        String safeId = product['product_code'] ?? '';

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(safeId, style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)),
                    Text("₹${product['mrp'] ?? '0'}", style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(product['product_name'] ?? '-', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text("SKU: ${product['sku'] ?? '-'}", style: TextStyle(fontFamily: 'Courier', fontSize: 13, color: AppColors.textMuted(widget.isDark))),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: isLowStock ? Colors.red.withOpacity(0.1) : Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                      child: Row(
                        children: [
                          Icon(isLowStock ? Icons.warning_amber_rounded : Icons.check_circle_outline, size: 16, color: isLowStock ? Colors.red : Colors.green),
                          const SizedBox(width: 6),
                          Text("$qty In Stock", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: isLowStock ? Colors.red : Colors.green)),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(icon: Icon(Icons.visibility_outlined, color: Colors.blue.shade400, size: 22), onPressed: () => _showProductDetails(context, product)),
                        IconButton(icon: Icon(Icons.edit_rounded, color: AppColors.textMuted(widget.isDark), size: 22), onPressed: () => widget.onEdit(product)),
                        // UPDATED: Connected to confirmation dialog
                        IconButton(icon: const Icon(Icons.delete_rounded, color: Colors.redAccent, size: 22), onPressed: () => _confirmDelete(context, safeId, product['product_name'] ?? 'this item')),
                      ],
                    )
                  ],
                )
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDesktopTable(List<dynamic> filteredProducts) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface(widget.isDark),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border(widget.isDark).withOpacity(0.5)),
        boxShadow: AppDesign.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: double.infinity,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SingleChildScrollView(
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(AppColors.inputBg(widget.isDark)),
              dataRowMinHeight: 60,
              dataRowMaxHeight: 60,
              horizontalMargin: 24,
              columns: [
                DataColumn(label: Text('PROD CODE', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMuted(widget.isDark), fontSize: 12))),
                DataColumn(label: Text('PRODUCT NAME', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMuted(widget.isDark), fontSize: 12))),
                DataColumn(label: Text('SYSTEM SKU', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMuted(widget.isDark), fontSize: 12))),
                DataColumn(label: Text('STOCK', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMuted(widget.isDark), fontSize: 12))),
                DataColumn(label: Text('MRP', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMuted(widget.isDark), fontSize: 12))),
                DataColumn(label: Text('ACTIONS', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMuted(widget.isDark), fontSize: 12))),
              ],
              rows: filteredProducts.map((product) {
                int qty = int.tryParse(product['total_quantity']?.toString() ?? '') ?? int.tryParse(product['quantity']?.toString() ?? '') ?? 0;
                bool isLowStock = qty <= 5;
                String safeId = product['product_code'] ?? '';
                
                return DataRow(cells: [
                  DataCell(
                    Text(
                      safeId,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                  DataCell(Text(product['product_name'] ?? '-', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
                  DataCell(Text(product['sku'] ?? '-', style: TextStyle(fontFamily: 'Courier', fontSize: 12, color: AppColors.textMuted(widget.isDark)))),
                  DataCell(
                    Row(
                      children: [
                        Text(qty.toString(), style: TextStyle(fontWeight: FontWeight.bold, color: isLowStock ? Colors.red : Colors.green)),
                        if(isLowStock) const SizedBox(width: 6),
                        if(isLowStock) const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 16),
                      ],
                    )
                  ),
                  DataCell(Text("₹${product['mrp'] ?? '0'}", style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
                  DataCell(Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(icon: Icon(Icons.visibility_outlined, color: Colors.blue.shade400, size: 20), onPressed: () => _showProductDetails(context, product), tooltip: "View Details"),
                      IconButton(icon: Icon(Icons.edit_rounded, color: AppColors.textMuted(widget.isDark), size: 20), onPressed: () => widget.onEdit(product), tooltip: "Edit Item"),
                      // UPDATED: Connected to confirmation dialog
                      IconButton(icon: const Icon(Icons.delete_rounded, color: Colors.redAccent, size: 20), onPressed: () => _confirmDelete(context, safeId, product['product_name'] ?? 'this item'), tooltip: "Delete Item"),
                    ],
                  )),
                ]);
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar(bool isMobile) {
    return SizedBox(
      width: isMobile ? double.infinity : 350,
      height: 45,
      child: TextField(
        onChanged: (value) => setState(() => _searchQuery = value),
        style: TextStyle(color: AppColors.textMain(widget.isDark)),
        decoration: InputDecoration(
          hintText: 'Search by Code, Name, or SKU...',
          prefixIcon: Icon(Icons.search, color: AppColors.textMuted(widget.isDark)),
          contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide(color: AppColors.border(widget.isDark))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2)),
        ),
      ),
    );
  }
}