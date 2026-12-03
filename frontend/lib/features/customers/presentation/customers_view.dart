import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/feedback_utils.dart';
import '../services/customer_service.dart';

class CustomersView extends StatefulWidget {
  final bool isDark;

  const CustomersView({super.key, required this.isDark});

  @override
  State<CustomersView> createState() => _CustomersViewState();
}

class _CustomersViewState extends State<CustomersView> {
  final _service = CustomerService();
  final _searchCtrl = TextEditingController();

  List<Map<String, dynamic>> _customers = [];
  bool _isLoading = true;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCustomers() async {
    setState(() => _isLoading = true);
    try {
      final list = await _service.getCustomers();
      if (mounted) {
        setState(() {
          _customers = list;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
        AppFeedback.showError(context, 'Failed to load CRM customer directory.');
      }
    }
  }

  void _showAddCustomerDialog([Map<String, dynamic>? existing]) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final phoneCtrl = TextEditingController(text: existing?['phone']?.toString() ?? '');
    final emailCtrl = TextEditingController(text: existing?['email']?.toString() ?? '');
    final addrCtrl = TextEditingController(text: existing?['address']?.toString() ?? '');
    final creditCtrl = TextEditingController(text: existing?['credit_balance']?.toString() ?? '0');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface(widget.isDark),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(existing == null ? 'Register CRM Customer' : 'Update Customer Ledger', style: AppColors.h2(widget.isDark)),
        content: SizedBox(
          width: 440,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name *'),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Phone Number'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email Address'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: creditCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Credit / Store Due Balance (₹)'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: addrCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Address'),
                ),
              ],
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
              final payload = {
                'name': nameCtrl.text.trim(),
                'phone': phoneCtrl.text.trim(),
                'email': emailCtrl.text.trim(),
                'address': addrCtrl.text.trim(),
                'credit_balance': double.tryParse(creditCtrl.text.trim()) ?? 0.0,
              };
              try {
                if (existing == null) {
                  await _service.createCustomer(payload);
                } else {
                  await _service.updateCustomer(existing['id'] as int, payload);
                }
                if (ctx.mounted) Navigator.pop(ctx);
                _loadCustomers();
                if (mounted) AppFeedback.showSuccess(context, 'Customer saved.');
              } catch (e) {
                if (mounted) AppFeedback.showError(context, e.toString());
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryVibrant,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Save Profile'),
          ),
        ],
      ),
    );
  }

  Future<void> _showOrderHistory(Map<String, dynamic> customer) async {
    try {
      final orders = await _service.getCustomerOrders(customer['id'] as int, customer['name'].toString());
      if (!mounted) return;

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surface(widget.isDark),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('${customer['name']} • Order History', style: AppColors.h2(widget.isDark)),
          content: SizedBox(
            width: 480,
            child: orders.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('No POS invoices recorded for this customer yet.', style: AppColors.muted(widget.isDark)),
                  )
                : SizedBox(
                    height: 300,
                    child: ListView.separated(
                      itemCount: orders.length,
                      separatorBuilder: (context, index) => const Divider(height: 1),
                      itemBuilder: (context, idx) {
                        final ord = orders[idx];
                        return ListTile(
                          title: Text(ord['invoice_id']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w800)),
                          subtitle: Text('Payment: ${ord['payment_method'] ?? 'CASH'}'),
                          trailing: Text(
                            '₹${(double.tryParse(ord['total_amount']?.toString() ?? '') ?? 0).toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.emerald500),
                          ),
                        );
                      },
                    ),
                  ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ],
        ),
      );
    } catch (e) {
      AppFeedback.showError(context, 'Failed to fetch customer order history.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final isMobile = MediaQuery.of(context).size.width < 900;

    final filtered = _customers.where((c) {
      if (_search.isEmpty) return true;
      final q = _search.toLowerCase();
      return (c['name'] ?? '').toString().toLowerCase().contains(q) ||
          (c['phone'] ?? '').toString().toLowerCase().contains(q) ||
          (c['customer_code'] ?? '').toString().toLowerCase().contains(q);
    }).toList();

    final totalPoints = _customers.fold<int>(0, (s, c) => s + (int.tryParse(c['loyalty_points']?.toString() ?? '') ?? 0));
    final totalDues = _customers.fold<double>(0.0, (s, c) => s + (double.tryParse(c['credit_balance']?.toString() ?? '') ?? 0));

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
                            color: AppColors.indigo500.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.groups_rounded, color: AppColors.indigo500, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            'Customer CRM & Loyalty Ledger',
                            style: AppColors.h1(isDark).copyWith(fontSize: isMobile ? 20 : 26),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Track loyal shoppers, automatic POS reward points, store credit balances, and lifetime spend.',
                      style: AppColors.muted(isDark),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _showAddCustomerDialog(),
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                label: const Text('Add Customer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryVibrant,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                ),
              ),
            ],
          ).animate().fadeIn(duration: 350.ms).slideY(begin: -0.05, end: 0),

          const SizedBox(height: 24),

          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _kpi('Registered Profiles', '${_customers.length}', 'Active CRM accounts', Icons.people_outline_rounded, AppColors.indigo500, isDark, isMobile),
              _kpi('Loyalty Points Pool', '$totalPoints pts', '1 pt earned per ₹100', Icons.stars_rounded, AppColors.amber500, isDark, isMobile),
              _kpi('Outstanding Dues', '₹${totalDues.toStringAsFixed(0)}', 'Pending store credit', Icons.account_balance_wallet_outlined, AppColors.rose500, isDark, isMobile),
            ],
          ),

          const SizedBox(height: 24),

          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _search = v),
            decoration: const InputDecoration(
              hintText: 'Search customers by name, phone, or CRM code...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),

          const SizedBox(height: 20),

          if (_isLoading)
            const Center(child: Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator()))
          else if (filtered.isEmpty)
            Center(child: Padding(padding: const EdgeInsets.all(48), child: Text('No customers match your search.', style: AppColors.muted(isDark))))
          else
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: filtered.map((c) {
                final dues = double.tryParse(c['credit_balance']?.toString() ?? '') ?? 0.0;
                final spent = double.tryParse(c['total_spent']?.toString() ?? '') ?? 0.0;
                final pts = int.tryParse(c['loyalty_points']?.toString() ?? '') ?? 0;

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
                          Text(
                            c['customer_code']?.toString() ?? 'CUST',
                            style: const TextStyle(fontFamily: 'monospace', fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.indigo500),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.amber500.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text('$pts pts', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.amber500)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        c['name']?.toString() ?? 'Customer',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textMain(isDark)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${c['phone'] ?? ''} • ${c['email'] ?? ''}',
                        style: TextStyle(fontSize: 12, color: AppColors.textMuted(isDark)),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 14),
                      const Divider(height: 1),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Lifetime Spend', style: TextStyle(fontSize: 10, color: AppColors.textMuted(isDark))),
                              Text('₹${spent.toStringAsFixed(0)}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.textMain(isDark))),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('Credit Due', style: TextStyle(fontSize: 10, color: AppColors.textMuted(isDark))),
                              Text(
                                '₹${dues.toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: dues > 0 ? AppColors.rose500 : AppColors.emerald500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _showOrderHistory(c),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.textMain(isDark),
                                side: BorderSide(color: AppColors.border(isDark)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              child: const Text('Orders', style: TextStyle(fontSize: 12)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _showAddCustomerDialog(c),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primaryVibrant,
                                side: BorderSide(color: AppColors.primaryVibrant.withValues(alpha: 0.4)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              child: const Text('Edit / Settle', style: TextStyle(fontSize: 12)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _kpi(String title, String val, String sub, IconData icon, Color color, bool isDark, bool isMobile) {
    return Container(
      width: isMobile ? double.infinity : 230,
      padding: const EdgeInsets.all(18),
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
              Icon(icon, size: 18, color: color),
            ],
          ),
          const SizedBox(height: 10),
          Text(val, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.textMain(isDark))),
          Text(sub, style: TextStyle(fontSize: 11, color: AppColors.textMuted(isDark))),
        ],
      ),
    );
  }
}
