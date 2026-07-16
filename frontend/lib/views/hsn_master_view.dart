import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert' as convert;
import 'package:flutter_secure_storage/flutter_secure_storage.dart'; // NEW: For Secure Auth
import '../core/theme.dart';
import '../core/config.dart';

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

  void _showHsnDialog([Map<String, dynamic>? existingHsn]) {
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
        bool isFetching = false;
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> fetchHsnDetails() async {
              if (codeController.text.isEmpty) return;
              setModalState(() => isFetching = true);
              try {
                String? token = await _storage.read(key: 'jwt_token');
                final response = await http.get(
                  Uri.parse('$_baseUrl/hsn/lookup?code=${codeController.text.trim()}'),
                  headers: {
                    "Content-Type": "application/json",
                    if (token != null) "Authorization": "Bearer $token"
                  },
                );

                if (response.statusCode == 200) {
                  final data = convert.jsonDecode(response.body);
                  catController.text = data['category'] ?? '';
                  typeController.text = data['product_sub_type'] ?? '';
                  uqcController.text = data['uqc'] ?? '';
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("HSN details fetched!"), backgroundColor: Colors.green),
                    );
                  }
                } else if (response.statusCode == 404) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("HSN details not found in system."), backgroundColor: Colors.orange),
                    );
                  }
                }
              } catch (e) {
                // Ignore silently or log
              } finally {
                setModalState(() => isFetching = false);
              }
            }

            return AlertDialog(
              backgroundColor: AppColors.surface(widget.isDark),
              title: Text(existingHsn == null ? 'Register New HSN Code' : 'Update Tax Profile', style: TextStyle(color: AppColors.textMain(widget.isDark))),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 500,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (existingHsn != null)
                        Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                          child: const Row(
                            children: [
                              Icon(Icons.info_outline, color: Colors.blue),
                              SizedBox(width: 12),
                              Expanded(child: Text("Editing this record will safely archive the old tax rate for past invoices and create a fresh active record.", style: TextStyle(color: Colors.blue, fontSize: 12))),
                            ],
                          ),
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: codeController, 
                              style: TextStyle(color: AppColors.textMain(widget.isDark)), 
                              decoration: InputDecoration(
                                labelText: 'Government HSN Code *', 
                                labelStyle: TextStyle(color: AppColors.textMuted(widget.isDark))
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton(
                            onPressed: isFetching ? null : fetchHsnDetails,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: isFetching 
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Text("Apply"),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(child: TextField(controller: catController, style: TextStyle(color: AppColors.textMain(widget.isDark)), decoration: InputDecoration(labelText: 'Category *', labelStyle: TextStyle(color: AppColors.textMuted(widget.isDark))))),
                          const SizedBox(width: 16),
                          Expanded(child: TextField(controller: typeController, style: TextStyle(color: AppColors.textMain(widget.isDark)), decoration: InputDecoration(labelText: 'Sub Type', labelStyle: TextStyle(color: AppColors.textMuted(widget.isDark))))),
                        ],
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
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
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
                        Navigator.of(ctx).pop();
                        _fetchHsnData();
                      } else {
                        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Failed to save HSN."), backgroundColor: Colors.red));
                        setModalState(() => isSaving = false);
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
            Text("Tax & HSN Master", style: AppColors.h1(widget.isDark)),
            ElevatedButton.icon(
              icon: const Icon(Icons.add_rounded),
              label: const Text("New HSN Entry"),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary, 
                foregroundColor: AppColors.slate900, 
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
                      Text("No active HSN codes found.", style: TextStyle(fontSize: 18, color: AppColors.textMuted(widget.isDark))),
                      const SizedBox(height: 8),
                      Text("Click 'New HSN Entry' to populate government tax profiles.", style: TextStyle(color: AppColors.textMuted(widget.isDark))),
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
                          border: Border.all(color: AppColors.border(widget.isDark).withOpacity(0.5)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  hsn['hsnid'] ?? '-',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textMuted(widget.isDark),
                                    fontFamily: 'Courier',
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withOpacity(0.1),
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
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textMain(widget.isDark),
                              ),
                            ),
                            if (hsn['product_sub_type'] != null && hsn['product_sub_type'] != '')
                              Text(
                                hsn['product_sub_type'],
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textMuted(widget.isDark),
                                ),
                              ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Icon(Icons.qr_code_rounded, size: 16, color: AppColors.primary),
                                const SizedBox(width: 8),
                                Text(
                                  "HSN: ${hsn['hsn_code'] ?? '-'}",
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: (hsn['status'] == 'ACTIVE' ? Colors.green : Colors.red).withOpacity(0.1),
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
                                    backgroundColor: AppColors.primary.withOpacity(0.1),
                                    foregroundColor: AppColors.primary,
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
                      border: Border.all(color: AppColors.border(widget.isDark).withOpacity(0.5)),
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
                            DataColumn(label: Text('HSN ID', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMuted(widget.isDark), fontSize: 12))),
                            DataColumn(label: Text('HSN CODE', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMuted(widget.isDark), fontSize: 12))),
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
                              DataCell(Text(hsn['hsn_code'] ?? '-', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary))),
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
                                  decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                                  child: Text("${hsn['gst_rate']}%", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
                                )
                              ),
                              DataCell(
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: (hsn['status'] == 'ACTIVE' ? Colors.green : Colors.red).withOpacity(0.1),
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