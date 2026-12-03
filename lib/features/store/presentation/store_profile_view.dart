import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/utils/feedback_utils.dart';
import '../../../core/theme/app_theme.dart';
import '../services/store_service.dart';

class StoreProfileView extends StatefulWidget {
  final bool isDark;
  final List<dynamic> products;

  const StoreProfileView({
    super.key,
    required this.isDark,
    required this.products,
  });

  @override
  State<StoreProfileView> createState() => _StoreProfileViewState();
}

class _StoreProfileViewState extends State<StoreProfileView> {
  final _storeService = StoreService();

  Map<String, dynamic>? _store;
  bool _isLoading = true;
  bool _isEditing = false;
  String _tableSearch = '';

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _gstinController = TextEditingController();
  final _emailController = TextEditingController();
  final _contactController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchStoreData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _gstinController.dispose();
    _emailController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  Future<void> _fetchStoreData() async {
    setState(() => _isLoading = true);
    final store = await _storeService.getStore();

    if (mounted) {
      setState(() {
        if (store != null && store['_notFound'] == true) {
          _store = null;
        } else if (store != null && store['_error'] != null) {
          AppFeedback.showError(context, store['_error']);
          _store = null;
        } else {
          _store = store;
        }

        if (_store != null) {
          _nameController.text = _store!['store_name'] ?? '';
          _addressController.text = _store!['store_address'] ?? '';
          _gstinController.text = _store!['gstin'] ?? '';
          _emailController.text = _store!['email'] ?? '';
          _contactController.text = _store!['contact_number'] ?? '';
        }
        _isLoading = false;
      });
    }
  }

