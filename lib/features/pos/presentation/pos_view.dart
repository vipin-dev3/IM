import 'dart:convert' as convert;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/file_export.dart';
import '../../../core/config/app_config.dart';
import '../../../core/demo/demo_store.dart';
import '../../../core/utils/feedback_utils.dart';
import '../../auth/services/auth_service.dart';
import '../../customers/services/customer_service.dart';

class PosView extends StatefulWidget {
  final bool isDark;
  final VoidCallback? onCheckoutComplete;
  final AuthService authService;

  const PosView({
    super.key, 
    required this.isDark,
    this.onCheckoutComplete,
    required this.authService,
  });

  @override
  State<PosView> createState() => _PosViewState();
}

class _PosViewState extends State<PosView> {
  final String _baseUrl = AppConfig.baseUrl;
  final _storage = const FlutterSecureStorage();

  final TextEditingController _scanCtrl = TextEditingController();
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _custNameCtrl = TextEditingController();
  final TextEditingController _custPhoneCtrl = TextEditingController();

  final _cart = <Map<String, dynamic>>[];
  final _customerService = CustomerService();
  List<dynamic> _catalogProducts = [];
  List<Map<String, dynamic>> _savedCustomers = [];
  int? _selectedCustomerRefId;
  bool _isLoading = false;
  bool _isCatalogLoading = false;
  String _selectedCategory = "All";
  double _appliedDiscountPercent = 0.0;
  String _paymentMethod = 'CASH';

