import 'dart:convert' as convert;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';

import '../core/theme.dart';
import '../services/invoice_download.dart';
import '../core/config.dart';
import '../core/feedback_utils.dart';
import '../services/auth_service.dart';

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
  final TextEditingController _custNameCtrl = TextEditingController();
  final TextEditingController _custPhoneCtrl = TextEditingController();

  final _cart = <Map<String, dynamic>>[];
  bool _isLoading = false;
  String _paymentMethod = 'CASH';
  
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
        _showSuccessBill(data['invoice_id'].toString(), data['total'], data['store_name']?.toString());
        
        if (widget.onCheckoutComplete != null) {
          widget.onCheckoutComplete!();
        }

        setState(() {
          _cart.clear();
          _custNameCtrl.clear();
          _custPhoneCtrl.clear();
        });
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
      AppFeedback.showActionSuccess(
        context, 
        'Invoice downloaded: $path', 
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

  Future<Map<String, String>> _authHeaders({bool forceRefresh = false}) async {
    final token = await _storage.read(key: 'jwt_token');
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  void _showError(String msg) {
    if (!mounted) return;
    if (msg.contains('Connection') || msg.contains('failed')) {
      AppFeedback.showError(context, "Connection failed. Please check your internet and try again.");
    } else {
      AppFeedback.showError(context, msg);
    }
  }

  void _showSuccessBill(String invoiceId, dynamic total, String? storeName) {
    final billTotal = double.tryParse(total?.toString() ?? '') ?? _grandTotal;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface(widget.isDark),
        title: Column(
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 64),
            const SizedBox(height: 16),
            const Text('Bill Generated Successfully!'),
            if (storeName != null) ...[
              const SizedBox(height: 8),
              Text(
                storeName,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blueGrey),
              ),
            ],
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Invoice: $invoiceId', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Total: Rs.${billTotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.green)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ElevatedButton.icon(
            icon: const Icon(Icons.print), 
            label: const Text('Print / Download Bill'), 
            style: ElevatedButton.styleFrom(minimumSize: const Size(120, 48)),
            onPressed: () => _downloadInvoice(invoiceId),
          ),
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
    final theme = Theme.of(context);

    final posHeader = Text('Point of Sale', style: theme.textTheme.displaySmall);

    final scanSection = Container(
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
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
              decoration: const InputDecoration(
                labelText: 'Scan Barcode / SKU',
                prefixIcon: Icon(Icons.qr_code_scanner_rounded),
              ),
              onSubmitted: _scanProduct,
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            height: 56, // Match input height
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                minimumSize: Size.zero, // Override global minSize
              ),
              onPressed: _isLoading ? null : () => _scanProduct(_scanCtrl.text),
              child: _isLoading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Add Item'),
            ),
          ),
        ],
      ),
    );

    final customerSection = Container(
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppDesign.softShadow,
      ),
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Customer Details', style: theme.textTheme.titleMedium),
          const SizedBox(height: 20),
          Flex(
            direction: isMobile ? Axis.vertical : Axis.horizontal,
            children: [
              Flexible(
                flex: isMobile ? 0 : 1,
                child: TextField(
                  controller: _custNameCtrl,
                  decoration: const InputDecoration(labelText: 'Customer Name', prefixIcon: Icon(Icons.person_outline_rounded)),
                ),
              ),
              SizedBox(width: isMobile ? 0 : 16, height: isMobile ? 16 : 0),
              Flexible(
                flex: isMobile ? 0 : 1,
                child: TextField(
                  controller: _custPhoneCtrl,
                  decoration: const InputDecoration(labelText: 'Phone Number', prefixIcon: Icon(Icons.phone_android_rounded)),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final cartList = Expanded(
      child: _cart.isEmpty
          ? Center(child: Text('Cart is empty. Scan items to begin.', style: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor)))
          : ListView.builder(
              itemCount: _cart.length,
              itemBuilder: (ctx, i) {
                final item = _cart[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.bg(widget.isDark),
                    border: Border.all(color: theme.dividerColor), 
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
                                Text(item['product_name']?.toString() ?? '-', style: theme.textTheme.labelLarge),
                                Text('SKU: ${item['sku']}', style: theme.textTheme.labelSmall),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('Rs.${(_discountedUnitPrice(item) * _qtyOf(item)).toStringAsFixed(2)}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: theme.primaryColor)),
                              Text('+ ${item['gst_rate']}% VAT', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.orange)),
                            ],
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider(),
                      ),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: theme.dividerColor),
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
                          SizedBox(
                            width: 110,
                            child: TextFormField(
                              initialValue: item['discount'].toString(),
                              keyboardType: TextInputType.number,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                              decoration: const InputDecoration(
                                labelText: 'Discount %', 
                                isDense: true,
                                prefixIcon: Icon(Icons.sell_rounded, size: 16),
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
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
    );

    final summarySection = Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: theme.inputDecorationTheme.fillColor, borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          _buildSummaryRow('Subtotal', _subtotal, theme),
          const SizedBox(height: 8),
          _buildSummaryRow('Tax', _taxTotal, theme),
          const Divider(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('TOTAL', style: theme.textTheme.labelLarge?.copyWith(letterSpacing: 1.2)),
              Text('Rs.${_grandTotal.toStringAsFixed(2)}', style: theme.textTheme.headlineMedium?.copyWith(color: theme.primaryColor)),
            ],
          ),
          const SizedBox(height: 32),
          Flex(
            direction: isMobile ? Axis.vertical : Axis.horizontal,
            children: [
              Flexible(
                flex: isMobile ? 0 : 1,
                child: DropdownButtonFormField<String>(
                  value: _paymentMethod,
                  decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12)),
                  dropdownColor: theme.cardTheme.color,
                  items: ['CASH', 'CARD', 'UPI'].map((method) => DropdownMenuItem(value: method, child: Text(method, style: const TextStyle(fontWeight: FontWeight.bold)))).toList(),
                  onChanged: (val) => setState(() => _paymentMethod = val!),
                ),
              ),
              SizedBox(width: isMobile ? 0 : 16, height: isMobile ? 16 : 0),
              Flexible(
                flex: isMobile ? 0 : 2,
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _processCheckout,
                    child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('GENERATE BILL'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final leftSide = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        posHeader,
        const SizedBox(height: 24),
        scanSection,
        const SizedBox(height: 16),
        customerSection,
      ],
    );

    final rightSide = Container(
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppDesign.softShadow,
      ),
      padding: const EdgeInsets.all(24.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Current Bill', style: theme.textTheme.headlineSmall),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: theme.primaryColor.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                child: Text('${_cart.length} Items', style: TextStyle(color: theme.primaryColor, fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ],
          ),
          const Divider(height: 32),
          cartList,
          const SizedBox(height: 16),
          summarySection,
        ],
      ),
    );

    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(24),
      child: isMobile
          ? SingleChildScrollView(
              child: Column(
                children: [
                  leftSide,
                  const SizedBox(height: 24),
                  SizedBox(height: 600, child: rightSide),
                ],
              ),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 4, child: SingleChildScrollView(child: leftSide)),
                const SizedBox(width: 24),
                Expanded(flex: 6, child: rightSide),
              ],
            ),
    );
  }

  Widget _buildSummaryRow(String label, double value, ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: theme.textTheme.bodySmall),
        Text('Rs.${value.toStringAsFixed(2)}', style: theme.textTheme.bodyMedium),
      ],
    );
  }
}
