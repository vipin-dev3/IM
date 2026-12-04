import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/feedback_utils.dart';
import '../services/supplier_service.dart';

class SuppliersView extends StatefulWidget {
  final bool isDark;
  final List<dynamic> products;
  final VoidCallback onStockUpdated;

  const SuppliersView({
    super.key,
    required this.isDark,
    required this.products,
    required this.onStockUpdated,
  });

  @override
  State<SuppliersView> createState() => _SuppliersViewState();
}

class _SuppliersViewState extends State<SuppliersView> {
  final _service = SupplierService();

  String _activeTab = 'suppliers'; // 'suppliers' | 'purchase_orders'
  bool _isLoading = true;
  List<Map<String, dynamic>> _suppliers = [];
  List<Map<String, dynamic>> _purchaseOrders = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _service.getSuppliers(),
        _service.getPurchaseOrders(),
      ]);
      if (mounted) {
        setState(() {
          _suppliers = results[0];
          _purchaseOrders = results[1];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        AppFeedback.showError(context, 'Failed to load procurement data.');
      }
    }
  }

  void _showAddSupplierDialog() {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final contactCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final gstinCtrl = TextEditingController();
    final addrCtrl = TextEditingController();
    String terms = 'Net 30';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          backgroundColor: AppColors.surface(widget.isDark),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Register New Vendor', style: AppColors.h2(widget.isDark)),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Vendor Company Name *'),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: contactCtrl,
                            decoration: const InputDecoration(labelText: 'Contact Person'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: phoneCtrl,
                            decoration: const InputDecoration(labelText: 'Phone Number'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: emailCtrl,
                            decoration: const InputDecoration(labelText: 'Email Address'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: gstinCtrl,
                            decoration: const InputDecoration(labelText: 'GSTIN'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: terms,
                      dropdownColor: AppColors.surface(widget.isDark),
                      decoration: const InputDecoration(labelText: 'Payment Terms'),
                      items: ['COD / Immediate', 'Net 15', 'Net 30', 'Net 45']
                          .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                          .toList(),
                      onChanged: (v) => setModalState(() => terms = v ?? 'Net 30'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: addrCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Warehouse / Billing Address'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel', style: TextStyle(color: AppColors.textMuted(widget.isDark))),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                try {
                  await _service.createSupplier({
                    'name': nameCtrl.text.trim(),
                    'contact_person': contactCtrl.text.trim(),
                    'phone': phoneCtrl.text.trim(),
                    'email': emailCtrl.text.trim(),
                    'gstin': gstinCtrl.text.trim(),
                    'address': addrCtrl.text.trim(),
                    'payment_terms': terms,
                  });
                  if (ctx.mounted) Navigator.pop(ctx);
                  _loadData();
                  if (context.mounted) AppFeedback.showSuccess(context, 'Vendor added to directory.');
                } catch (e) {
                  if (context.mounted) AppFeedback.showError(context, e.toString());
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryVibrant,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Save Vendor'),
            ),
          ],
        ),
      ),
    );
  }

  void _showCreatePoDialog() {
    if (_suppliers.isEmpty || widget.products.isEmpty) {
      AppFeedback.showWarning(context, 'Ensure at least 1 supplier and 1 catalog product exist.');
      return;
    }

    int? selectedSupplierId = _suppliers.first['id'] as int?;
    String selectedProductCode = widget.products.first['product_code'].toString();
    final qtyCtrl = TextEditingController(text: '10');
    final notesCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final prod = widget.products.firstWhere(
            (p) => p['product_code'].toString() == selectedProductCode,
            orElse: () => widget.products.first,
          );
          final unitCost = double.tryParse(prod['cost']?.toString() ?? '') ?? 0.0;
          final qty = int.tryParse(qtyCtrl.text) ?? 0;
          final estTotal = unitCost * qty;

          return AlertDialog(
            backgroundColor: AppColors.surface(widget.isDark),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text('Issue Purchase Order', style: AppColors.h2(widget.isDark)),
            content: SizedBox(
              width: 460,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    initialValue: selectedSupplierId,
                    isExpanded: true,
                    dropdownColor: AppColors.surface(widget.isDark),
                    decoration: const InputDecoration(labelText: 'Select Vendor *'),
                    items: _suppliers.map((s) {
                      return DropdownMenuItem<int>(
                        value: s['id'] as int,
                        child: Text(s['name']?.toString() ?? 'Vendor', overflow: TextOverflow.ellipsis),
                      );
                    }).toList(),
                    onChanged: (v) => setModalState(() => selectedSupplierId = v),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: selectedProductCode,
                    isExpanded: true,
                    dropdownColor: AppColors.surface(widget.isDark),
                    decoration: const InputDecoration(labelText: 'Product to Reorder *'),
                    items: widget.products.map((p) {
                      return DropdownMenuItem<String>(
                        value: p['product_code'].toString(),
                        child: Text(
                          '${p['product_name']} (Stock: ${p['total_quantity'] ?? 0})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedProductCode = v);
                    },
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: qtyCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setModalState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Order Quantity *',
                      suffixText: 'Unit Cost: ₹${unitCost.toStringAsFixed(0)}',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(labelText: 'Dispatch / Delivery Notes'),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primaryVibrant.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Estimated PO Value:', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMain(widget.isDark))),
                        Text('₹${estTotal.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.primaryVibrant)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Cancel', style: TextStyle(color: AppColors.textMuted(widget.isDark))),
              ),
              ElevatedButton(
                onPressed: () async {
                  final parsedQty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                  if (parsedQty <= 0) {
                    AppFeedback.showWarning(context, 'Enter a positive quantity.');
                    return;
                  }
                  final sup = _suppliers.firstWhere((s) => s['id'] == selectedSupplierId);
                  try {
                    await _service.createPurchaseOrder({
                      'supplier_id': selectedSupplierId,
                      'supplier_name': sup['name'],
                      'notes': notesCtrl.text.trim(),
                      'items': [
                        {
                          'product_code': prod['product_code'],
                          'product_name': prod['product_name'],
                          'sku': prod['sku'],
                          'qty': parsedQty,
                          'unit_cost': unitCost,
                        },
                      ],
                    });
                    if (ctx.mounted) Navigator.pop(ctx);
                    _loadData();
                    if (context.mounted) {
                      setState(() => _activeTab = 'purchase_orders');
                      AppFeedback.showSuccess(context, 'Purchase Order issued!');
                    }
                  } catch (e) {
                    if (context.mounted) AppFeedback.showError(context, e.toString());
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryVibrant,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Create PO'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _receivePo(String poId) async {
    try {
      await _service.receivePurchaseOrder(poId);
      widget.onStockUpdated();
      await _loadData();
      if (mounted) AppFeedback.showSuccess(context, 'PO $poId received and stock levels updated!');
    } catch (e) {
      if (mounted) AppFeedback.showError(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final isMobile = MediaQuery.of(context).size.width < 900;
    final pendingPos = _purchaseOrders.where((p) => p['status'] == 'PENDING').length;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                            color: AppColors.primaryVibrant.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.local_shipping_rounded, color: AppColors.primaryVibrant, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            'Suppliers & Purchase Orders',
                            style: AppColors.h1(isDark).copyWith(fontSize: isMobile ? 20 : 26),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Manage wholesale vendors, issue Purchase Orders, and auto-receive inbound shipments into inventory.',
                      style: AppColors.muted(isDark),
                    ),
                  ],
                ),
              ),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _showAddSupplierDialog,
                    icon: const Icon(Icons.add_business_rounded, size: 18),
                    label: const Text('Add Vendor'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textMain(isDark),
                      side: BorderSide(color: AppColors.border(isDark)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _showCreatePoDialog,
                    icon: const Icon(Icons.note_add_rounded, size: 18),
                    label: const Text('New Purchase Order'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryVibrant,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    ),
                  ),
                ],
              ),
            ],
          ).animate().fadeIn(duration: 350.ms).slideY(begin: -0.05, end: 0),

          const SizedBox(height: 24),

          // Tab Pills
          Row(
            children: [
              _tabButton('suppliers', 'Vendors Directory (${_suppliers.length})', Icons.store_rounded),
              const SizedBox(width: 10),
              _tabButton('purchase_orders', 'Purchase Orders (${_purchaseOrders.length}) • $pendingPos Pending', Icons.receipt_rounded),
            ],
          ),
          const SizedBox(height: 20),

          if (_isLoading)
            const Center(child: Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator()))
          else if (_activeTab == 'suppliers')
            _buildSuppliersGrid(isDark, isMobile)
          else
            _buildPurchaseOrdersList(isDark),
        ],
      ),
    );
  }

  Widget _tabButton(String key, String label, IconData icon) {
    final isSelected = _activeTab == key;
    return InkWell(
      onTap: () => setState(() => _activeTab = key),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryVibrant.withValues(alpha: 0.14) : AppColors.surface(widget.isDark),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primaryVibrant : AppColors.border(widget.isDark),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: isSelected ? AppColors.primaryVibrant : AppColors.textMuted(widget.isDark)),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? AppColors.primaryVibrant : AppColors.textMain(widget.isDark),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuppliersGrid(bool isDark, bool isMobile) {
    if (_suppliers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(48),
          child: Text('No suppliers registered yet. Click "Add Vendor" to create one.', style: AppColors.muted(isDark)),
        ),
      );
    }

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: _suppliers.map((s) {
        return Container(
          width: isMobile ? double.infinity : 340,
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
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.indigo500.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      s['supplier_code']?.toString() ?? 'SUP',
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.indigo500),
                    ),
                  ),
                  Text(
                    s['payment_terms']?.toString() ?? 'Net 30',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textMuted(isDark)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                s['name']?.toString() ?? 'Vendor',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textMain(isDark)),
              ),
              const SizedBox(height: 6),
              Text(
                '${s['contact_person'] ?? 'Rep'} • ${s['phone'] ?? ''}',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted(isDark)),
              ),
              if ((s['gstin']?.toString() ?? '').isNotEmpty) ...[
                const SizedBox(height: 4),
                Text('GSTIN: ${s['gstin']}', style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: AppColors.emerald500, fontWeight: FontWeight.w700)),
              ],
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${s['po_count'] ?? 0} Orders Issued', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textMuted(isDark))),
                  Text(
                    '₹${(double.tryParse(s['total_purchased']?.toString() ?? '') ?? 0).toStringAsFixed(0)}',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.textMain(isDark)),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPurchaseOrdersList(bool isDark) {
    if (_purchaseOrders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(48),
          child: Text('No purchase orders yet.', style: AppColors.muted(isDark)),
        ),
      );
    }

    return Column(
      children: _purchaseOrders.map((po) {
        final isPending = po['status'] == 'PENDING';
        final items = List<dynamic>.from(po['items'] ?? []);

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface(isDark),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: isPending ? AppColors.amber500.withValues(alpha: 0.5) : AppColors.border(isDark)),
            boxShadow: AppDesign.cardShadow(isDark),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text(
                        po['po_id']?.toString() ?? 'PO',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.textMain(isDark)),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: (isPending ? AppColors.amber500 : AppColors.emerald500).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          po['status']?.toString() ?? 'PENDING',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isPending ? AppColors.amber500 : AppColors.emerald500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '₹${(double.tryParse(po['total_amount']?.toString() ?? '') ?? 0).toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.primaryVibrant),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Vendor: ${po['resolved_supplier_name'] ?? 'Vendor'} • ${items.length} line items',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted(isDark)),
              ),
              if (items.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: items.map((item) {
                    return Chip(
                      label: Text(
                        '${item['product_name']} × ${item['qty']}',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textMain(isDark)),
                      ),
                      color: WidgetStateProperty.all(AppColors.surfaceSubtle(isDark)),
                      side: BorderSide(color: AppColors.border(isDark)),
                    );
                  }).toList(),
                ),
              ],
              if (isPending) ...[
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    onPressed: () => _receivePo(po['po_id'].toString()),
                    icon: const Icon(Icons.inventory_rounded, size: 16),
                    label: const Text('Receive Shipment & Update Stock'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emerald500,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }
}