  Future<void> _saveStore() async {
    if (!_formKey.currentState!.validate()) return;

    final storeData = {
      'store_name': _nameController.text.trim(),
      'store_address': _addressController.text.trim(),
      'gstin': _gstinController.text.trim(),
      'email': _emailController.text.trim(),
      'contact_number': _contactController.text.trim(),
    };

    bool success;
    if (_store == null) {
      final result = await _storeService.createStore(storeData);
      success = result != null && result['store_id'] != null;
    } else {
      success = await _storeService.updateStore(storeData);
    }

    if (success) {
      if (mounted) {
        AppFeedback.showSuccess(context, 'Store profile saved successfully!');
        setState(() => _isEditing = false);
        _fetchStoreData();
      }
    } else {
      if (mounted) {
        AppFeedback.showError(context, 'Failed to save store profile.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final isMobile = MediaQuery.of(context).size.width < 900;

    if (_isLoading) {
      return const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()));
    }

    if (_store == null && !_isEditing) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.primary(isDark).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.storefront_rounded, size: 54, color: AppColors.primary(isDark)),
              ),
              const SizedBox(height: 20),
              Text(
                "No Store Profile Registered",
                style: AppColors.h2(isDark),
              ),
              const SizedBox(height: 8),
              Text(
                "Register your store details to enable tax invoicing, GST numbers, and receipts.",
                textAlign: TextAlign.center,
                style: AppColors.muted(isDark),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => setState(() => _isEditing = true),
                icon: const Icon(Icons.add_business_rounded),
                label: const Text("Register Store Profile"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary(isDark),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Inventory figures
    double totalCost = 0;
    double totalMrp = 0;
    int totalStock = 0;

    for (var p in widget.products) {
      int qty = int.tryParse(p['total_quantity']?.toString() ?? '') ?? 0;
      double cost = double.tryParse(p['cost']?.toString() ?? '') ?? 0;
      double mrp = double.tryParse(p['mrp']?.toString() ?? '') ?? 0;

      totalStock += qty;
      totalCost += (cost * qty);
      totalMrp += (mrp * qty);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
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
                          child: Icon(Icons.business_center_rounded, color: AppColors.primary(isDark), size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            "Store & Warehouse Profile",
                            style: AppColors.h1(isDark).copyWith(fontSize: isMobile ? 20 : 26),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Official retail outlet identity, tax compliance credentials, and live store telemetry.",
                      style: AppColors.muted(isDark),
                    ),
                  ],
                ),
              ),
              if (!_isEditing)
                ElevatedButton.icon(
                  onPressed: () => setState(() => _isEditing = true),
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  label: const Text("Edit Details"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary(isDark),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  ),
                ),
            ],
          ).animate().fadeIn(duration: 350.ms).slideY(begin: -0.05, end: 0),

          const SizedBox(height: 24),

          // Store Details or Edit Form
          if (_isEditing)
            _buildEditForm(isDark)
          else
            _buildStoreCard(isDark),

          const SizedBox(height: 28),

          // Inventory Analytics Cards
          Text(
            "Warehouse Health & Financial Telemetry",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textMain(isDark),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _metricTile("Tied-up Capital", "₹${totalCost.toStringAsFixed(0)}", "At purchase cost", Icons.account_balance_wallet_rounded, AppColors.indigo500, isDark, isMobile ? double.infinity : 240),
              _metricTile("Retail Potential", "₹${totalMrp.toStringAsFixed(0)}", "Full catalog valuation", Icons.trending_up_rounded, AppColors.emerald500, isDark, isMobile ? double.infinity : 240),
              _metricTile("Active Stock Items", "$totalStock units", "${widget.products.length} SKU catalog lines", Icons.inventory_2_rounded, const Color(0xFF0EA5E9), isDark, isMobile ? double.infinity : 240),
            ],
          ).animate().fadeIn(duration: 400.ms, delay: 100.ms),

          const SizedBox(height: 28),

          // Catalog Preview Table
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Catalog Snapshot (${widget.products.length} Items)",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textMain(isDark),
                      ),
                    ),
                    SizedBox(
                      width: 220,
                      child: TextField(
                        onChanged: (val) => setState(() => _tableSearch = val.toLowerCase()),
                        style: TextStyle(fontSize: 12, color: AppColors.textMain(isDark)),
                        decoration: InputDecoration(
                          hintText: "Search snapshot...",
                          prefixIcon: const Icon(Icons.search_rounded, size: 16),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildInventoryTable(isDark),
              ],
            ),
          ).animate().fadeIn(duration: 400.ms, delay: 200.ms),
        ],
      ),
    );
  }

  Widget _buildStoreCard(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border(isDark)),
        boxShadow: AppDesign.cardShadow(isDark),
      ),
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary(isDark), AppColors.indigo500],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Icon(Icons.storefront_rounded, color: Colors.white, size: 30),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          _store!['store_name'] ?? 'Store',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textMain(isDark),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.emerald500.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_circle_rounded, color: AppColors.emerald500, size: 12),
                              SizedBox(width: 4),
                              Text(
                                "Active Branch",
                                style: TextStyle(
                                  color: AppColors.emerald500,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _store!['store_address'] ?? 'No physical address specified',
                      style: AppColors.muted(isDark),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Divider(height: 1),
          const SizedBox(height: 20),
          Wrap(
            spacing: 32,
            runSpacing: 16,
            children: [
              _detailPill(Icons.receipt_long_rounded, "GSTIN", _store!['gstin']?.toString().isNotEmpty == true ? _store!['gstin'] : 'Not Registered', isDark),
              _detailPill(Icons.email_outlined, "Official Email", _store!['email'] ?? 'N/A', isDark),
              _detailPill(Icons.phone_outlined, "Contact Line", _store!['contact_number'] ?? 'N/A', isDark),
            ],
          ),
        ],
      ),
    );
  }

  Widget _detailPill(IconData icon, String label, String value, bool isDark) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primary(isDark).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: AppColors.primary(isDark)),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textMuted(isDark))),
            Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.textMain(isDark))),
          ],
        ),
      ],
    );
  }

  Widget _buildEditForm(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary(isDark), width: 1.5),
        boxShadow: AppDesign.cardShadow(isDark),
      ),
      padding: const EdgeInsets.all(28),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Edit Store Profile", style: AppColors.h2(isDark)),
            const SizedBox(height: 20),
            TextFormField(
              controller: _nameController,
              style: TextStyle(color: AppColors.textMain(isDark), fontWeight: FontWeight.w600),
              decoration: const InputDecoration(labelText: "Store Name *"),
              validator: (v) => v!.trim().isEmpty ? "Required" : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _addressController,
              maxLines: 2,
              style: TextStyle(color: AppColors.textMain(isDark)),
              decoration: const InputDecoration(labelText: "Store Address *"),
              validator: (v) => v!.trim().isEmpty ? "Required" : null,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _gstinController,
                    style: TextStyle(color: AppColors.textMain(isDark)),
                    decoration: const InputDecoration(labelText: "GSTIN (Optional)"),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _contactController,
                    style: TextStyle(color: AppColors.textMain(isDark)),
                    decoration: const InputDecoration(labelText: "Contact Number *"),
                    validator: (v) => v!.trim().isEmpty ? "Required" : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emailController,
              style: TextStyle(color: AppColors.textMain(isDark)),
              decoration: const InputDecoration(labelText: "Official Email *"),
              validator: (v) => !v!.contains('@') ? "Valid email required" : null,
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => setState(() => _isEditing = false),
                  child: Text("Cancel", style: TextStyle(color: AppColors.textMuted(isDark), fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _saveStore,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary(isDark),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  ),
                  child: const Text("Save Store Profile"),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricTile(String title, String val, String sub, IconData icon, Color color, bool isDark, double width) {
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
              Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textMuted(isDark))),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, size: 18, color: color),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(val, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.textMain(isDark))),
          const SizedBox(height: 4),
          Text(sub, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textMuted(isDark))),
        ],
      ),
    );
  }

  Widget _buildInventoryTable(bool isDark) {
    final filtered = widget.products.where((p) {
      if (_tableSearch.isEmpty) return true;
      final name = (p['product_name'] ?? '').toString().toLowerCase();
      final sku = (p['sku'] ?? '').toString().toLowerCase();
      return name.contains(_tableSearch) || sku.contains(_tableSearch);
    }).take(15).toList();

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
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
          ),
          columns: const [
            DataColumn(label: Text("SKU")),
            DataColumn(label: Text("PRODUCT NAME")),
            DataColumn(label: Text("STOCK")),
            DataColumn(label: Text("COST")),
            DataColumn(label: Text("MRP")),
          ],
          rows: filtered.map((p) {
            return DataRow(cells: [
              DataCell(Text(p['sku'] ?? '', style: const TextStyle(fontFamily: 'monospace', fontSize: 12, fontWeight: FontWeight.w700))),
              DataCell(Text(p['product_name'] ?? '', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textMain(isDark)))),
              DataCell(Text(p['total_quantity']?.toString() ?? '0', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.textMain(isDark)))),
              DataCell(Text("₹${p['cost'] ?? '0'}", style: TextStyle(color: AppColors.textMuted(isDark)))),
              DataCell(Text("₹${p['mrp'] ?? '0'}", style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.emerald500))),
            ]);
          }).toList(),
        ),
      ),
    );
  }
}

