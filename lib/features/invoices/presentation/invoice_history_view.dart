import 'dart:convert' as convert;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';

import '../../../core/config/app_config.dart';
import '../../../core/demo/demo_store.dart';
import '../../../core/utils/feedback_utils.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/file_export.dart';
import '../../auth/services/auth_service.dart';

class InvoiceHistoryView extends StatefulWidget {
  final bool isDark;
  final AuthService authService;

  const InvoiceHistoryView({
    super.key,
    required this.isDark,
    required this.authService,
  });

  @override
  State<InvoiceHistoryView> createState() => _InvoiceHistoryViewState();
}

class _InvoiceHistoryViewState extends State<InvoiceHistoryView> {
  final String _baseUrl = AppConfig.baseUrl;
  final _storage = const FlutterSecureStorage();

  List<dynamic> _invoices = [];
  bool _isLoading = true;
  bool _isDownloading = false;
  String _searchQuery = '';
  String _selectedPaymentFilter = 'ALL'; // ALL, CASH, UPI, CARD
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchInvoices();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchInvoices() async {
    if (DemoStore.instance.isDemoMode) {
      setState(() {
        _invoices = List<dynamic>.from(DemoStore.instance.invoices);
        _isLoading = false;
      });
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await _getWithAuth('$_baseUrl/invoices');

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          _invoices = convert.jsonDecode(response.body);
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
        _showMessage('Could not load billing invoices.', isError: true);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage('Connection failed while loading invoices.', isError: true);
    }
  }

