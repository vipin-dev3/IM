import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert' as convert;
import 'package:hive_flutter/hive_flutter.dart'; 
import 'package:flutter_secure_storage/flutter_secure_storage.dart'; // NEW: For Secure Auth
import '../core/theme.dart';
import '../core/config.dart';

class InventoryUpdateView extends StatefulWidget {
  final bool isDark;
  final VoidCallback onInventoryAdded;

  const InventoryUpdateView({super.key, required this.isDark, required this.onInventoryAdded});

  @override
  State<InventoryUpdateView> createState() => _InventoryUpdateViewState();
}

class _InventoryUpdateViewState extends State<InventoryUpdateView> {
  final String _baseUrl = AppConfig.baseUrl;
  
  // NEW: Secure storage instance
  final _storage = const FlutterSecureStorage();
  
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _qtyController = TextEditingController();
  final TextEditingController _trayController = TextEditingController();
  final TextEditingController _locController = TextEditingController();

  List<dynamic> _searchResults = [];
  String? _selectedProductCode;
  bool _isSearching = false;
  bool _isSubmitting = false;

  // Connect directly to the physical storage box on the device
  final _offlineBox = Hive.box('offline_inventory');

  Future<void> _resolveBarcode() async {
    if (_searchController.text.isEmpty) return;
    setState(() {
      _isSearching = true;
      _searchResults = [];
      _selectedProductCode = null;
    });

    try {
      // NEW: Fetch Secure Token
      String? token = await _storage.read(key: 'jwt_token');
      final headers = {
        "Content-Type": "application/json",
        if (token != null) "Authorization": "Bearer $token"
      };

      final response = await http.get(
        Uri.parse('$_baseUrl/products/search?query=${_searchController.text.trim()}'),
        headers: headers
      );
      
      if (response.statusCode == 200) {
        final List<dynamic> data = convert.jsonDecode(response.body);
        setState(() {
          _searchResults = data;
          if (_searchResults.length == 1) {
            _selectedProductCode = _searchResults.first['product_code'].toString();
          }
        });
        
        if (data.isEmpty && mounted) {
           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("No product found for this Barcode/GTIN."), backgroundColor: Colors.orange));
        }
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Session expired. Please log in again."), backgroundColor: Colors.red));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Network Error: Cannot query database."), backgroundColor: Colors.red));
    } finally {
      setState(() => _isSearching = false);
    }
  }

  Future<void> _submitInventory() async {
    if (_selectedProductCode == null || _qtyController.text.isEmpty || _trayController.text.isEmpty || _locController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all inventory fields."), backgroundColor: Colors.redAccent));
      return;
    }

    setState(() => _isSubmitting = true);

    final payload = {
      "product_code": _selectedProductCode,
      "quantity": _qtyController.text,
      "tray_id": _trayController.text,
      "location_id": _locController.text,
      "user_id": "STORE_KEEPER"
    };

    try {
      // NEW: Fetch Secure Token
      String? token = await _storage.read(key: 'jwt_token');
      final headers = {
        "Content-Type": "application/json",
        if (token != null) "Authorization": "Bearer $token"
      };

      final response = await http.post(
        Uri.parse('$_baseUrl/inventory'), 
        headers: headers, 
        body: convert.jsonEncode(payload)
      );
      
      if (response.statusCode == 201) {
        widget.onInventoryAdded(); 
        _resetForm(successMessage: "Stock perfectly added to inventory!");
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Session expired. Please log in again."), backgroundColor: Colors.red));
      } else {
        final err = convert.jsonDecode(response.body);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err['error']), backgroundColor: Colors.redAccent));
      }
    } catch (e) {
      // OFFLINE MODE: Save the payload permanently to the device's hard drive
      await _offlineBox.add(payload);
      
      // Force UI to update so the Sync button appears immediately
      setState(() {}); 
      _resetForm(successMessage: "You are offline! Stock saved securely to device.");
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _syncOfflineQueue() async {
    if (_offlineBox.isEmpty) return;
    int synced = 0;
    
    // NEW: Fetch Secure Token once for the entire sync queue
    String? token = await _storage.read(key: 'jwt_token');
    final headers = {
      "Content-Type": "application/json",
      if (token != null) "Authorization": "Bearer $token"
    };
    
    // Get all the unique keys for the items currently stored on the device
    final keys = _offlineBox.keys.toList();

    for (var key in keys) {
      // Fetch the exact payload using its key
      final payload = _offlineBox.get(key); 
      
      try {
        final res = await http.post(
          Uri.parse('$_baseUrl/inventory'), 
          headers: headers, 
          body: convert.jsonEncode(payload)
        );
        
        if (res.statusCode == 201) {
          synced++;
          // CRITICAL: Only delete it from the local device if Postgres confirmed it!
          await _offlineBox.delete(key); 
        } else if (res.statusCode == 401 || res.statusCode == 403) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Sync stopped: Session expired."), backgroundColor: Colors.red));
          break; // Stop syncing if unauthorized
        }
      } catch (e) {
        // If it fails again (still offline), we do nothing. It stays safely in the box.
        continue;
      }
    }
    
    if (mounted) {
      setState(() {});
      if (synced > 0) widget.onInventoryAdded(); // Refresh background UI
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text("Synced $synced offline records. ${_offlineBox.length} remaining."), 
        backgroundColor: synced > 0 ? Colors.green : Colors.orange
      ));
    }
  }

  void _resetForm({required String successMessage}) {
    _searchController.clear();
    _qtyController.clear();
    _trayController.clear();
    _locController.clear();
    setState(() {
      _searchResults = [];
      _selectedProductCode = null;
    });
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(successMessage), backgroundColor: successMessage.contains('offline') ? Colors.blue : Colors.green));
  }

  @override
  Widget build(BuildContext context) {
    bool isMobile = MediaQuery.of(context).size.width < 800;

    return Center(
      child: SizedBox(
        width: 800,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 16,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Add Inventory", style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.textMain(widget.isDark), letterSpacing: -1)),
                      const SizedBox(height: 8),
                      Text("Scan a barcode to assign physical stock.", style: TextStyle(color: AppColors.textMuted(widget.isDark), fontSize: 14, fontWeight: FontWeight.w500)),
                    ],
                  ),
                  if (_offlineBox.isNotEmpty)
                    ElevatedButton.icon(
                      icon: const Icon(Icons.cloud_sync_rounded, color: Colors.white),
                      label: Text("Sync ${_offlineBox.length} Offline", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, shape: const StadiumBorder()),
                      onPressed: _syncOfflineQueue,
                    )
                ],
              ),
              const SizedBox(height: 32),
              
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface(widget.isDark),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border(widget.isDark).withOpacity(0.5)),
                  boxShadow: AppDesign.softShadow,
                ),
                padding: EdgeInsets.all(isMobile ? 24.0 : 32.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("1. Locate Product", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary)),
                    const SizedBox(height: 20),
                    Flex(
                      direction: isMobile ? Axis.vertical : Axis.horizontal,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: isMobile ? 0 : 1,
                          child: TextField(
                            controller: _searchController,
                            style: TextStyle(color: AppColors.textMain(widget.isDark)),
                            decoration: InputDecoration(
                              labelText: 'Scan Barcode / SKU',
                              prefixIcon: Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary),
                            ),
                            onSubmitted: (_) => _resolveBarcode(),
                          ),
                        ),
                        SizedBox(width: isMobile ? 0 : 16, height: isMobile ? 12 : 0),
                        SizedBox(
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _isSearching ? null : _resolveBarcode,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary, 
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: _isSearching ? const CircularProgressIndicator(color: Colors.white) : const Text("Find Match"),
                          ),
                        )
                      ],
                    ),
                    
                    if (_searchResults.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.05), 
                          borderRadius: BorderRadius.circular(16), 
                          border: Border.all(color: AppColors.primary.withOpacity(0.2))
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_searchResults.length > 1) ...[
                              Row(
                                children: [
                                  const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text("Multiple variants found. Select one.", style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark)))),
                                ],
                              ),
                              const SizedBox(height: 16),
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                value: _selectedProductCode,
                                dropdownColor: AppColors.surface(widget.isDark),
                                style: TextStyle(color: AppColors.textMain(widget.isDark)),
                                decoration: const InputDecoration(labelText: 'Select Specific Variant *'),
                                items: _searchResults.map<DropdownMenuItem<String>>((p) {
                                  String label = "${p['product_name']} | ${p['color']} | ${p['size'] ?? 'N/A'}";
                                  return DropdownMenuItem<String>(
                                    value: p['product_code'].toString(), 
                                    child: Text(label, overflow: TextOverflow.ellipsis)
                                  );
                                }).toList(),
                                onChanged: (val) => setState(() => _selectedProductCode = val),
                              ),
                            ] else ...[
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.check_circle_rounded, color: Colors.green, size: 28),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          _searchResults.first['product_name'] ?? 'Unknown Product',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 18,
                                            color: AppColors.textMain(widget.isDark),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  const Divider(),
                                  const SizedBox(height: 16),
                                  _buildProductDetailRow("SKU", _searchResults.first['sku']),
                                  _buildProductDetailRow("Brand", _searchResults.first['brand']),
                                  _buildProductDetailRow("Category", "${_searchResults.first['category_id']} / ${_searchResults.first['sub_category_id']}"),
                                  _buildProductDetailRow("MRP", "₹${_searchResults.first['mrp']}"),
                                ],
                              ),
                            ]
                          ],
                        ),
                      )
                    ]
                  ],
                ),
              ),
              const SizedBox(height: 24),

              Opacity(
                opacity: _selectedProductCode == null ? 0.5 : 1.0,
                child: AbsorbPointer(
                  absorbing: _selectedProductCode == null,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface(widget.isDark),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.border(widget.isDark).withOpacity(0.5)),
                      boxShadow: AppDesign.softShadow,
                    ),
                    padding: EdgeInsets.all(isMobile ? 24.0 : 32.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("2. Physical Allocation", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary)),
                        const SizedBox(height: 20),
                        Flex(
                          direction: isMobile ? Axis.vertical : Axis.horizontal,
                          children: [
                            Expanded(flex: isMobile ? 0 : 1, child: TextField(controller: _qtyController, style: TextStyle(color: AppColors.textMain(widget.isDark)), keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Qty *', prefixIcon: Icon(Icons.add_shopping_cart_rounded)))),
                            SizedBox(width: isMobile ? 0 : 16, height: isMobile ? 12 : 0),
                            Expanded(flex: isMobile ? 0 : 1, child: TextField(controller: _trayController, style: TextStyle(color: AppColors.textMain(widget.isDark)), decoration: const InputDecoration(labelText: 'Tray ID *', prefixIcon: Icon(Icons.layers_outlined)))),
                            SizedBox(width: isMobile ? 0 : 16, height: isMobile ? 12 : 0),
                            Expanded(flex: isMobile ? 0 : 1, child: TextField(controller: _locController, style: TextStyle(color: AppColors.textMain(widget.isDark)), decoration: const InputDecoration(labelText: 'Loc ID *', prefixIcon: Icon(Icons.location_on_outlined)))),
                          ],
                        ),
                        const SizedBox(height: 40),
                        SizedBox(
                          width: double.infinity,
                          height: 60,
                          child: ElevatedButton(
                            onPressed: _isSubmitting ? null : _submitInventory,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              shape: const StadiumBorder(),
                            ),
                            child: _isSubmitting 
                              ? const CircularProgressIndicator(color: Colors.white)
                              : const Text('Confirm Intake', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          ),
                        )
                      ],
                    ),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductDetailRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(
              "$label:",
              style: TextStyle(
                color: AppColors.textMuted(widget.isDark),
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value?.toString() ?? 'N/A',
              style: TextStyle(
                color: AppColors.textMain(widget.isDark),
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
