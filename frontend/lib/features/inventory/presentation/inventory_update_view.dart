import 'dart:convert' as convert;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../../../core/demo/demo_store.dart';
import '../../../core/utils/feedback_utils.dart';
import '../../../core/theme/app_theme.dart';

class InventoryUpdateView extends StatefulWidget {
  final bool isDark;
  final VoidCallback onInventoryAdded;

  const InventoryUpdateView({
    super.key,
    required this.isDark,
    required this.onInventoryAdded,
  });

  @override
  State<InventoryUpdateView> createState() => _InventoryUpdateViewState();
}

class _InventoryUpdateViewState extends State<InventoryUpdateView> {
  final String _baseUrl = AppConfig.baseUrl;
  final _storage = const FlutterSecureStorage();

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _qtyController = TextEditingController();
  final TextEditingController _trayController = TextEditingController();
  final TextEditingController _locController = TextEditingController();

  List<dynamic> _searchResults = [];
  Map<String, dynamic>? _selectedProduct;
  String? _selectedProductCode;
  bool _isSearching = false;
  bool _isSubmitting = false;

  final _offlineBox = Hive.box('offline_inventory');

  @override
  void dispose() {
    _searchController.dispose();
    _qtyController.dispose();
    _trayController.dispose();
    _locController.dispose();
    super.dispose();
  }