  Future<void> _showInvoiceDetails(String invoiceId) async {
    try {
      Map<String, dynamic> invoice;
      if (DemoStore.instance.isDemoMode) {
        final match = DemoStore.instance.invoices.firstWhere(
          (i) => i['invoice_id'].toString() == invoiceId,
          orElse: () => <String, dynamic>{},
        );
        if (match.isEmpty) {
          _showMessage('Could not load invoice details.', isError: true);
          return;
        }
        invoice = Map<String, dynamic>.from(match);
      } else {
        final response = await _getWithAuth(
          '$_baseUrl/invoices/${Uri.encodeComponent(invoiceId)}',
        );

        if (!mounted) return;

        if (response.statusCode != 200) {
          _showMessage('Could not load invoice details.', isError: true);
          return;
        }

        invoice = Map<String, dynamic>.from(
          convert.jsonDecode(response.body),
        );
      }
      final items = List<dynamic>.from(invoice['items'] ?? []);

      showDialog(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: AppColors.surface(widget.isDark),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820, maxHeight: 680),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Dialog Header
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primary(widget.isDark).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.receipt_long_rounded, color: AppColors.primary(widget.isDark), size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tax Invoice #${invoice['invoice_id']}',
                              style: TextStyle(
                                color: AppColors.textMain(widget.isDark),
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Issued: ${_date(invoice['created_at'])} • Customer: ${invoice['customer_id'] ?? 'Walk-in'}',
                              style: TextStyle(color: AppColors.textMuted(widget.isDark), fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Divider(height: 1),
                  const SizedBox(height: 16),

                  // Summary row chips
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      _badge("Payment: ${invoice['payment_method'] ?? 'CASH'}", AppColors.emerald500),
                      _badge("Items: ${items.length}", AppColors.primary(widget.isDark)),
                      _badge("Total: ₹${_money(invoice['total_amount'])}", AppColors.indigo500),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Line Items Table
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border(widget.isDark)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SingleChildScrollView(
                          child: DataTable(
                            headingRowColor: WidgetStateProperty.all(
                              widget.isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                            ),
                            headingTextStyle: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textMuted(widget.isDark),
                            ),
                            columns: [
                              _column('ITEM & SKU'),
                              _column('QTY'),
                              _column('UNIT MRP'),
                              _column('DISCOUNT'),
                              _column('TAX (GST)'),
                              _column('LINE TOTAL'),
                            ],
                            rows: items.map((item) {
                              return DataRow(
                                cells: [
                                  DataCell(
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          item['product_name']?.toString() ?? 'Product',
                                          style: TextStyle(
                                            color: AppColors.textMain(widget.isDark),
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                          ),
                                        ),
                                        Text(
                                          item['sku']?.toString() ?? '',
                                          style: TextStyle(
                                            color: AppColors.textMuted(widget.isDark),
                                            fontSize: 11,
                                            fontFamily: 'monospace',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  _cell(item['qty']),
                                  _cell('₹${_money(item['mrp'])}'),
                                  _cell('${_money(item['discount'])}%'),
                                  _cell('₹${_money(item['tax_value'])}'),
                                  DataCell(
                                    Text(
                                      '₹${_money(item['line_total'])}',
                                      style: TextStyle(
                                        color: AppColors.primary(widget.isDark),
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Bottom Action Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.html_rounded, size: 18),
                        label: const Text('Download HTML'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textMain(widget.isDark),
                          side: BorderSide(color: AppColors.border(widget.isDark)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                        onPressed: _isDownloading
                            ? null
                            : () => _downloadInvoice(
                                  invoice['invoice_id'].toString(),
                                  asPdf: false,
                                ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                        label: const Text('Download Official PDF'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary(widget.isDark),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        ),
                        onPressed: _isDownloading
                            ? null
                            : () => _downloadInvoice(
                                  invoice['invoice_id'].toString(),
                                  asPdf: true,
                                ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } catch (_) {
      _showMessage('Connection failed while loading invoice details.', isError: true);
    }
  }

  Future<void> _downloadInvoice(String invoiceId, {bool asPdf = false}) async {
    setState(() => _isDownloading = true);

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
          'Invoice HTML saved to: $path',
          label: 'OPEN',
          onPressed: () => OpenFilex.open(path),
        );
        return;
      }

      final endpoint = asPdf ? 'pdf' : 'download';
      final response = await _getWithAuth(
        '$_baseUrl/invoices/${Uri.encodeComponent(invoiceId)}/$endpoint',
      );

      if (response.statusCode != 200) {
        _showMessage('Could not generate invoice document.', isError: true);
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
        'Invoice saved to: $path',
        label: 'OPEN',
        onPressed: () => OpenFilex.open(path),
      );
    } catch (e) {
      _showMessage('Download failed: ${e.toString()}', isError: true);
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  Future<http.Response> _getWithAuth(String url) async {
    var response = await http.get(
      Uri.parse(url),
      headers: await _authHeaders(),
    );

    if (response.statusCode == 401 || response.statusCode == 403) {
      final success = await widget.authService.refreshSession();
      if (success) {
        response = await http.get(
          Uri.parse(url),
          headers: await _authHeaders(),
        );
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

  void _showMessage(String message, {required bool isError}) {
    if (!mounted) return;
    if (isError) {
      if (message.contains('Connection')) {
        AppFeedback.showError(context, "Connection failed. Please check network connection.");
      } else {
        AppFeedback.showError(context, message);
      }
    } else {
      AppFeedback.showSuccess(context, message);
    }
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  DataColumn _column(String label) {
    return DataColumn(
      label: Text(
        label,
        style: TextStyle(
          color: AppColors.textMuted(widget.isDark),
          fontWeight: FontWeight.w800,
          fontSize: 11,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  DataCell _cell(dynamic value) {
    return DataCell(
      Text(
        value?.toString() ?? '-',
        style: TextStyle(color: AppColors.textMain(widget.isDark), fontWeight: FontWeight.w600),
      ),
    );
  }

  String _money(dynamic value) {
    final amount = double.tryParse(value?.toString() ?? '') ?? 0.0;
    return amount.toStringAsFixed(2);
  }

  String _date(dynamic value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '');
    if (parsed == null) return '-';
    return '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final isMobile = MediaQuery.of(context).size.width < 900;

    // Invoicing Analytics
    double totalBilled = 0.0;
    int totalItemsSold = 0;
    for (var inv in _invoices) {
      totalBilled += (double.tryParse(inv['total_amount']?.toString() ?? '') ?? 0.0);
      totalItemsSold += (int.tryParse(inv['item_count']?.toString() ?? '') ?? 0);
    }
    final avgOrderVal = _invoices.isNotEmpty ? totalBilled / _invoices.length : 0.0;

    // Filter Invoices
    final filteredInvoices = _invoices.where((inv) {
      final invId = (inv['invoice_id'] ?? '').toString().toLowerCase();
      final cust = (inv['customer_id'] ?? '').toString().toLowerCase();
      final method = (inv['payment_method'] ?? '').toString().toUpperCase();

      final matchesQuery = _searchQuery.isEmpty ||
          invId.contains(_searchQuery.toLowerCase()) ||
          cust.contains(_searchQuery.toLowerCase());

      final matchesPayment = _selectedPaymentFilter == 'ALL' ||
          method.contains(_selectedPaymentFilter);

      return matchesQuery && matchesPayment;
    }).toList();

    return SingleChildScrollView(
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
                          child: Icon(Icons.receipt_long_rounded, color: AppColors.primary(isDark), size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            "Billing & Tax Invoices",
                            style: AppColors.h1(isDark).copyWith(fontSize: isMobile ? 20 : 26),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Historical register of completed Billing Desk transactions, customer invoices, and fiscal tax receipts.",
                      style: AppColors.muted(isDark),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.sync_rounded),
                tooltip: 'Refresh invoices',
                onPressed: _fetchInvoices,
              ),
            ],
          ).animate().fadeIn(duration: 350.ms).slideY(begin: -0.05, end: 0),

          const SizedBox(height: 24),

          // Financial KPI summary
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _metricTile("Gross Invoiced", "₹${totalBilled.toStringAsFixed(0)}", "${_invoices.length} invoices issued", Icons.account_balance_rounded, AppColors.emerald500, isDark, isMobile ? double.infinity : 220),
              _metricTile("Avg Order Size", "₹${avgOrderVal.toStringAsFixed(0)}", "Per checkout order", Icons.shopping_basket_outlined, AppColors.indigo500, isDark, isMobile ? double.infinity : 220),
              _metricTile("Items Cleared", "$totalItemsSold units", "Across all receipts", Icons.layers_outlined, const Color(0xFF0EA5E9), isDark, isMobile ? double.infinity : 220),
            ],
          ).animate().fadeIn(duration: 400.ms, delay: 100.ms),

          const SizedBox(height: 28),

          // Main Card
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
                // Filter chips & search
                Row(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _paymentChip('ALL', 'All Invoices (${_invoices.length})', isDark),
                            const SizedBox(width: 8),
                            _paymentChip('CASH', 'Cash Only', isDark),
                            const SizedBox(width: 8),
                            _paymentChip('UPI', 'UPI / QR', isDark),
                            const SizedBox(width: 8),
                            _paymentChip('CARD', 'Card Swipe', isDark),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Search field
                TextField(
                  controller: _searchCtrl,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  style: TextStyle(color: AppColors.textMain(isDark), fontSize: 13),
                  decoration: InputDecoration(
                    hintText: "Search by Invoice # or Customer name...",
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

                // List / Table
                if (_isLoading)
                  const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
                else if (filteredInvoices.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(40),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.receipt_long_outlined, size: 48, color: AppColors.textMuted(isDark).withValues(alpha: 0.4)),
                          const SizedBox(height: 12),
                          Text(
                            "No invoices found matching current criteria.",
                            style: TextStyle(color: AppColors.textMuted(isDark), fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  isMobile
                      ? _buildMobileList(filteredInvoices, isDark)
                      : _buildDesktopTable(filteredInvoices, isDark),
              ],
            ),
          ).animate().fadeIn(duration: 400.ms, delay: 200.ms),
        ],
      ),
    );
  }

  Widget _paymentChip(String key, String label, bool isDark) {
    final isSelected = _selectedPaymentFilter == key;
    return InkWell(
      onTap: () => setState(() => _selectedPaymentFilter = key),
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary(isDark).withValues(alpha: 0.14)
              : (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.primary(isDark) : AppColors.border(isDark),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? AppColors.primary(isDark) : AppColors.textMain(isDark),
          ),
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

  Widget _buildMobileList(List<dynamic> invoices, bool isDark) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: invoices.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final invoice = invoices[index];
        final invoiceId = invoice['invoice_id'].toString();

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border(isDark)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    invoiceId,
                    style: TextStyle(
                      color: AppColors.primary(isDark),
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    '₹${_money(invoice['total_amount'])}',
                    style: TextStyle(
                      color: AppColors.textMain(isDark),
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Customer: ${invoice['customer_id'] ?? 'Walk-in'} • ${_date(invoice['created_at'])}',
                style: TextStyle(color: AppColors.textMuted(isDark), fontSize: 12),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _badge(invoice['payment_method'] ?? 'CASH', AppColors.emerald500),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.visibility_outlined, size: 20),
                        tooltip: 'View details',
                        onPressed: () => _showInvoiceDetails(invoiceId),
                      ),
                      IconButton(
                        icon: const Icon(Icons.picture_as_pdf_outlined, size: 20),
                        tooltip: 'Download PDF',
                        onPressed: () => _downloadInvoice(invoiceId, asPdf: true),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDesktopTable(List<dynamic> invoices, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border(isDark)),
      ),
      clipBehavior: Clip.antiAlias,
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
        columns: [
          _column('INVOICE #'),
          _column('DATE'),
          _column('CUSTOMER'),
          _column('ITEMS'),
          _column('PAYMENT'),
          _column('TOTAL AMOUNT'),
          _column('ACTIONS'),
        ],
        rows: invoices.map((invoice) {
          final invoiceId = invoice['invoice_id'].toString();

          return DataRow(
            cells: [
              DataCell(
                Text(
                  invoiceId,
                  style: TextStyle(
                    color: AppColors.primary(isDark),
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
              ),
              _cell(_date(invoice['created_at'])),
              _cell(invoice['customer_id'] ?? 'Walk-in Customer'),
              _cell('${invoice['item_count'] ?? 1} items (${invoice['total_qty'] ?? 1} pcs)'),
              DataCell(_badge(invoice['payment_method'] ?? 'CASH', AppColors.emerald500)),
              DataCell(
                Text(
                  '₹${_money(invoice['total_amount'])}',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: AppColors.textMain(isDark),
                  ),
                ),
              ),
              DataCell(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.visibility_outlined, size: 20),
                      tooltip: 'View Details',
                      onPressed: () => _showInvoiceDetails(invoiceId),
                    ),
                    IconButton(
                      icon: const Icon(Icons.picture_as_pdf_outlined, size: 20),
                      tooltip: 'Download PDF',
                      onPressed: () => _downloadInvoice(invoiceId, asPdf: true),
                    ),
                  ],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
