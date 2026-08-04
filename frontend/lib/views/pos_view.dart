import 'dart:convert' as convert;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';

import '../core/theme.dart';
import '../services/invoice_download.dart';
import '../core/config.dart';
import '../services/auth_service.dart';

class PosView extends StatefulWidget {
  final bool isDark;
  final VoidCallback? onCheckoutComplete;
  final AuthService authService; // Added

  const PosView({
    super.key, 
    required this.isDark,
    this.onCheckoutComplete,
    required this.authService, // Added
  });

  @override
  State<PosView> createState() => _PosViewState();
}

class _PosViewState extends State<PosView> {
  final String _baseUrl = AppConfig.baseUrl;
  final _storage = const FlutterSecureStorage();

  final TextEditingController _scanCtrl = TextEditingController();
  final TextEditingController _custNameCtrl = TextEditingController();
  final TextEditingController _custPhoneCtrl = TextEditingController();

  final _cart = <Map<String, dynamic>>[];
  bool _isLoading = false;
  String _paymentMethod = 'CASH';
  
  // NEW: FocusNode for barcode scanner
  final FocusNode _scanFocusNode = FocusNode();

  Future<void> _scanProduct(String code) async {
    if (code.trim().isEmpty) return;
    setState(() => _isLoading = true);

    try {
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
        final availableStock = int.tryParse(product['stock']?.toString() ?? '') ?? 0;
        final existingIndex = _cart.indexWhere((item) => item['sku'] == product['sku']);

        if (existingIndex >= 0) {
          if (_cart[existingIndex]['qty'] < availableStock) {
            setState(() => _cart[existingIndex]['qty'] += 1);
          } else {
            _showError('Cannot exceed available stock ($availableStock)');
          }
        } else {
          setState(() {
            _cart.add({
              ...product,
              'id': product['id'] ?? product['product_id'] ?? product['product_code'],
              'qty': 1,
              'stock': availableStock,
              'discount': 0.0,
              'mrp': double.tryParse(product['mrp']?.toString() ?? '') ?? 0.0,
              'gst_rate': double.tryParse(product['gst_rate']?.toString() ?? '') ?? 0.0,
            });
          });
        }
        _scanCtrl.clear();
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        _showError('Session expired. Please sign in again.');
      } else {
        _showError(_errorFromResponse(response.body, fallback: 'Item not found'));
      }
    } catch (_) {
      _showError('Connection failed.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _processCheckout() async {
    if (_cart.isEmpty) {
      _showError('Cart is empty');
      return;
    }

    setState(() => _isLoading = true);

    final payload = {
      'customer_id': _custNameCtrl.text.trim().isEmpty
          ? 'Walk-in'
          : '${_custNameCtrl.text.trim()} (${_custPhoneCtrl.text.trim()})',
      'payment_method': _paymentMethod,
      'total_amount': _grandTotal,
      'items': _cart.map((item) {
        return {
          'id': item['id'],
          'product_code': item['product_code'],
          'sku': item['sku'],
          'product_name': item['product_name'],
          'category': item['category_id'],
          'sub_category': item['sub_category_id'],
          'power': item['power'],
          'mrp': item['mrp'],
          'discount': item['discount'],
          'gst_rate': item['gst_rate'],
          'qty': item['qty'],
        };
      }).toList(),
    };

    try {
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
        _showSuccessBill(data['invoice_id'].toString(), data['total']);
        
        // NEW: Refresh the overall inventory state if the callback is provided
        if (widget.onCheckoutComplete != null) {
          widget.onCheckoutComplete!();
        }

        setState(() {
          _cart.clear();
          _custNameCtrl.clear();
          _custPhoneCtrl.clear();
        });
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        _showError('Unauthorized transaction. Please log in.');
      } else {
        _showError(_errorFromResponse(response.body, fallback: 'Failed to generate bill.'));
      }
    } catch (_) {
      _showError('Failed to generate bill.');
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
      final endpoint = asPdf ? 'pdf' : 'download';
      final response = await _getWithAuth('$_baseUrl/invoices/${Uri.encodeComponent(invoiceId)}/$endpoint');
      if (response.statusCode != 200) {
        _showError('Could not download invoice.');
        return;
      }
      
      final extension = asPdf ? 'pdf' : 'html';
      final mimeType = asPdf ? 'application/pdf' : 'text/html';

      final path = await downloadInvoiceFile(
        fileName: 'invoice-$invoiceId.$extension', 
        bytes: response.bodyBytes,
        mimeType: mimeType,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Invoice downloaded: $path'),
          backgroundColor: Colors.green,
          action: SnackBarAction(
            label: 'OPEN',
            textColor: Colors.white,
            onPressed: () => OpenFilex.open(path),
          ),
        ),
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

  Future<Map<String, String>> _authHeaders({bool forceRefresh = false}) async {
    final token = await _storage.read(key: 'jwt_token');
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  void _showSuccessBill(String invoiceId, dynamic total) {
    final billTotal = double.tryParse(total?.toString() ?? '') ?? _grandTotal;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface(widget.isDark),
        title: const Column(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 64),
            SizedBox(height: 16),
            Text('Bill Generated Successfully!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Invoice: $invoiceId', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark))),
            const SizedBox(height: 8),
            Text('Total: Rs.${billTotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.green)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ElevatedButton.icon(icon: const Icon(Icons.print), label: const Text('Print / Download Bill'), onPressed: () => _downloadInvoice(invoiceId)),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _scanCtrl.dispose();
    _custNameCtrl.dispose();
    _custPhoneCtrl.dispose();
    _scanFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 900;

    final content = Flex(
      direction: isMobile ? Axis.vertical : Axis.horizontal,
      mainAxisSize: isMobile ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          flex: isMobile ? 0 : 4,
          fit: isMobile ? FlexFit.loose : FlexFit.tight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Point of Sale', style: AppColors.h1(widget.isDark)),
              const SizedBox(height: 24),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface(widget.isDark),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: AppDesign.softShadow,
                ),
                padding: const EdgeInsets.all(24.0),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _scanCtrl,
                        focusNode: _scanFocusNode,
                        style: TextStyle(color: AppColors.textMain(widget.isDark)),
                        decoration: InputDecoration(
                          labelText: 'Scan Barcode / SKU',
                          prefixIcon: Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary),
                        ),
                        onSubmitted: _scanProduct,
                      ),
                    ),
                    const SizedBox(width: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(20),
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: _isLoading ? null : () => _scanProduct(_scanCtrl.text),
                      child: _isLoading
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Add Item', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface(widget.isDark),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: AppDesign.softShadow,
                ),
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Customer Details', style: AppColors.h2(widget.isDark).copyWith(fontSize: 18)),
                    const SizedBox(height: 20),
                    Flex(
                      direction: isMobile ? Axis.vertical : Axis.horizontal,
                      children: [
                        Flexible(
                          flex: isMobile ? 0 : 1,
                          fit: isMobile ? FlexFit.loose : FlexFit.tight,
                          child: TextField(
                            controller: _custNameCtrl,
                            decoration: const InputDecoration(labelText: 'Customer Name', prefixIcon: Icon(Icons.person_outline_rounded)),
                            style: TextStyle(color: AppColors.textMain(widget.isDark)),
                          ),
                        ),
                        SizedBox(width: isMobile ? 0 : 16, height: isMobile ? 16 : 0),
                        Flexible(
                          flex: isMobile ? 0 : 1,
                          fit: isMobile ? FlexFit.loose : FlexFit.tight,
                          child: TextField(
                            controller: _custPhoneCtrl,
                            decoration: const InputDecoration(labelText: 'Phone Number', prefixIcon: Icon(Icons.phone_android_rounded)),
                            style: TextStyle(color: AppColors.textMain(widget.isDark)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (isMobile) const SizedBox(height: 24),
            ],
          ),
        ),
        if (!isMobile) const SizedBox(width: 24),
        Flexible(
          flex: isMobile ? 0 : 6,
          fit: isMobile ? FlexFit.loose : FlexFit.tight,
          child: SizedBox(
            height: isMobile ? 600 : null,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface(widget.isDark),
                borderRadius: BorderRadius.circular(24),
                boxShadow: AppDesign.softShadow,
              ),
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Current Bill', style: AppColors.h2(widget.isDark)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                        child: Text('${_cart.length} Items', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  Expanded(
                    child: _cart.isEmpty
                        ? Center(child: Text('Cart is empty. Scan items to begin.', style: TextStyle(color: AppColors.textMuted(widget.isDark))))
                        : ListView.builder(
                            itemCount: _cart.length,
                            itemBuilder: (ctx, i) {
                              final item = _cart[i];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.bg(widget.isDark),
                                  border: Border.all(color: AppColors.border(widget.isDark).withOpacity(0.5)), 
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(item['product_name']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                              Text('SKU: ${item['sku']}', style: TextStyle(fontSize: 11, color: AppColors.textMuted(widget.isDark), fontFamily: 'Courier')),
                                            ],
                                          ),
                                        ),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text('Rs.${(_discountedUnitPrice(item) * _qtyOf(item)).toStringAsFixed(2)}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.primary)),
                                            Text('+ ${item['gst_rate']}% VAT', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.orange)),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const Padding(
                                      padding: EdgeInsets.symmetric(vertical: 12),
                                      child: Divider(height: 1),
                                    ),
                                    Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      spacing: 12,
                                      runSpacing: 12,
                                      children: [
                                        // Quantity Controls
                                        Container(
                                          decoration: BoxDecoration(
                                            color: AppColors.surface(widget.isDark),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(color: AppColors.border(widget.isDark)),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                visualDensity: VisualDensity.compact,
                                                icon: const Icon(Icons.remove_rounded, size: 20),
                                                onPressed: () => setState(() {
                                                  if (_qtyOf(item) > 1) {
                                                    item['qty'] = _qtyOf(item) - 1;
                                                  } else {
                                                    _cart.removeAt(i);
                                                  }
                                                }),
                                              ),
                                              Text('${item['qty']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                                              IconButton(
                                                visualDensity: VisualDensity.compact,
                                                icon: const Icon(Icons.add_rounded, size: 20),
                                                onPressed: () => setState(() {
                                                  if (_qtyOf(item) < _stockOf(item)) {
                                                    item['qty'] = _qtyOf(item) + 1;
                                                  } else {
                                                    _showError('Max stock reached');
                                                  }
                                                }),
                                              ),
                                            ],
                                          ),
                                        ),
                                        // Discount Field
                                        SizedBox(
                                          width: 110,
                                          child: TextFormField(
                                            initialValue: item['discount'].toString(),
                                            keyboardType: TextInputType.number,
                                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                            decoration: InputDecoration(
                                              labelText: 'Discount %', 
                                              isDense: true,
                                              prefixIcon: const Icon(Icons.sell_rounded, size: 16),
                                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                            ),
                                            onChanged: (val) => setState(() => item['discount'] = double.tryParse(val) ?? 0.0),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(color: AppColors.inputBg(widget.isDark), borderRadius: BorderRadius.circular(20)),
                    child: Column(
                      children: [
                        _buildSummaryRow('Subtotal', _subtotal),
                        const SizedBox(height: 8),
                        _buildSummaryRow('Tax', _taxTotal),
                        const Divider(height: 32),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('TOTAL', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textMain(widget.isDark), letterSpacing: 1.2)),
                            Text('Rs.${_grandTotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF1E3A8A))),
                          ],
                        ),
                        const SizedBox(height: 32),
                        Flex(
                          direction: isMobile ? Axis.vertical : Axis.horizontal,
                          children: [
                            Flexible(
                              flex: isMobile ? 0 : 1,
                              fit: isMobile ? FlexFit.loose : FlexFit.tight,
                              child: DropdownButtonFormField<String>(
                                initialValue: _paymentMethod,
                                decoration: const InputDecoration(border: OutlineInputBorder()),
                                dropdownColor: AppColors.surface(widget.isDark),
                                items: ['CASH', 'CARD', 'UPI'].map((method) => DropdownMenuItem(value: method, child: Text(method, style: TextStyle(color: AppColors.textMain(widget.isDark), fontWeight: FontWeight.bold)))).toList(),
                                onChanged: (val) => setState(() => _paymentMethod = val!),
                              ),
                            ),
                            SizedBox(width: isMobile ? 0 : 16, height: isMobile ? 16 : 0),
                            Flexible(
                              flex: isMobile ? 0 : 2,
                              fit: isMobile ? FlexFit.loose : FlexFit.tight,
                              child: SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A), foregroundColor: Colors.white, shape: const StadiumBorder(), padding: const EdgeInsets.symmetric(vertical: 20)),
                                  onPressed: _isLoading ? null : _processCheckout,
                                  child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('GENERATE BILL', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );

    return isMobile ? SingleChildScrollView(child: content) : content;
  }

  Widget _buildSummaryRow(String label, double value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: AppColors.textMuted(widget.isDark))),
        Text('Rs.${value.toStringAsFixed(2)}', style: TextStyle(color: AppColors.textMain(widget.isDark))),
      ],
    );
  }
}