  Future<void> _resolveBarcode() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isSearching = true;
      _searchResults = [];
      _selectedProduct = null;
      _selectedProductCode = null;
    });

    try {
      if (DemoStore.instance.isDemoMode) {
        final q = query.toLowerCase();
        final data = DemoStore.instance.products.where((p) {
          return (p['gtin'] ?? '').toString().toLowerCase().contains(q) ||
              (p['sku'] ?? '').toString().toLowerCase().contains(q) ||
              (p['product_code'] ?? '').toString().toLowerCase().contains(q) ||
              (p['product_name'] ?? '').toString().toLowerCase().contains(q);
        }).toList();
        setState(() {
          _searchResults = data;
          if (_searchResults.length == 1) {
            _selectedProduct = Map<String, dynamic>.from(_searchResults.first);
            _selectedProductCode = _selectedProduct!['product_code']?.toString();
          }
        });
        if (data.isEmpty && mounted) {
          AppFeedback.showWarning(context, "No product found matching '$query'.");
        }
        return;
      }

      final token = await _storage.read(key: 'jwt_token');
      final headers = {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

      final response = await http.get(
        Uri.parse('$_baseUrl/products/search?query=${Uri.encodeComponent(query)}'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = convert.jsonDecode(response.body);
        setState(() {
          _searchResults = data;
          if (_searchResults.length == 1) {
            _selectedProduct = _searchResults.first as Map<String, dynamic>;
            _selectedProductCode = _selectedProduct!['product_code']?.toString();
          }
        });

        if (data.isEmpty && mounted) {
          AppFeedback.showWarning(context, "No product found matching '$query'.");
        }
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        if (mounted) AppFeedback.showError(context, "Session expired. Please log in again.");
      }
    } catch (_) {
      if (mounted) {
        AppFeedback.showError(context, "Connection failed. Please check network connection.");
      }
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _submitInventory() async {
    if (_selectedProductCode == null ||
        _qtyController.text.trim().isEmpty ||
        _trayController.text.trim().isEmpty ||
        _locController.text.trim().isEmpty) {
      AppFeedback.showError(context, "Please complete all allocation fields.");
      return;
    }

    final qty = int.tryParse(_qtyController.text.trim());
    if (qty == null || qty <= 0) {
      AppFeedback.showError(context, "Please enter a valid positive quantity.");
      return;
    }

    setState(() => _isSubmitting = true);

    final payload = {
      "product_code": _selectedProductCode,
      "quantity": qty.toString(),
      "tray_id": _trayController.text.trim(),
      "location_id": _locController.text.trim(),
      "user_id": "STORE_KEEPER"
    };

    try {
      if (DemoStore.instance.isDemoMode) {
        DemoStore.instance.allocateStock(
          _selectedProductCode!,
          qty,
          _trayController.text.trim(),
          _locController.text.trim(),
        );
        widget.onInventoryAdded();
        _resetForm(successMessage: "Stock assigned successfully (Live Demo)!");
        return;
      }

      final token = await _storage.read(key: 'jwt_token');
      final headers = {
        "Content-Type": "application/json",
        if (token != null) "Authorization": "Bearer $token"
      };

      final response = await http.post(
        Uri.parse('$_baseUrl/inventory'),
        headers: headers,
        body: convert.jsonEncode(payload),
      );

      if (response.statusCode == 201) {
        widget.onInventoryAdded();
        _resetForm(successMessage: "Stock assigned successfully to inventory!");
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        if (mounted) AppFeedback.showError(context, "Session expired. Please log in again.");
      } else {
        final err = convert.jsonDecode(response.body);
        if (mounted) AppFeedback.showError(context, err['error'] ?? "Stock allocation failed.");
      }
    } catch (_) {
      // Local fallback for offline mode
      await _offlineBox.add(payload);
      setState(() {});
      _resetForm(successMessage: "Network offline: Intake queued securely on device.");
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _syncOfflineQueue() async {
    if (_offlineBox.isEmpty) return;
    int synced = 0;

    final token = await _storage.read(key: 'jwt_token');
    final headers = {
      "Content-Type": "application/json",
      if (token != null) "Authorization": "Bearer $token"
    };

    final keys = _offlineBox.keys.toList();

    for (var key in keys) {
      final payload = _offlineBox.get(key);
      try {
        final res = await http.post(
          Uri.parse('$_baseUrl/inventory'),
          headers: headers,
          body: convert.jsonEncode(payload),
        );

        if (res.statusCode == 201) {
          synced++;
          await _offlineBox.delete(key);
        } else if (res.statusCode == 401 || res.statusCode == 403) {
          if (mounted) AppFeedback.showError(context, "Sync halted: Session expired.");
          break;
        }
      } catch (_) {
        continue;
      }
    }

    if (mounted) {
      setState(() {});
      if (synced > 0) widget.onInventoryAdded();
      final msg = "Synced $synced offline intake records. ${_offlineBox.length} queued.";
      if (synced > 0) {
        AppFeedback.showSuccess(context, msg);
      } else {
        AppFeedback.showWarning(context, msg);
      }
    }
  }

  void _resetForm({required String successMessage}) {
    _searchController.clear();
    _qtyController.clear();
    _trayController.clear();
    _locController.clear();
    setState(() {
      _searchResults = [];
      _selectedProduct = null;
      _selectedProductCode = null;
    });
    if (mounted) {
      if (successMessage.contains('offline')) {
        AppFeedback.showWarning(context, successMessage);
      } else {
        AppFeedback.showSuccess(context, successMessage);
      }
    }
  }

  void _addQuickQty(int delta) {
    int current = int.tryParse(_qtyController.text) ?? 0;
    int next = current + delta;
    if (next < 1) next = 1;
    setState(() {
      _qtyController.text = next.toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final isMobile = MediaQuery.of(context).size.width < 900;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: SingleChildScrollView(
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
                              child: Icon(Icons.move_to_inbox_rounded, color: AppColors.primary(isDark), size: 22),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                "Stock Inbound & Receiving",
                                style: AppColors.h1(isDark).copyWith(fontSize: isMobile ? 20 : 26),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "Scan barcodes or search SKUs to allocate physical stock to warehouse bins & trays.",
                          style: AppColors.muted(isDark),
                        ),
                      ],
                    ),
                  ),
                  if (_offlineBox.isNotEmpty)
                    ElevatedButton.icon(
                      onPressed: _syncOfflineQueue,
                      icon: const Icon(Icons.cloud_sync_rounded, color: Colors.white, size: 18),
                      label: Text(
                        "Sync (${_offlineBox.length})",
                        style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.amber500,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                ],
              ).animate().fadeIn(duration: 350.ms).slideY(begin: -0.05, end: 0),

              const SizedBox(height: 28),

              // STEP 1 CARD: Scan & Identification
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface(isDark),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _selectedProductCode != null
                        ? AppColors.emerald500.withValues(alpha: 0.6)
                        : AppColors.border(isDark),
                    width: _selectedProductCode != null ? 1.5 : 1,
                  ),
                  boxShadow: AppDesign.cardShadow(isDark),
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: _selectedProductCode != null ? AppColors.emerald500 : AppColors.primary(isDark),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Icon(
                              _selectedProductCode != null ? Icons.check_rounded : Icons.search_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          "1. Identify Catalog Item",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textMain(isDark),
                          ),
                        ),
                        if (_selectedProductCode != null) ...[
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.emerald500.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              "Matched",
                              style: TextStyle(
                                color: AppColors.emerald500,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Search input & button
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            style: TextStyle(color: AppColors.textMain(isDark), fontWeight: FontWeight.w600),
                            decoration: InputDecoration(
                              labelText: "Scan Barcode / Enter SKU / Product Name",
                              hintText: "e.g. 8901234567890 or P001",
                              prefixIcon: Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary(isDark)),
                              suffixIcon: _searchController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear_rounded, size: 18),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() {
                                          _searchResults = [];
                                          _selectedProduct = null;
                                          _selectedProductCode = null;
                                        });
                                      },
                                    )
                                  : null,
                            ),
                            onSubmitted: (_) => _resolveBarcode(),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: _isSearching ? null : _resolveBarcode,
                            icon: _isSearching
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                  )
                                : const Icon(Icons.search_rounded, size: 20),
                            label: Text(_isSearching ? "Searching..." : "Lookup"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary(isDark),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Search Results / Product Info Display
                    if (_searchResults.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      if (_searchResults.length > 1) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.amber500.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.amber500.withValues(alpha: 0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.info_outline_rounded, color: AppColors.amber500, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    "Multiple variants found (${_searchResults.length}). Select one:",
                                    style: TextStyle(
                                      color: AppColors.textMain(isDark),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                value: _selectedProductCode,
                                dropdownColor: AppColors.surface(isDark),
                                style: TextStyle(color: AppColors.textMain(isDark)),
                                decoration: const InputDecoration(labelText: "Select Specific Variant *"),
                                items: _searchResults.map<DropdownMenuItem<String>>((p) {
                                  final name = p['product_name'] ?? 'Item';
                                  final sku = p['sku'] ?? 'N/A';
                                  final color = p['color'] ?? '';
                                  final size = p['size'] ?? '';
                                  return DropdownMenuItem<String>(
                                    value: p['product_code'].toString(),
                                    child: Text(
                                      "$name ($sku) ${color.isNotEmpty ? '• $color' : ''} ${size.isNotEmpty ? '• $size' : ''}",
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  setState(() {
                                    _selectedProductCode = val;
                                    _selectedProduct = _searchResults.firstWhere(
                                      (p) => p['product_code'].toString() == val,
                                      orElse: () => null,
                                    );
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      ],

                      if (_selectedProduct != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border(isDark)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary(isDark).withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Center(
                                      child: Icon(Icons.inventory_2_rounded, color: AppColors.primary(isDark), size: 26),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _selectedProduct!['product_name'] ?? 'Product',
                                          style: TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textMain(isDark),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: isDark ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0),
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                "SKU: ${_selectedProduct!['sku'] ?? 'N/A'}",
                                                style: const TextStyle(
                                                  fontFamily: 'monospace',
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              "• Brand: ${_selectedProduct!['brand'] ?? 'General'}",
                                              style: TextStyle(fontSize: 12, color: AppColors.textMuted(isDark)),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        "₹${_selectedProduct!['mrp'] ?? '0.00'}",
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.primary(isDark),
                                        ),
                                      ),
                                      Text(
                                        "Unit MRP",
                                        style: TextStyle(fontSize: 11, color: AppColors.textMuted(isDark)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              const Divider(height: 1),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 20,
                                runSpacing: 8,
                                children: [
                                  _infoChip("Category", "${_selectedProduct!['category_id'] ?? 'General'}"),
                                  _infoChip("Color", "${_selectedProduct!['color'] ?? 'Standard'}"),
                                  _infoChip("Size", "${_selectedProduct!['size'] ?? 'Universal'}"),
                                  _infoChip("Cost", "₹${_selectedProduct!['cost'] ?? '0.00'}"),
                                ],
                              ),
                            ],
                          ),
                        ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.05, end: 0),
                      ],
                    ],
                  ],
                ),
              ).animate().fadeIn(duration: 400.ms, delay: 100.ms),

              const SizedBox(height: 24),

              // STEP 2 CARD: Physical Allocation & Intake
              AnimatedOpacity(
                duration: const Duration(milliseconds: 250),
                opacity: _selectedProductCode == null ? 0.45 : 1.0,
                child: AbsorbPointer(
                  absorbing: _selectedProductCode == null,
                  child: Container(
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
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: AppColors.primary(isDark),
                                shape: BoxShape.circle,
                              ),
                              child: const Center(
                                child: Icon(Icons.archive_rounded, color: Colors.white, size: 16),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              "2. Physical Bin & Tray Intake",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textMain(isDark),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Form inputs
                        Flex(
                          direction: isMobile ? Axis.vertical : Axis.horizontal,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: isMobile ? 0 : 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  TextField(
                                    controller: _qtyController,
                                    keyboardType: TextInputType.number,
                                    style: TextStyle(color: AppColors.textMain(isDark), fontWeight: FontWeight.w700),
                                    decoration: InputDecoration(
                                      labelText: "Intake Units *",
                                      hintText: "Enter count",
                                      prefixIcon: Icon(Icons.add_shopping_cart_rounded, color: AppColors.primary(isDark)),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 6,
                                    children: [1, 5, 10, 25, 50, 100].map((delta) {
                                      return ActionChip(
                                        label: Text("+$delta", style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                        backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                                        labelStyle: TextStyle(color: AppColors.primary(isDark)),
                                        side: BorderSide(color: AppColors.border(isDark)),
                                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                                        onPressed: () => _addQuickQty(delta),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: isMobile ? 0 : 16, height: isMobile ? 16 : 0),
                            Expanded(
                              flex: isMobile ? 0 : 2,
                              child: TextField(
                                controller: _trayController,
                                style: TextStyle(color: AppColors.textMain(isDark), fontWeight: FontWeight.w600),
                                decoration: InputDecoration(
                                  labelText: "Tray / Shelf ID *",
                                  hintText: "e.g. TRAY-A1",
                                  prefixIcon: Icon(Icons.layers_outlined, color: AppColors.primary(isDark)),
                                ),
                              ),
                            ),
                            SizedBox(width: isMobile ? 0 : 16, height: isMobile ? 16 : 0),
                            Expanded(
                              flex: isMobile ? 0 : 2,
                              child: TextField(
                                controller: _locController,
                                style: TextStyle(color: AppColors.textMain(isDark), fontWeight: FontWeight.w600),
                                decoration: InputDecoration(
                                  labelText: "Warehouse Zone *",
                                  hintText: "e.g. ZONE-MAIN",
                                  prefixIcon: Icon(Icons.location_on_outlined, color: AppColors.primary(isDark)),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 32),

                        // Action Buttons
                        Row(
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _resetForm(successMessage: ""),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text("Reset"),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.textMuted(isDark),
                                side: BorderSide(color: AppColors.border(isDark)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: SizedBox(
                                height: 52,
                                child: ElevatedButton.icon(
                                  onPressed: _isSubmitting ? null : _submitInventory,
                                  icon: _isSubmitting
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                                        )
                                      : const Icon(Icons.check_circle_rounded, size: 20),
                                  label: Text(
                                    _isSubmitting ? "Allocating Stock..." : "Confirm Intake & Post to Ledger",
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.emerald500,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                    elevation: 2,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ).animate().fadeIn(duration: 400.ms, delay: 200.ms),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoChip(String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "$label: ",
          style: TextStyle(
            color: AppColors.textMuted(widget.isDark),
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: AppColors.textMain(widget.isDark),
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