  final FocusNode _scanFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _fetchCatalogProducts();
    _fetchSavedCustomers();
  }

  Future<void> _fetchSavedCustomers() async {
    try {
      final list = await _customerService.getCustomers();
      if (mounted) {
        setState(() => _savedCustomers = list);
      }
    } catch (_) {
      // Optional enrichment
    }
  }

  Future<void> _fetchCatalogProducts() async {
    if (DemoStore.instance.isDemoMode) {
      if (mounted) {
        setState(() {
          _catalogProducts = List<dynamic>.from(DemoStore.instance.products);
          _isCatalogLoading = false;
        });
      }
      return;
    }

    setState(() => _isCatalogLoading = true);
    try {
      final token = await _storage.read(key: 'jwt_token');
      final response = await http.get(
        Uri.parse('$_baseUrl/products'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        if (mounted) {
          setState(() {
            _catalogProducts = convert.jsonDecode(response.body);
            _isCatalogLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isCatalogLoading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isCatalogLoading = false);
    }
  }

  Future<void> _scanProduct(String code) async {
    if (code.trim().isEmpty) return;
    setState(() => _isLoading = true);

    try {
      if (DemoStore.instance.isDemoMode) {
        final q = code.trim().toLowerCase();
        final match = DemoStore.instance.products.where((p) {
          return (p['sku'] ?? '').toString().toLowerCase() == q ||
              (p['gtin'] ?? '').toString().toLowerCase() == q ||
              (p['product_code'] ?? '').toString().toLowerCase() == q;
        }).toList();
        if (match.isNotEmpty) {
          _addProductToCart(Map<String, dynamic>.from(match.first));
          _scanCtrl.clear();
        } else {
          _showError('Product not found in demo catalog');
        }
        return;
      }

      final token = await _storage.read(key: 'jwt_token');
      final headers = {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

      final response = await http.get(
        Uri.parse('$_baseUrl/pos/scan/${Uri.encodeComponent(code.trim())}'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final product = Map<String, dynamic>.from(convert.jsonDecode(response.body));
        _addProductToCart(product);
        _scanCtrl.clear();
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        _showError('Session expired. Please sign in again.');
      } else {
        _showError(_errorFromResponse(response.body, fallback: 'Product not found in catalog'));
      }
    } catch (_) {
      _showError('Connection failed.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _addProductToCart(Map<String, dynamic> product) {
    final availableStock = int.tryParse(product['total_quantity']?.toString() ?? '') 
                        ?? int.tryParse(product['quantity']?.toString() ?? '') 
                        ?? int.tryParse(product['stock']?.toString() ?? '') 
                        ?? 0;

    if (availableStock <= 0) {
      _showError('Item is currently out of stock');
      return;
    }

    final code = product['product_code'] ?? product['sku'] ?? product['id']?.toString();
    final existingIndex = _cart.indexWhere((item) => (item['product_code'] == code || item['sku'] == code));

    setState(() {
      if (existingIndex >= 0) {
        if (_cart[existingIndex]['qty'] < availableStock) {
          _cart[existingIndex]['qty'] += 1;
        } else {
          _showError('Cannot exceed available inventory ($availableStock)');
        }
      } else {
        _cart.add({
          ...product,
          'id': product['id'] ?? product['product_id'] ?? product['product_code'],
          'product_code': product['product_code'] ?? product['sku'] ?? '',
          'sku': product['sku'] ?? product['product_code'] ?? '',
          'qty': 1,
          'stock': availableStock,
          'discount': _appliedDiscountPercent,
          'mrp': double.tryParse(product['mrp']?.toString() ?? '') ?? 0.0,
          'gst_rate': double.tryParse(product['gst_rate']?.toString() ?? '') ?? 0.0,
        });
      }
    });
  }

  void _updateItemQuantity(int index, int delta) {
    setState(() {
      final current = _cart[index]['qty'] as int;
      final stock = _stockOf(_cart[index]);
      final next = current + delta;

      if (next <= 0) {
        _cart.removeAt(index);
      } else if (next > stock) {
        _showError('Cannot exceed stock ($stock units)');
      } else {
        _cart[index]['qty'] = next;
      }
    });
  }

  void _applyGlobalDiscount(double percent) {
    setState(() {
      _appliedDiscountPercent = percent;
      for (var item in _cart) {
        item['discount'] = percent;
      }
    });
  }

  void _openCheckoutDialog() {
    if (_cart.isEmpty) {
      _showError('Cart is empty. Add items first.');
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => _PaymentModal(
        isDark: widget.isDark,
        grandTotal: _grandTotal,
        initialPaymentMethod: _paymentMethod,
        onConfirmPayment: (method, tenderedAmount) {
          _paymentMethod = method;
          _processCheckout(tenderedAmount);
        },
      ),
    );
  }

  Future<void> _processCheckout(double? tenderedAmount) async {
    setState(() => _isLoading = true);

    final payload = {
      'customer_id': _custNameCtrl.text.trim().isEmpty
          ? 'Walk-in'
          : (_custPhoneCtrl.text.trim().isEmpty ? _custNameCtrl.text.trim() : '${_custNameCtrl.text.trim()} (${_custPhoneCtrl.text.trim()})'),
      if (_selectedCustomerRefId != null) 'customer_ref_id': _selectedCustomerRefId,
      'payment_method': _paymentMethod,
      'total_amount': _grandTotal,
      'items': _cart.map((item) {
        return {
          'id': item['id'],
          'product_code': item['product_code'],
          'sku': item['sku'],
          'product_name': item['product_name'],
          'category': item['category_id'] ?? item['category'] ?? '',
          'sub_category': item['sub_category_id'] ?? item['sub_category'] ?? '',
          'power': item['power'] ?? '',
          'mrp': item['mrp'],
          'discount': item['discount'],
          'gst_rate': item['gst_rate'],
          'qty': item['qty'],
        };
      }).toList(),
    };

    try {
      if (DemoStore.instance.isDemoMode) {
        final data = DemoStore.instance.createDemoInvoice(
          items: _cart.map((e) => Map<String, dynamic>.from(e)).toList(),
          customerId: _custNameCtrl.text.trim().isEmpty ? 'Walk-in' : _custNameCtrl.text.trim(),
          paymentMethod: _paymentMethod,
          customerRefId: _selectedCustomerRefId,
        );
        _showSuccessBill(
          data['invoice_id'].toString(),
          data['total'],
          data['store_name']?.toString(),
          tenderedAmount,
        );
        widget.onCheckoutComplete?.call();
        setState(() {
          _cart.clear();
          _custNameCtrl.clear();
          _custPhoneCtrl.clear();
          _selectedCustomerRefId = null;
          _appliedDiscountPercent = 0.0;
        });
        _fetchCatalogProducts();
        _fetchSavedCustomers();
        return;
      }

      var response = await http.post(
        Uri.parse('$_baseUrl/pos/checkout'),
        headers: await _authHeaders(),
        body: convert.jsonEncode(payload),
      );

      if (response.statusCode == 401 || response.statusCode == 403) {
        final success = await widget.authService.refreshSession();
        if (success) {
          response = await http.post(
            Uri.parse('$_baseUrl/pos/checkout'),
            headers: await _authHeaders(),
            body: convert.jsonEncode(payload),
          );
        }
      }

      if (response.statusCode == 201) {
        final data = convert.jsonDecode(response.body);
        _showSuccessBill(
          data['invoice_id'].toString(), 
          data['total'], 
          data['store_name']?.toString(),
          tenderedAmount,
        );
        
        if (widget.onCheckoutComplete != null) {
          widget.onCheckoutComplete!();
        }

        setState(() {
          _cart.clear();
          _custNameCtrl.clear();
          _custPhoneCtrl.clear();
          _appliedDiscountPercent = 0.0;
        });

        _fetchCatalogProducts();
      } else {
        _showError(_errorFromResponse(response.body, fallback: 'Failed to generate bill.'));
      }
    } catch (_) {
      _showError('Failed to process checkout transaction.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  double get _subtotal => _cart.fold(0.0, (sum, item) => sum + (_discountedUnitPrice(item) * _qtyOf(item)));
  double get _taxTotal => _cart.fold(0.0, (sum, item) => sum + (_discountedUnitPrice(item) * (_rateOf(item) / 100) * _qtyOf(item)));
  double get _grandTotal => _subtotal + _taxTotal;

  double _discountedUnitPrice(Map<String, dynamic> item) {
    final mrp = _moneyOf(item['mrp']);
    final discountPercent = _moneyOf(item['discount']).clamp(0.0, 100.0);
    return mrp * (1 - (discountPercent / 100));
  }

  double _moneyOf(dynamic value) => value is num ? value.toDouble() : double.tryParse(value.toString()) ?? 0.0;
  double _rateOf(Map<String, dynamic> item) => _moneyOf(item['gst_rate']);
  int _qtyOf(Map<String, dynamic> item) => item['qty'] is int ? item['qty'] : int.tryParse(item['qty'].toString()) ?? 0;
  int _stockOf(Map<String, dynamic> item) => item['stock'] is int ? item['stock'] : int.tryParse(item['stock'].toString()) ?? 0;

  String _errorFromResponse(String body, {required String fallback}) {
    try {
      final decoded = convert.jsonDecode(body);
      return decoded['error']?.toString() ?? fallback;
    } catch (_) {
      return fallback;
    }
  }

  Future<void> _downloadInvoice(String invoiceId, {bool asPdf = true}) async {
    try {
      if (DemoStore.instance.isDemoMode) {
        final match = DemoStore.instance.invoices.firstWhere(
          (i) => i['invoice_id'].toString() == invoiceId,
          orElse: () => <String, dynamic>{},
        );
        final html = DemoStore.instance.buildClientInvoiceHtml(match);
        final path = await downloadExportFile(
          fileName: 'invoice-$invoiceId.html',
          bytes: convert.utf8.encode(html),
          mimeType: 'text/html',
        );
        if (!mounted) return;
        AppFeedback.showActionSuccess(
          context,
          'Demo Receipt saved: $path',
          label: 'OPEN',
          onPressed: () => OpenFilex.open(path),
        );
        return;
      }

      final endpoint = asPdf ? 'pdf' : 'download';
      final response = await _getWithAuth('$_baseUrl/invoices/${Uri.encodeComponent(invoiceId)}/$endpoint');
      if (response.statusCode != 200) {
        _showError('Could not download invoice.');
        return;
      }

      final extension = asPdf ? 'pdf' : 'html';
      final mimeType = asPdf ? 'application/pdf' : 'text/html';

      final path = await downloadExportFile(
        fileName: 'invoice-$invoiceId.$extension',
        bytes: response.bodyBytes,
        mimeType: mimeType,
      );
      if (!mounted) return;
      AppFeedback.showActionSuccess(
        context, 
        'Tax Invoice saved: $path', 
        label: 'OPEN', 
        onPressed: () => OpenFilex.open(path)
      );
    } catch (e) {
      _showError('Download failed: ${e.toString()}');
    }
  }

  Future<http.Response> _getWithAuth(String url) async {
    var response = await http.get(Uri.parse(url), headers: await _authHeaders());
    if (response.statusCode == 401 || response.statusCode == 403) {
      final success = await widget.authService.refreshSession();
      if (success) {
        response = await http.get(Uri.parse(url), headers: await _authHeaders());
      }
    }
    return response;
  }

  Future<Map<String, String>> _authHeaders() async {
    final token = await _storage.read(key: 'jwt_token');
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  void _showError(String msg) {
    if (!mounted) return;
    if (msg.contains('Connection') || msg.contains('failed')) {
      AppFeedback.showError(context, "Connection error. Please verify network status.");
    } else {
      AppFeedback.showError(context, msg);
    }
  }

  void _showSuccessBill(String invoiceId, dynamic total, String? storeName, double? tenderedAmount) {
    final billTotal = double.tryParse(total?.toString() ?? '') ?? _grandTotal;
    final change = (tenderedAmount != null && tenderedAmount > billTotal) 
        ? tenderedAmount - billTotal 
        : 0.0;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface(widget.isDark),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 54),
            ),
            const SizedBox(height: 18),
            Text(
              "Checkout Completed!",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: AppColors.textMain(widget.isDark),
              ),
            ),
            if (storeName != null) ...[
              const SizedBox(height: 4),
              Text(
                storeName,
                style: TextStyle(fontSize: 13, color: AppColors.textMuted(widget.isDark)),
              ),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.inputBg(widget.isDark),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Invoice Number", style: TextStyle(fontSize: 12, color: AppColors.textMuted(widget.isDark))),
                      Text("#$invoiceId", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Total Amount Paid", style: TextStyle(fontSize: 12, color: AppColors.textMuted(widget.isDark))),
                      Text(
                        "₹${billTotal.toStringAsFixed(2)}",
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.success),
                      ),
                    ],
                  ),
                  if (change > 0) ...[
                    const Divider(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Change Returned", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark))),
                        Text(
                          "₹${change.toStringAsFixed(2)}",
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.primaryVibrant),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text("Done", style: TextStyle(color: AppColors.textMuted(widget.isDark))),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.print_rounded, size: 18),
            label: const Text("Print / Download PDF", style: TextStyle(fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryVibrant,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => _downloadInvoice(invoiceId),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _scanCtrl.dispose();
    _searchCtrl.dispose();
    _custNameCtrl.dispose();
    _custPhoneCtrl.dispose();
    _scanFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 1050;

    return isDesktop
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left: Product Catalog Grid & Search
              Expanded(
                flex: 6,
                child: _buildCatalogPanel(),
              ),
              const SizedBox(width: 24),
              // Right: Glass Cart & Live Billing Ticket
              Expanded(
                flex: 4,
                child: _buildCartPanel(),
              ),
            ],
          )
        : Column(
            children: [
              _buildCartPanel(),
              const SizedBox(height: 20),
              _buildCatalogPanel(),
            ],
          );
  }

  Widget _buildCatalogPanel() {
    final search = _searchCtrl.text.toLowerCase();
    final filtered = _catalogProducts.where((p) {
      final name = (p['product_name'] ?? '').toString().toLowerCase();
      final code = (p['product_code'] ?? '').toString().toLowerCase();
      final sku = (p['sku'] ?? '').toString().toLowerCase();
      final cat = (p['category'] ?? p['category_id'] ?? '').toString();

      final matchesSearch = search.isEmpty || name.contains(search) || code.contains(search) || sku.contains(search);
      final matchesCategory = _selectedCategory == "All" || cat.toLowerCase() == _selectedCategory.toLowerCase();

      return matchesSearch && matchesCategory;
    }).toList();

    // Extract unique categories
    final categories = ["All"];
    for (var p in _catalogProducts) {
      final cat = (p['category'] ?? p['category_id'])?.toString();
      if (cat != null && cat.isNotEmpty && !categories.contains(cat)) {
        categories.add(cat);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Search & Barcode Scan Bar
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface(widget.isDark),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border(widget.isDark).withValues(alpha: 0.7)),
            boxShadow: AppDesign.cardShadow(widget.isDark),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 6,
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(color: AppColors.textMain(widget.isDark), fontSize: 13),
                  decoration: InputDecoration(
                    hintText: "Search item name or code...",
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    filled: true,
                    fillColor: AppColors.inputBg(widget.isDark),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 4,
                child: TextField(
                  controller: _scanCtrl,
                  focusNode: _scanFocusNode,
                  onSubmitted: _scanProduct,
                  style: TextStyle(color: AppColors.textMain(widget.isDark), fontSize: 13),
                  decoration: InputDecoration(
                    hintText: "Scan Barcode ⏎",
                    prefixIcon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    filled: true,
                    fillColor: AppColors.inputBg(widget.isDark),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Category Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: categories.map((cat) {
              final isSelected = _selectedCategory == cat;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(cat),
                  selected: isSelected,
                  showCheckmark: false,
                  color: WidgetStateProperty.resolveWith((states) =>
                      states.contains(WidgetState.selected) ? AppColors.primaryVibrant : AppColors.surface(widget.isDark)),
                  side: BorderSide(
                    color: isSelected ? AppColors.primaryVibrant : AppColors.border(widget.isDark),
                  ),
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : AppColors.textMain(widget.isDark),
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    fontSize: 12,
                  ),
                  onSelected: (val) {
                    if (val) setState(() => _selectedCategory = cat);
                  },
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 16),

        // Catalog Grid
        _isCatalogLoading
            ? const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
            : filtered.isEmpty
                ? Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(48),
                    decoration: BoxDecoration(
                      color: AppColors.surface(widget.isDark),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border(widget.isDark).withValues(alpha: 0.5)),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.inventory_2_outlined, size: 48, color: AppColors.textMuted(widget.isDark)),
                        const SizedBox(height: 12),
                        Text(
                          "No matching catalog items",
                          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Try searching for another product or SKU code.",
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted(widget.isDark)),
                        ),
                      ],
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      int crossAxis = constraints.maxWidth > 800 ? 3 : (constraints.maxWidth > 500 ? 2 : 1);
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filtered.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxis,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          childAspectRatio: 1.55,
                        ),
                        itemBuilder: (ctx, i) {
                          final product = filtered[i];
                          final stock = int.tryParse(product['total_quantity']?.toString() ?? '') 
                                     ?? int.tryParse(product['quantity']?.toString() ?? '') 
                                     ?? 0;
                          final mrp = double.tryParse(product['mrp']?.toString() ?? '') ?? 0.0;
                          final isOutOfStock = stock <= 0;

                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: isOutOfStock ? null : () => _addProductToCart(product),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.surface(widget.isDark),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isOutOfStock 
                                      ? Colors.redAccent.withValues(alpha: 0.3)
                                      : AppColors.border(widget.isDark).withValues(alpha: 0.7),
                                ),
                                boxShadow: AppDesign.softShadow,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          product['product_name'] ?? 'Unnamed',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                            color: AppColors.textMain(widget.isDark),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: isOutOfStock
                                              ? Colors.redAccent.withValues(alpha: 0.12)
                                              : (stock <= 5
                                                  ? AppColors.accentAmber.withValues(alpha: 0.12)
                                                  : AppColors.success.withValues(alpha: 0.12)),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          isOutOfStock ? "Out" : "$stock left",
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: isOutOfStock
                                                ? Colors.redAccent
                                                : (stock <= 5 ? AppColors.accentAmber : AppColors.success),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        "SKU: ${product['sku'] ?? product['product_code'] ?? '-'}",
                                        style: TextStyle(fontSize: 10, color: AppColors.textMuted(widget.isDark)),
                                      ),
                                      Text(
                                        "₹${mrp.toStringAsFixed(0)}",
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.primaryVibrant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
      ],
    );
  }

  Widget _buildCartPanel() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surface(widget.isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border(widget.isDark).withValues(alpha: 0.7)),
        boxShadow: AppDesign.cardShadow(widget.isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Order Header with Clear Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.shopping_cart_rounded, color: AppColors.primaryVibrant, size: 20),
                  const SizedBox(width: 10),
                  Text(
                    "Order Ticket (${_cart.length})",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMain(widget.isDark),
                    ),
                  ),
                ],
              ),
              if (_cart.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() => _cart.clear()),
                  child: const Text("Clear Cart", style: TextStyle(color: Colors.redAccent, fontSize: 12)),
                ),
            ],
          ),

          const SizedBox(height: 16),

          if (_savedCustomers.isNotEmpty) ...[
            DropdownButtonFormField<int?>(
              initialValue: _selectedCustomerRefId,
              isExpanded: true,
              dropdownColor: AppColors.surface(widget.isDark),
              style: TextStyle(fontSize: 12, color: AppColors.textMain(widget.isDark)),
              decoration: InputDecoration(
                labelText: 'Quick Select Directory Customer (Optional)',
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                filled: true,
                fillColor: AppColors.inputBg(widget.isDark),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
              ),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('Walk-in / Custom Customer')),
                ..._savedCustomers.map((c) => DropdownMenuItem<int?>(
                  value: c['id'] as int,
                  child: Text('${c['name']} (${c['loyalty_points'] ?? 0} pts)', overflow: TextOverflow.ellipsis),
                )),
              ],
              onChanged: (val) {
                setState(() {
                  _selectedCustomerRefId = val;
                  if (val == null) {
                    _custNameCtrl.clear();
                    _custPhoneCtrl.clear();
                  } else {
                    final match = _savedCustomers.firstWhere((c) => c['id'] == val);
                    _custNameCtrl.text = match['name']?.toString() ?? '';
                    _custPhoneCtrl.text = match['phone']?.toString() ?? '';
                  }
                });
              },
            ),
            const SizedBox(height: 10),
          ],

          // Customer Walk-in / Phone fields
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _custNameCtrl,
                  style: TextStyle(fontSize: 12, color: AppColors.textMain(widget.isDark)),
                  decoration: InputDecoration(
                    hintText: "Customer Name (Optional)",
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    filled: true,
                    fillColor: AppColors.inputBg(widget.isDark),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _custPhoneCtrl,
                  keyboardType: TextInputType.phone,
                  style: TextStyle(fontSize: 12, color: AppColors.textMain(widget.isDark)),
                  decoration: InputDecoration(
                    hintText: "Phone Number",
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    filled: true,
                    fillColor: AppColors.inputBg(widget.isDark),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          const Divider(height: 1),

          // Cart Items List
          _cart.isEmpty
              ? Container(
                  height: 160,
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shopping_basket_outlined, size: 40, color: AppColors.textMuted(widget.isDark)),
                      const SizedBox(height: 8),
                      Text("Cart is empty", style: TextStyle(color: AppColors.textMuted(widget.isDark), fontSize: 13)),
                      Text("Scan barcode or tap a product to begin sale", style: TextStyle(color: AppColors.textMuted(widget.isDark), fontSize: 11)),
                    ],
                  ),
                )
              : ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _cart.length,
                    separatorBuilder: (context, index) => Divider(
                      height: 1,
                      color: AppColors.border(widget.isDark).withValues(alpha: 0.4),
                    ),
                    itemBuilder: (ctx, i) {
                      final item = _cart[i];
                      final unitPrice = _discountedUnitPrice(item);
                      final qty = _qtyOf(item);

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item['product_name'] ?? 'Item',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: AppColors.textMain(widget.isDark),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "₹${unitPrice.toStringAsFixed(2)} × $qty (GST ${item['gst_rate'] ?? 0}%)",
                                    style: TextStyle(fontSize: 11, color: AppColors.textMuted(widget.isDark)),
                                  ),
                                ],
                              ),
                            ),
                            // Quantity Controls Stepper
                            Row(
                              children: [
                                InkWell(
                                  onTap: () => _updateItemQuantity(i, -1),
                                  borderRadius: BorderRadius.circular(6),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: AppColors.inputBg(widget.isDark),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Icon(Icons.remove, size: 14),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  child: Text(
                                    "$qty",
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textMain(widget.isDark)),
                                  ),
                                ),
                                InkWell(
                                  onTap: () => _updateItemQuantity(i, 1),
                                  borderRadius: BorderRadius.circular(6),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: AppColors.inputBg(widget.isDark),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Icon(Icons.add, size: 14),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 14),
                            Text(
                              "₹${(unitPrice * qty).toStringAsFixed(2)}",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: AppColors.textMain(widget.isDark),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),

          const Divider(height: 1),
          const SizedBox(height: 14),

          // Quick Discount Selector Chips
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Discount:", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMuted(widget.isDark))),
              Row(
                children: [0.0, 5.0, 10.0, 15.0].map((d) {
                  final isSelected = _appliedDiscountPercent == d;
                  return Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: InkWell(
                      onTap: () => _applyGlobalDiscount(d),
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.accentEmerald : AppColors.inputBg(widget.isDark),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          "${d.toInt()}%",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isSelected ? Colors.white : AppColors.textMuted(widget.isDark),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Total Calculation Breakdown
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.inputBg(widget.isDark),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Subtotal", style: TextStyle(fontSize: 12, color: AppColors.textMuted(widget.isDark))),
                    Text("₹${_subtotal.toStringAsFixed(2)}", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark))),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Estimated GST Tax", style: TextStyle(fontSize: 12, color: AppColors.textMuted(widget.isDark))),
                    Text("₹${_taxTotal.toStringAsFixed(2)}", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark))),
                  ],
                ),
                const Divider(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Payable Amount",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMain(widget.isDark),
                      ),
                    ),
                    Text(
                      "₹${_grandTotal.toStringAsFixed(2)}",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primaryVibrant,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Checkout Button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryVibrant,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 3,
              ),
              onPressed: _isLoading || _cart.isEmpty ? null : _openCheckoutDialog,
              child: _isLoading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.payment_rounded, size: 20),
                        const SizedBox(width: 10),
                        Text(
                          "Charge ₹${_grandTotal.toStringAsFixed(2)}",
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// Payment Selection Modal
class _PaymentModal extends StatefulWidget {
  final bool isDark;
  final double grandTotal;
  final String initialPaymentMethod;
  final Function(String method, double? tenderedAmount) onConfirmPayment;

  const _PaymentModal({
    required this.isDark,
    required this.grandTotal,
    required this.initialPaymentMethod,
    required this.onConfirmPayment,
  });

  @override
  State<_PaymentModal> createState() => _PaymentModalState();
}

class _PaymentModalState extends State<_PaymentModal> {
  late String _selectedMethod;
  final TextEditingController _cashTenderedCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedMethod = widget.initialPaymentMethod;
    _cashTenderedCtrl.text = widget.grandTotal.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    final tendered = double.tryParse(_cashTenderedCtrl.text) ?? widget.grandTotal;
    final change = (tendered >= widget.grandTotal) ? (tendered - widget.grandTotal) : 0.0;

    return Dialog(
      backgroundColor: AppColors.surface(widget.isDark),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Collect Payment",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMain(widget.isDark),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    const Text("Total Bill Due", style: TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(height: 4),
                    Text(
                      "₹${widget.grandTotal.toStringAsFixed(2)}",
                      style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Payment Method Tabs
              Row(
                children: [
                  _buildMethodTab("CASH", Icons.money_rounded),
                  const SizedBox(width: 10),
                  _buildMethodTab("UPI", Icons.qr_code_2_rounded),
                  const SizedBox(width: 10),
                  _buildMethodTab("CARD", Icons.credit_card_rounded),
                ],
              ),

              const SizedBox(height: 20),

              if (_selectedMethod == 'CASH') ...[
                Text("Cash Received from Customer", style: TextStyle(fontSize: 12, color: AppColors.textMuted(widget.isDark))),
                const SizedBox(height: 6),
                TextField(
                  controller: _cashTenderedCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark)),
                  decoration: InputDecoration(
                    prefixText: "₹ ",
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    filled: true,
                    fillColor: AppColors.inputBg(widget.isDark),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildCashChip(widget.grandTotal, "Exact"),
                    const SizedBox(width: 6),
                    _buildCashChip(500, "₹500"),
                    const SizedBox(width: 6),
                    _buildCashChip(1000, "₹1000"),
                    const SizedBox(width: 6),
                    _buildCashChip(2000, "₹2000"),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.inputBg(widget.isDark),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Change to Return:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textMain(widget.isDark))),
                      Text("₹${change.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.success)),
                    ],
                  ),
                ),
              ] else if (_selectedMethod == 'UPI') ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.inputBg(widget.isDark),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.qr_code_scanner_rounded, size: 72, color: AppColors.primaryVibrant),
                      const SizedBox(height: 10),
                      Text("Dynamic UPI QR Ready", style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark))),
                      const SizedBox(height: 4),
                      Text("Scan with PhonePe, Google Pay, or Paytm", style: TextStyle(fontSize: 11, color: AppColors.textMuted(widget.isDark))),
                    ],
                  ),
                ),
              ] else ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.inputBg(widget.isDark),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.contactless_rounded, size: 64, color: AppColors.accentViolet),
                      const SizedBox(height: 10),
                      Text("Card Reader Connected", style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark))),
                      const SizedBox(height: 4),
                      Text("Tap, insert or swipe customer card on card terminal", style: TextStyle(fontSize: 11, color: AppColors.textMuted(widget.isDark))),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onConfirmPayment(_selectedMethod, tendered);
                  },
                  child: const Text("Confirm & Generate Tax Bill", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMethodTab(String method, IconData icon) {
    final isSelected = _selectedMethod == method;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedMethod = method),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryVibrant : AppColors.inputBg(widget.isDark),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              Icon(icon, color: isSelected ? Colors.white : AppColors.textMuted(widget.isDark), size: 20),
              const SizedBox(height: 4),
              Text(
                method,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : AppColors.textMain(widget.isDark),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCashChip(double amount, String label) {
    return Expanded(
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 8),
          side: BorderSide(color: AppColors.border(widget.isDark)),
        ),
        onPressed: () {
          setState(() {
            _cashTenderedCtrl.text = amount.toStringAsFixed(0);
          });
        },
        child: Text(label, style: TextStyle(fontSize: 11, color: AppColors.textMain(widget.isDark))),
      ),
    );
  }
}
