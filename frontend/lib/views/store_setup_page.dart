import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/store_service.dart';
import '../services/auth_service.dart';

class StoreSetupPage extends StatefulWidget {
  final bool isDark;
  final VoidCallback onSetupComplete;
  final AuthService authService;

  const StoreSetupPage({
    super.key,
    required this.isDark,
    required this.onSetupComplete,
    required this.authService,
  });

  @override
  State<StoreSetupPage> createState() => _StoreSetupPageState();
}

class _StoreSetupPageState extends State<StoreSetupPage> {
  final _formKey = GlobalKey<FormState>();
  final _storeService = StoreService();

  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _gstinController = TextEditingController();
  final _emailController = TextEditingController();
  final _contactController = TextEditingController();

  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _gstinController.dispose();
    _emailController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final result = await _storeService.createStore({
      'store_name': _nameController.text.trim(),
      'store_address': _addressController.text.trim(),
      'gstin': _gstinController.text.trim(),
      'email': _emailController.text.trim(),
      'contact_number': _contactController.text.trim(),
    });

    if (mounted) {
      setState(() => _isLoading = false);
      if (result != null && result['store_id'] != null) {
        await widget.authService.updateStoreId(
          int.parse(result['store_id'].toString()),
          result['token']?.toString(), // NEW: Token Promotion
        );
        widget.onSetupComplete();
      } else {
        final error = result?['error'] ?? 'Failed to register store. Please try again.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg(widget.isDark),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.1),
                        blurRadius: 30,
                        offset: const Offset(0, 10),
                      )
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Image.asset('assets/images/app_icon.png', height: 100, width: 100),
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  "Register Your Store",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textMain(widget.isDark),
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  "Set up your isolated business environment",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textMuted(widget.isDark), fontWeight: FontWeight.w500, fontSize: 16),
                ),
                const SizedBox(height: 48),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface(widget.isDark),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.border(widget.isDark).withOpacity(0.5)),
                    boxShadow: AppDesign.softShadow,
                  ),
                  padding: const EdgeInsets.all(32),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildTextField(_nameController, "Store Name", Icons.business, required: true),
                        const SizedBox(height: 20),
                        _buildTextField(_addressController, "Store Address", Icons.location_on, required: true, maxLines: 2),
                        const SizedBox(height: 20),
                        _buildTextField(_gstinController, "GSTIN (Optional)", Icons.receipt),
                        const SizedBox(height: 20),
                        _buildTextField(_emailController, "Store Email", Icons.email, required: true, isEmail: true),
                        const SizedBox(height: 20),
                        _buildTextField(_contactController, "Contact Number", Icons.phone, required: true),
                        const SizedBox(height: 40),
                        SizedBox(
                          height: 60,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              elevation: 0,
                            ),
                            onPressed: _isLoading ? null : _submit,
                            child: _isLoading
                                ? const CircularProgressIndicator(color: Colors.white)
                                : const Text("Complete Setup", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {bool required = false, bool isEmail = false, int maxLines = 1}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      style: TextStyle(color: AppColors.textMain(widget.isDark)),
      validator: (v) {
        if (required && (v == null || v.trim().isEmpty)) return "$label is required";
        if (isEmail && v != null && !v.contains('@')) return "Enter a valid email";
        return null;
      },
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
      ),
    );
  }
}
