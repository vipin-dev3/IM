import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert' as convert;
import 'package:flutter_secure_storage/flutter_secure_storage.dart'; // NEW: For Secure Auth
import '../../../core/theme/app_theme.dart';
import '../../../core/config/app_config.dart';
import '../../../core/demo/demo_store.dart';
import '../../../core/utils/feedback_utils.dart';

class HsnMasterView extends StatefulWidget {
  final bool isDark;
  const HsnMasterView({super.key, required this.isDark});

  @override
  State<HsnMasterView> createState() => _HsnMasterViewState();
}

class _HsnMasterViewState extends State<HsnMasterView> {
  final String _baseUrl = AppConfig.baseUrl;
  
  // NEW: Secure storage instance
  final _storage = const FlutterSecureStorage();
  
  List<dynamic> _hsnList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchHsnData();
  }

  Future<void> _fetchHsnData() async {
    if (DemoStore.instance.isDemoMode) {
      setState(() {
        _hsnList = List<dynamic>.from(DemoStore.instance.hsnMaster);
        _isLoading = false;
      });
      return;
    }

    setState(() => _isLoading = true);
    try {
      // NEW: Fetch Secure Token
      String? token = await _storage.read(key: 'jwt_token');
      final headers = {
        "Content-Type": "application/json",
        if (token != null) "Authorization": "Bearer $token"
      };

      final response = await http.get(Uri.parse('$_baseUrl/hsn'), headers: headers);
      if (response.statusCode == 200) {
        if (mounted) {
          setState(() {
            _hsnList = convert.jsonDecode(response.body);
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showHsnDialog([Map<String, dynamic>? existingHsn, String? productName]) {
    final catController = TextEditingController(text: existingHsn?['category'] ?? '');
    final typeController = TextEditingController(text: existingHsn?['product_sub_type'] ?? '');
    final codeController = TextEditingController(text: existingHsn?['hsn_code'] ?? '');
    final uqcController = TextEditingController(text: existingHsn?['uqc'] ?? '');
    final descController = TextEditingController(text: existingHsn?['description'] ?? '');
    final gstController = TextEditingController(text: existingHsn?['gst_rate']?.toString() ?? '');

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        bool isSaving = false;
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return AlertDialog(
              backgroundColor: AppColors.surface(widget.isDark),
              title: Text(existingHsn == null ? 'Register New Tax Rule' : 'Update Tax Rule', style: Theme.of(modalCtx).textTheme.titleLarge),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 500,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (productName != null && productName.isNotEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Theme.of(modalCtx).colorScheme.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Theme.of(modalCtx).colorScheme.primary.withValues(alpha: 0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Identifying Tax for Product:",
                                style: Theme.of(modalCtx).textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(modalCtx).colorScheme.primary,
                                  letterSpacing: 1,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                productName,
                                style: Theme.of(modalCtx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                              ),
                            ],
                          ),
                        ),
                      if (existingHsn != null)
                        Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(color: Colors.blue.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                          child: const Row(
                            children: [
                              Icon(Icons.info_outline, color: Colors.blue),
                              SizedBox(width: 12),
                              Expanded(child: Text("Editing this record will safely archive the old tax rate for past invoices and create a fresh active record.", style: TextStyle(color: Colors.blue, fontSize: 12))),
                            ],
                          ),
                        ),
                      TextField(
                        controller: codeController, 
                        style: TextStyle(color: AppColors.textMain(widget.isDark)), 
                        decoration: InputDecoration(
                          labelText: 'Tax Code *', 
                          labelStyle: TextStyle(color: AppColors.textMuted(widget.isDark))
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: catController, 
                        maxLines: null,
                        keyboardType: TextInputType.multiline,
                        style: TextStyle(color: AppColors.textMain(widget.isDark)), 
                        decoration: InputDecoration(
                          labelText: 'Category *', 
                          labelStyle: TextStyle(color: AppColors.textMuted(widget.isDark))
                        )
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: typeController, 
                        maxLines: null,
                        keyboardType: TextInputType.multiline,
                        style: TextStyle(color: AppColors.textMain(widget.isDark)), 
                        decoration: InputDecoration(
                          labelText: 'Sub Type', 
                          labelStyle: TextStyle(color: AppColors.textMuted(widget.isDark))
                        )
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(child: TextField(controller: uqcController, style: TextStyle(color: AppColors.textMain(widget.isDark)), decoration: InputDecoration(labelText: 'UQC (e.g., PCS) *', labelStyle: TextStyle(color: AppColors.textMuted(widget.isDark))))),
                          const SizedBox(width: 16),
                          Expanded(child: TextField(controller: gstController, style: TextStyle(color: AppColors.textMain(widget.isDark)), keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: 'GST Rate (%) *', prefixIcon: Icon(Icons.percent, color: AppColors.textMuted(widget.isDark)), labelStyle: TextStyle(color: AppColors.textMuted(widget.isDark))))),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(controller: descController, maxLines: 2, style: TextStyle(color: AppColors.textMain(widget.isDark)), decoration: InputDecoration(labelText: 'Description', labelStyle: TextStyle(color: AppColors.textMuted(widget.isDark)))),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.of(ctx).pop(),
                  child: Text('Cancel', style: TextStyle(color: AppColors.textMuted(widget.isDark))),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(modalCtx).colorScheme.primary,
                    foregroundColor: Theme.of(modalCtx).colorScheme.onPrimary
                  ),
                  onPressed: isSaving ? null : () async {
                    if (codeController.text.isEmpty || catController.text.isEmpty || uqcController.text.isEmpty || gstController.text.isEmpty) {
                      return;
                    }
                    setModalState(() => isSaving = true);
                    
                    final payload = {
                      "old_hsnid": existingHsn?['hsnid'],
                      "category": catController.text,
                      "product_sub_type": typeController.text,
                      "hsn_code": codeController.text,
                      "uqc": uqcController.text,
                      "description": descController.text,
                      "gst_rate": gstController.text,
                    };

                    try {
                      if (DemoStore.instance.isDemoMode) {
                        DemoStore.instance.hsnMaster.insert(0, {
                          'hsnid': 'HSN-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
                          'category': catController.text,
                          'product_sub_type': typeController.text,
                          'hsn_code': codeController.text,
                          'uqc': uqcController.text,
                          'description': descController.text,
                          'gst_rate': double.tryParse(gstController.text) ?? 18.0,
                          'status': 'ACTIVE',
                        });
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        _fetchHsnData();
                        return;
                      }

                      // NEW: Fetch Secure Token for POST
                      String? token = await _storage.read(key: 'jwt_token');
                      final headers = {
                        "Content-Type": "application/json",
                        if (token != null) "Authorization": "Bearer $token"
                      };

                      final response = await http.post(
                        Uri.parse('$_baseUrl/hsn'), 
                        headers: headers, 
                        body: convert.jsonEncode(payload)
                      );
                      
                      if (response.statusCode == 201) {
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        _fetchHsnData();
                      } else {
                        if (mounted) AppFeedback.showError(context, "Failed to save tax rule.");
                        if (modalCtx.mounted) setModalState(() => isSaving = false);
                      }
                    } catch (e) {
                      setModalState(() => isSaving = false);
                    }
                  },
                  child: isSaving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('Save & Publish'),
                ),
              ],
            );
          }
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isMobile = MediaQuery.of(context).size.width < 900;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 16,
          children: [
            Text("Tax Rules", style: Theme.of(context).textTheme.headlineLarge),
            ElevatedButton.icon(
              icon: const Icon(Icons.add_rounded),
              label: const Text("New Tax Rule"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary, 
                foregroundColor: Theme.of(context).colorScheme.onPrimary, 
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)
              ),
              onPressed: () => _showHsnDialog(),
            )
          ],
        ),
        const SizedBox(height: 24),
        Expanded(
          child: _isLoading 
            ? const Center(child: CircularProgressIndicator())
            : _hsnList.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.account_balance_rounded, size: 64, color: AppColors.border(widget.isDark)),
                      const SizedBox(height: 16),
                      Text("No active tax rules found.", style: TextStyle(fontSize: 18, color: AppColors.textMuted(widget.isDark))),
                      const SizedBox(height: 8),
                      Text("Click 'New Tax Rule' to configure tax brackets.", style: TextStyle(color: AppColors.textMuted(widget.isDark))),
                    ],
                  )
                )
              : isMobile 
                ? ListView.builder(
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: _hsnList.length,
                    itemBuilder: (context, index) {
                      final hsn = _hsnList[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.surface(widget.isDark),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: AppDesign.softShadow,
                          border: Border.all(color: AppColors.border(widget.isDark).withValues(alpha: 0.5)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  hsn['hsnid'] ?? '-',
                                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${hsn['gst_rate']}% GST',
                                    style: const TextStyle(
                                      color: Colors.orange,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              hsn['category'] ?? 'Uncategorized',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            if (hsn['product_sub_type'] != null && hsn['product_sub_type'] != '')
                              Text(
                                "Type: ${hsn['product_sub_type']}",
                                style: TextStyle(
                                  fontFamily: 'Courier',
                                  fontSize: 13,
                                  color: AppColors.textMuted(widget.isDark),
                                ),
                              ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Icon(Icons.qr_code_rounded, size: 16, color: Theme.of(context).colorScheme.primary),
                                const SizedBox(width: 8),
                                Text(
                                  "HSN: ${hsn['hsn_code'] ?? '-'}",
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: (hsn['status'] == 'ACTIVE' ? Colors.green : Colors.red).withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(6)
                                  ),
                                  child: Text(
                                    hsn['status'] ?? 'UNKNOWN', 
                                    style: TextStyle(
                                      fontSize: 10, 
                                      fontWeight: FontWeight.bold, 
                                      color: hsn['status'] == 'ACTIVE' ? Colors.green : Colors.red
                                    )
                                  ),
                                ),
                              ],
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Divider(),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text("UQC: ${hsn['uqc'] ?? '-'}", style: TextStyle(color: AppColors.textMuted(widget.isDark), fontSize: 13, fontWeight: FontWeight.w600)),
                                IconButton(
                                  style: IconButton.styleFrom(
                                    backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                                    foregroundColor: Theme.of(context).colorScheme.primary,
                                  ),
                                  icon: const Icon(Icons.edit_rounded, size: 20),
                                  onPressed: () => _showHsnDialog(hsn),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  )
                : Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface(widget.isDark),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.border(widget.isDark).withValues(alpha: 0.5)),
                      boxShadow: AppDesign.softShadow,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: SizedBox(
                      width: double.infinity,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.vertical,
                        child: DataTable(
                          headingRowColor: WidgetStateProperty.all(AppColors.inputBg(widget.isDark)),
                          dataRowMinHeight: 60,
                          dataRowMaxHeight: 60,
                          columns: [
                            DataColumn(label: Text('RULE ID', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMuted(widget.isDark), fontSize: 12))),
                            DataColumn(label: Text('TAX CODE', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMuted(widget.isDark), fontSize: 12))),
                            DataColumn(label: Text('CATEGORY', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMuted(widget.isDark), fontSize: 12))),
                            DataColumn(label: Text('SUB TYPE', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMuted(widget.isDark), fontSize: 12))),
                            DataColumn(label: Text('UQC', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMuted(widget.isDark), fontSize: 12))),
                            DataColumn(label: Text('DESCRIPTION', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMuted(widget.isDark), fontSize: 12))),
                            DataColumn(label: Text('GST RATE', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMuted(widget.isDark), fontSize: 12))),
                            DataColumn(label: Text('STATUS', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMuted(widget.isDark), fontSize: 12))),
                            DataColumn(label: Text('ACTIONS', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMuted(widget.isDark), fontSize: 12))),
                          ],
                          rows: _hsnList.map((hsn) {
                            return DataRow(cells: [
                              DataCell(Text(hsn['hsnid'] ?? '-', style: TextStyle(color: AppColors.textMuted(widget.isDark), fontSize: 11))),
                              DataCell(Text(hsn['hsn_code'] ?? '-', style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary))),
                              DataCell(Text(hsn['category'] ?? '-', style: TextStyle(color: AppColors.textMain(widget.isDark)))),
                              DataCell(Text(hsn['product_sub_type'] ?? '-', style: TextStyle(color: AppColors.textMain(widget.isDark)))),
                              DataCell(Text(hsn['uqc'] ?? '-', style: TextStyle(color: AppColors.textMuted(widget.isDark)))),
                              DataCell(
                                SizedBox(
                                  width: 150, 
                                  child: Text(hsn['description'] ?? '-', overflow: TextOverflow.ellipsis, style: TextStyle(color: AppColors.textMuted(widget.isDark)))
                                )
                              ), 
                              DataCell(
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
                                  child: Text("${hsn['gst_rate']}%", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
                                )
                              ),
                              DataCell(
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: (hsn['status'] == 'ACTIVE' ? Colors.green : Colors.red).withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(4)
                                  ),
                                  child: Text(hsn['status'] ?? 'UNKNOWN', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: hsn['status'] == 'ACTIVE' ? Colors.green : Colors.red)),
                                )
                              ),
                              DataCell(
                                IconButton(
                                  icon: Icon(Icons.edit_rounded, color: AppColors.textMuted(widget.isDark), size: 20),
                                  tooltip: "Update Tax Rate",
                                  onPressed: () => _showHsnDialog(hsn),
                                )
                              ),
                            ]);
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
        ),
      ],
    );
  }
}