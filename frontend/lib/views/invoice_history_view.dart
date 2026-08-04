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

class InvoiceHistoryView extends StatefulWidget {
  final bool isDark;
  final AuthService authService; // Added

  const InvoiceHistoryView({
    super.key, 
    required this.isDark,
    required this.authService, // Added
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

  @override
  void initState() {
    super.initState();
    _fetchInvoices();
  }

  Future<void> _fetchInvoices() async {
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
        _showMessage('Could not load invoices.', isError: true);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage('Connection failed while loading invoices.', isError: true);
    }
  }

  Future<void> _showInvoiceDetails(String invoiceId) async {
    try {
      final response = await _getWithAuth(
        '$_baseUrl/invoices/${Uri.encodeComponent(invoiceId)}',
      );

      if (!mounted) return;

      if (response.statusCode != 200) {
        _showMessage('Could not load invoice details.', isError: true);
        return;
      }

      final invoice = Map<String, dynamic>.from(
        convert.jsonDecode(response.body),
      );
      final items = List<dynamic>.from(invoice['items'] ?? []);

      showDialog(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: AppColors.surface(widget.isDark),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900, maxHeight: 720),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Invoice ${invoice['invoice_id']}',
                          style: TextStyle(
                            color: AppColors.textMain(widget.isDark),
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${invoice['customer_id'] ?? 'Walk-in'} - ${invoice['payment_method'] ?? '-'} - Rs.${_money(invoice['total_amount'])}',
                    style: TextStyle(color: AppColors.textMuted(widget.isDark)),
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SingleChildScrollView(
                        child: DataTable(
                          headingRowColor: WidgetStateProperty.all(
                            AppColors.inputBg(widget.isDark),
                          ),
                          columns: [
                            _column('Product'),
                            _column('SKU'),
                            _column('Qty'),
                            _column('MRP'),
                            _column('Discount'),
                            _column('Tax'),
                            _column('Line Total'),
                          ],
                          rows: items.map((item) {
                            return DataRow(
                              cells: [
                                DataCell(
                                  Text(
                                    item['product_name']?.toString() ?? '-',
                                    style: TextStyle(
                                      color: AppColors.textMain(widget.isDark),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                _cell(item['sku']),
                                _cell(item['qty']),
                                _cell('Rs.${_money(item['mrp'])}'),
                                _cell('${_money(item['discount'])}%'),
                                _cell('Rs.${_money(item['tax_value'])}'),
                                _cell('Rs.${_money(item['line_total'])}'),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Wrap(
                      spacing: 12,
                      children: [
                        OutlinedButton.icon(
                          icon: const Icon(Icons.html_rounded),
                          label: const Text('HTML'),
                          onPressed: _isDownloading
                              ? null
                              : () => _downloadInvoice(
                                  invoice['invoice_id'].toString(),
                                  asPdf: false,
                                ),
                        ),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.picture_as_pdf_rounded),
                          label: const Text('Download PDF'),
                          onPressed: _isDownloading
                              ? null
                              : () => _downloadInvoice(
                                  invoice['invoice_id'].toString(),
                                  asPdf: true,
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } catch (_) {
      _showMessage('Connection failed while loading invoice.', isError: true);
    }
  }

  Future<void> _downloadInvoice(String invoiceId, {bool asPdf = false}) async {
    setState(() => _isDownloading = true);

    try {
      final endpoint = asPdf ? 'pdf' : 'download';
      final response = await _getWithAuth(
        '$_baseUrl/invoices/${Uri.encodeComponent(invoiceId)}/$endpoint',
      );

      if (response.statusCode != 200) {
        _showMessage('Could not download invoice.', isError: true);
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

  Future<Map<String, String>> _authHeaders({bool forceRefresh = false}) async {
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
        AppFeedback.showError(context, "Connection failed. Please check your internet and try again.");
      } else {
        AppFeedback.showError(context, message);
      }
    } else {
      AppFeedback.showSuccess(context, message);
    }
  }

  DataColumn _column(String label) {
    return DataColumn(
      label: Text(
        label,
        style: TextStyle(
          color: AppColors.textMuted(widget.isDark),
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }

  DataCell _cell(dynamic value) {
    return DataCell(
      Text(
        value?.toString() ?? '-',
        style: TextStyle(color: AppColors.textMain(widget.isDark)),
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
    return '${parsed.day.toString().padLeft(2, '0')}-${parsed.month.toString().padLeft(2, '0')}-${parsed.year}';
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 800;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Billing Invoices',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMain(widget.isDark),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.sync_rounded),
              tooltip: 'Refresh invoices',
              onPressed: _fetchInvoices,
            ),
          ],
        ),
        const SizedBox(height: 24),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _invoices.isEmpty
              ? Center(
                  child: Text(
                    'No billing invoices yet.',
                    style: TextStyle(
                      color: AppColors.textMuted(widget.isDark),
                      fontSize: 16,
                    ),
                  ),
                )
              : isMobile
              ? _buildMobileList()
              : _buildDesktopTable(),
        ),
      ],
    );
  }

  Widget _buildMobileList() {
    return ListView.separated(
      itemCount: _invoices.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final invoice = _invoices[index];
        final invoiceId = invoice['invoice_id'].toString();

        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            title: Text(
              invoiceId,
              style: TextStyle(
                color: AppColors.textMain(widget.isDark),
                fontWeight: FontWeight.w800,
              ),
            ),
            subtitle: Text(
              '${invoice['customer_id'] ?? 'Walk-in'}\n${_date(invoice['created_at'])} - ${invoice['item_count']} items - ${invoice['payment_method']}',
              style: TextStyle(color: AppColors.textMuted(widget.isDark)),
            ),
            trailing: Wrap(
              spacing: 4,
              children: [
                IconButton(
                  icon: const Icon(Icons.visibility_outlined),
                  onPressed: () => _showInvoiceDetails(invoiceId),
                ),
                PopupMenuButton<bool>(
                  icon: const Icon(Icons.download_rounded),
                  onSelected: (isPdf) => _downloadInvoice(invoiceId, asPdf: isPdf),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: true,
                      child: Row(
                        children: [
                          Icon(Icons.picture_as_pdf_rounded, size: 20),
                          SizedBox(width: 12),
                          Text('Download PDF'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: false,
                      child: Row(
                        children: [
                          Icon(Icons.html_rounded, size: 20),
                          SizedBox(width: 12),
                          Text('Download HTML'),
                        ],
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
  }

  Widget _buildDesktopTable() {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: double.infinity,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SingleChildScrollView(
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(
                AppColors.inputBg(widget.isDark),
              ),
              columns: [
                _column('INVOICE'),
                _column('DATE'),
                _column('CUSTOMER'),
                _column('ITEMS'),
                _column('QTY'),
                _column('PAYMENT'),
                _column('TOTAL'),
                _column('ACTIONS'),
              ],
              rows: _invoices.map((invoice) {
                final invoiceId = invoice['invoice_id'].toString();

                return DataRow(
                  cells: [
                    DataCell(
                      Text(
                        invoiceId,
                        style: TextStyle(
                          color: AppColors.primary(widget.isDark),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    _cell(_date(invoice['created_at'])),
                    _cell(invoice['customer_id'] ?? 'Walk-in'),
                    _cell(invoice['item_count']),
                    _cell(invoice['total_qty']),
                    _cell(invoice['payment_method']),
                    _cell('Rs.${_money(invoice['total_amount'])}'),
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.visibility_outlined),
                            tooltip: 'View invoice details',
                            onPressed: () => _showInvoiceDetails(invoiceId),
                          ),
                          PopupMenuButton<bool>(
                            icon: const Icon(Icons.download_rounded),
                            tooltip: 'Download options',
                            onSelected: (isPdf) => _downloadInvoice(invoiceId, asPdf: isPdf),
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: true,
                                child: Row(
                                  children: [
                                    Icon(Icons.picture_as_pdf_rounded, size: 20),
                                    SizedBox(width: 12),
                                    Text('Download PDF'),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: false,
                                child: Row(
                                  children: [
                                    Icon(Icons.html_rounded, size: 20),
                                    SizedBox(width: 12),
                                    Text('Download HTML'),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}
