import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/store_service.dart';
import 'package:http/http.dart' as http;
import 'dart:convert' as convert;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/config.dart';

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
  final _storage = const FlutterSecureStorage();
  final String _baseUrl = AppConfig.baseUrl;

  Map<String, dynamic>? _store;
  bool _isLoading = true;
  bool _isEditing = false;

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

  Future<void> _fetchStoreData() async {
    setState(() => _isLoading = true);
    final store = await _storeService.getStore();
    
    if (mounted) {
      setState(() {
        if (store != null && store['_notFound'] == true) {
          _store = null;
        } else if (store != null && store['_error'] != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(store['_error']), backgroundColor: Colors.redAccent),
          );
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
      'store_name': _nameController.text,
      'store_address': _addressController.text,
      'gstin': _gstinController.text,
      'email': _emailController.text,
      'contact_number': _contactController.text,
    };

    bool success;
    if (_store == null) {
      final result = await _storeService.createStore(storeData);
      success = result != null && result['store_id'] != null;
    } else {
      success = await _storeService.updateStore(storeData);
    }

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Store profile saved successfully!'), backgroundColor: Colors.green),
      );
      setState(() => _isEditing = false);
      _fetchStoreData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to save store profile.'), backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    bool isMobile = MediaQuery.of(context).size.width < 700;

    if (_store == null && !_isEditing) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.storefront, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              Text("No Store Profile Found", style: TextStyle(fontSize: 20, color: AppColors.textMain(widget.isDark))),
              const SizedBox(height: 8),
              const Text("Please register your store to start managing inventory.", textAlign: TextAlign.center),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => setState(() => _isEditing = true),
                child: const Text("Register Store"),
              )
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 16,
            children: [
              Text("Store Profile", style: AppColors.h1(widget.isDark)),
              if (!_isEditing)
                ElevatedButton.icon(
                  onPressed: () => setState(() => _isEditing = true),
                  icon: const Icon(Icons.edit_note_rounded),
                  label: const Text("Edit Profile"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => setState(() => _isEditing = false), 
                      child: Text("Cancel", style: TextStyle(color: AppColors.textMuted(widget.isDark))),
                    ),
                    ElevatedButton(
                      onPressed: _saveStore, 
                      child: const Text("Save Changes"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 24),
          if (_isEditing) _buildEditForm() else _buildStoreDetails(),
          const SizedBox(height: 40),
          Text("Inventory Analysis", 
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark))
          ),
          const SizedBox(height: 16),
          _buildAnalysisCards(isMobile),
          const SizedBox(height: 40),
          Text("Inventory Summary", 
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark))
          ),
          const SizedBox(height: 16),
          _buildInventoryTable(),
        ],
      ),
    );
  }

  Widget _buildStoreDetails() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface(widget.isDark),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border(widget.isDark).withOpacity(0.5)),
        boxShadow: AppDesign.softShadow,
      ),
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          _buildDetailRow(Icons.business_rounded, "Store Name", _store!['store_name']),
          _buildDetailRow(Icons.location_on_rounded, "Address", _store!['store_address']),
          _buildDetailRow(Icons.receipt_long_rounded, "GSTIN", _store!['gstin'] ?? 'N/A'),
          _buildDetailRow(Icons.email_rounded, "Email", _store!['email']),
          _buildDetailRow(Icons.phone_rounded, "Contact", _store!['contact_number']),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 16),
          Text("$label:", style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          Expanded(child: Text(value, style: TextStyle(color: AppColors.textMuted(widget.isDark)))),
        ],
      ),
    );
  }

  Widget _buildEditForm() {
    return Form(
      key: _formKey,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: "Store Name"),
                validator: (v) => v!.isEmpty ? "Required" : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(labelText: "Store Address"),
                maxLines: 2,
                validator: (v) => v!.isEmpty ? "Required" : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _gstinController,
                decoration: const InputDecoration(labelText: "GSTIN (Optional)"),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: "Store Email"),
                validator: (v) => !v!.contains('@') ? "Invalid email" : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _contactController,
                decoration: const InputDecoration(labelText: "Contact Number"),
                validator: (v) => v!.isEmpty ? "Required" : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnalysisCards(bool isMobile) {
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

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _buildStatCard("Total Inventory (Cost)", "₹${totalCost.toStringAsFixed(0)}", Icons.account_balance_wallet, Colors.blue, isMobile),
        _buildStatCard("Potential Revenue (MRP)", "₹${totalMrp.toStringAsFixed(0)}", Icons.trending_up, Colors.green, isMobile),
        _buildStatCard("Total Stock Items", totalStock.toString(), Icons.inventory, Colors.orange, isMobile),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color, bool isMobile) {
    return Container(
      width: isMobile ? double.infinity : 280,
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
            child: Icon(icon, size: 28, color: color),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: AppColors.textMuted(widget.isDark), fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.textMain(widget.isDark))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInventoryTable() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface(widget.isDark),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border(widget.isDark).withOpacity(0.5)),
        boxShadow: AppDesign.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(AppColors.inputBg(widget.isDark)),
          columns: const [
            DataColumn(label: Text("PROD CODE", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
            DataColumn(label: Text("PRODUCT NAME", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
            DataColumn(label: Text("SKU", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
            DataColumn(label: Text("STOCK", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
            DataColumn(label: Text("MRP", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
          ],
          rows: widget.products.map((p) {
            return DataRow(cells: [
              DataCell(Text(p['product_code'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold))),
              DataCell(Text(p['product_name'] ?? '')),
              DataCell(Text(p['sku'] ?? '', style: const TextStyle(fontFamily: 'Courier', fontSize: 12))),
              DataCell(Text(p['total_quantity']?.toString() ?? '0', style: const TextStyle(fontWeight: FontWeight.bold))),
              DataCell(Text("₹${p['mrp'] ?? '0'}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green))),
            ]);
          }).toList(),
        ),
      ),
    );
  }
}
