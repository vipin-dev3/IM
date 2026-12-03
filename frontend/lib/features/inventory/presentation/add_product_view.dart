import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert' as convert;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/config/app_config.dart';
import '../../../core/demo/demo_store.dart';
import '../../../core/utils/feedback_utils.dart';
import '../../ai/services/ai_service.dart';

class AddProductView extends StatefulWidget {
  final bool isDark;
  final Map<String, dynamic>? productData;
  final VoidCallback onSaveComplete;

  const AddProductView({
    super.key, 
    required this.isDark, 
    this.productData, 
    required this.onSaveComplete,
  });

  @override
  State<AddProductView> createState() => _AddProductViewState();
}

class _AddProductViewState extends State<AddProductView> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isAiSuggesting = false;
  
  final _storage = const FlutterSecureStorage();
  final _aiService = AiService();

  late TextEditingController _nameCtrl, _brandCtrl, _gtinCtrl, _sizeCtrl, _costCtrl, _mrpCtrl, _qtyCtrl, _hsnCtrl, _powerCtrl;
  late TextEditingController _customCatCtrl, _customSubCatCtrl, _customColorCtrl, _customMaterialCtrl;

  String? _selectedCat;
  String? _selectedSubCat;
  String? _selectedColor;
  String? _selectedMaterial;
  String? _selectedUom = 'Pcs';

  final Map<String, List<String>> _categoryMap = {
    'Beverages': ['Water', 'Soda & Cold Drinks', 'Juices', 'Tea & Coffee', 'Energy Drinks', 'Other'],
    'Groceries & Food': ['Snacks & Chips', 'Chocolates & Sweets', 'Packaged Food', 'Dairy', 'Spices & Staples', 'Other'],
    'Apparel & Clothing': ['Shirts & T-Shirts', 'Pants & Jeans', 'Shoes & Sandals', 'Accessories', 'Other'],
    'Electronics': ['Mobile Phones', 'Chargers & Cables', 'Earphones & Audio', 'Smartwatches', 'Other'],
    'Stationery': ['Pens & Pencils', 'Notebooks', 'Files & Folders', 'Art Supplies', 'Other'],
    'Personal Care': ['Soap & Body Wash', 'Shampoo & Haircare', 'Deodorant & Perfume', 'Skincare', 'Other'],
    'Hardware & Tools': ['Hand Tools', 'Electrical', 'Plumbing', 'Paints', 'Other'],
  };

  List<String> get _categoryOptions => _categoryMap.keys.toList()..add('Other');

  List<String> get _currentSubCatOptions {
    if (_selectedCat == null || _selectedCat == 'Other' || !_categoryMap.containsKey(_selectedCat)) {
      return ['Other']; 
    }
    return _categoryMap[_selectedCat]!;
  }

  final List<String> _colorOptions = [
    'Black', 'White', 'Red', 'Blue', 'Green', 'Yellow', 'Grey', 'Orange', 
    'Pink', 'Purple', 'Brown', 'Silver', 'Gold', 'Clear', 'Other'
  ];

  final List<String> _materialOptions = [
    'Plastic', 'Wood', 'Metal', 'Glass', 'Rubber', 'Cotton', 'Paper', 
    'Cardboard', 'Ceramic', 'Leather', 'Synthetic', 'Other'
  ];

  final List<String> _uomOptions = ['Pcs', 'Kgs', 'Ltrs', 'Boxes', 'Pairs', 'Meters', 'Units'];

  @override
  void initState() {
    super.initState();
    final p = widget.productData;
    
    _nameCtrl = TextEditingController(text: p?['product_name'] ?? '');
    _brandCtrl = TextEditingController(text: p?['brand'] ?? '');
    _gtinCtrl = TextEditingController(text: p?['gtin'] ?? '');
    _sizeCtrl = TextEditingController(text: p?['size'] ?? '');
    _costCtrl = TextEditingController(text: p?['cost']?.toString() ?? '');
    _mrpCtrl = TextEditingController(text: p?['mrp']?.toString() ?? '');
    _qtyCtrl = TextEditingController(text: ''); 
    _hsnCtrl = TextEditingController(text: p?['hsn_code'] ?? '');
    _powerCtrl = TextEditingController(text: p?['power'] ?? ''); 

    _customCatCtrl = TextEditingController();
    _customSubCatCtrl = TextEditingController();
    _customColorCtrl = TextEditingController();
    _customMaterialCtrl = TextEditingController();

    _loadExistingCategoryData(p);
    _setupDropdown(p?['color'], _colorOptions, (v) => _selectedColor = v, _customColorCtrl);
    _setupDropdown(p?['material'], _materialOptions, (v) => _selectedMaterial = v, _customMaterialCtrl);

    if (p != null && p['uom'] != null && _uomOptions.contains(p['uom'])) _selectedUom = p['uom'];
  }

  void _loadExistingCategoryData(Map<String, dynamic>? p) {
    if (p == null) return;
    
    String? existingCat = p['category_id'] ?? p['category'];
    if (existingCat != null && existingCat.isNotEmpty) {
      if (_categoryOptions.contains(existingCat)) {
        _selectedCat = existingCat;
      } else {
        _selectedCat = 'Other';
        _customCatCtrl.text = existingCat;
      }
    }

    String? existingSubCat = p['sub_category_id'] ?? p['sub_category'];
    if (existingSubCat != null && existingSubCat.isNotEmpty) {
      if (_currentSubCatOptions.contains(existingSubCat)) {
        _selectedSubCat = existingSubCat;
      } else {
        _selectedSubCat = 'Other';
        _customSubCatCtrl.text = existingSubCat;
      }
    }
  }

  void _setupDropdown(String? existingValue, List<String> options, Function(String?) onSelected, TextEditingController customCtrl) {
    if (existingValue != null && existingValue.isNotEmpty) {
      if (options.contains(existingValue)) {
        onSelected(existingValue);
      } else {
        onSelected('Other');
        customCtrl.text = existingValue;
      }
    }
  }

  Future<void> _getAiSuggestions() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      AppFeedback.showWarning(context, "Enter product name first to generate AI attributes.");
      return;
    }

    setState(() => _isAiSuggesting = true);
    try {
      final suggestions = await _aiService.suggestProduct(name);
      setState(() {
        if (suggestions['category'] != null) {
          final cat = suggestions['category'];
          if (_categoryOptions.contains(cat)) {
            _selectedCat = cat;
          } else {
            _selectedCat = 'Other';
            _customCatCtrl.text = cat;
          }
        }
        
        if (suggestions['sub_category'] != null) {
          final subCat = suggestions['sub_category'];
          if (_currentSubCatOptions.contains(subCat)) {
            _selectedSubCat = subCat;
          } else {
            _selectedSubCat = 'Other';
            _customSubCatCtrl.text = subCat;
          }
        }

        if (suggestions['color'] != null) {
          final color = suggestions['color'];
          if (_colorOptions.contains(color)) {
            _selectedColor = color;
          } else {
            _selectedColor = 'Other';
            _customColorCtrl.text = color;
          }
        }

        if (suggestions['material'] != null) {
          final mat = suggestions['material'];
          if (_materialOptions.contains(mat)) {
            _selectedMaterial = mat;
          } else {
            _selectedMaterial = 'Other';
            _customMaterialCtrl.text = mat;
          }
        }

        if (suggestions['brand'] != null && _brandCtrl.text.isEmpty) {
          _brandCtrl.text = suggestions['brand'];
        }
      });
      if (mounted) {
        AppFeedback.showSuccess(context, "AI suggested attributes successfully!");
      }
    } catch (_) {
      if (mounted) AppFeedback.showError(context, "Failed to get AI suggestions.");
    } finally {
      if (mounted) setState(() => _isAiSuggesting = false);
    }
  }

  Future<void> _submitData() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    String finalCat = _selectedCat == 'Other' ? _customCatCtrl.text : (_selectedCat ?? '');
    String finalSubCat = _selectedSubCat == 'Other' ? _customSubCatCtrl.text : (_selectedSubCat ?? '');
    String finalColor = _selectedColor == 'Other' ? _customColorCtrl.text : (_selectedColor ?? '');
    String finalMaterial = _selectedMaterial == 'Other' ? _customMaterialCtrl.text : (_selectedMaterial ?? '');

    final payload = {
      "product_name": _nameCtrl.text.trim(),
      "brand": _brandCtrl.text.trim(),
      "category_id": finalCat,
      "sub_category_id": finalSubCat,
      "gtin": _gtinCtrl.text.trim(),
      "material": finalMaterial,
      "color": finalColor,
      "size": _sizeCtrl.text.trim(),
      "power": _powerCtrl.text.trim(), 
      "uom": _selectedUom,
      "hsn_code": _hsnCtrl.text.trim(),
      "cost": _costCtrl.text.isEmpty ? 0 : double.parse(_costCtrl.text),
      "mrp": _mrpCtrl.text.isEmpty ? 0 : double.parse(_mrpCtrl.text),
    };

    try {
      if (DemoStore.instance.isDemoMode) {
        if (widget.productData == null) {
          payload["quantity"] = _qtyCtrl.text.isEmpty ? 0 : int.parse(_qtyCtrl.text);
          DemoStore.instance.addProduct(payload);
        } else {
          DemoStore.instance.updateProduct(widget.productData!['product_code'], payload);
        }
        widget.onSaveComplete();
        return;
      }

      String? token = await _storage.read(key: 'jwt_token');
      final headers = {
        "Content-Type": "application/json",
        if (token != null) "Authorization": "Bearer $token"
      };

      http.Response res;
      if (widget.productData == null) {
        payload["quantity"] = _qtyCtrl.text.isEmpty ? 0 : int.parse(_qtyCtrl.text);
        res = await http.post(
          Uri.parse('${AppConfig.baseUrl}/products'), 
          headers: headers,
          body: convert.jsonEncode(payload)
        );
      } else {
        String code = widget.productData!['product_code'];
        res = await http.put(
          Uri.parse('${AppConfig.baseUrl}/products/$code'),
          headers: headers,
          body: convert.jsonEncode(payload)
        );
      }

      if (res.statusCode == 201 || res.statusCode == 200) {
        widget.onSaveComplete();
      } else if (res.statusCode == 401 || res.statusCode == 403) {
        if (mounted) AppFeedback.showError(context, "Unauthorized session. Please log in again.");
      } else {
        final error = convert.jsonDecode(res.body)['error'];
        if (mounted) AppFeedback.showError(context, "Error: $error");
      }
    } catch (e) {
      if (mounted) AppFeedback.showError(context, "Connection failed. Please verify network.");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _brandCtrl.dispose();
    _gtinCtrl.dispose();
    _sizeCtrl.dispose();
    _costCtrl.dispose();
    _mrpCtrl.dispose();
    _qtyCtrl.dispose();
    _hsnCtrl.dispose();
    _powerCtrl.dispose();
    _customCatCtrl.dispose();
    _customSubCatCtrl.dispose();
    _customColorCtrl.dispose();
    _customMaterialCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isEditing = widget.productData != null;
    final cost = double.tryParse(_costCtrl.text) ?? 0.0;
    final mrp = double.tryParse(_mrpCtrl.text) ?? 0.0;
    final profit = (mrp > cost) ? (mrp - cost) : 0.0;
    final marginPct = (mrp > 0 && profit > 0) ? ((profit / mrp) * 100) : 0.0;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isEditing ? "Edit Master SKU" : "Register Master Product",
                    style: AppColors.h1(widget.isDark),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isEditing ? "Update specifications and retail pricing" : "Add a brand new SKU to the enterprise catalog",
                    style: TextStyle(color: AppColors.textMuted(widget.isDark), fontSize: 13),
                  ),
                ],
              ),
              TextButton.icon(
                icon: const Icon(Icons.close_rounded, size: 18),
                label: const Text("Cancel"),
                onPressed: widget.onSaveComplete,
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // AI Suggestion Banner
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: AppColors.aiBannerGradient,
              borderRadius: BorderRadius.circular(16),
              boxShadow: AppDesign.glowShadow(AppColors.primaryIndigo, opacity: 0.25),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 14),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "AI Auto-Attribute Predictor",
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        Text(
                          "Type product name and auto-fill category, brand, & color",
                          style: TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: _isAiSuggesting ? null : _getAiSuggestions,
                  icon: _isAiSuggesting 
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(color: AppColors.primaryVibrant, strokeWidth: 2))
                      : const Icon(Icons.bolt_rounded, size: 16),
                  label: const Text("Auto-Fill with AI", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primaryVibrant,
                    elevation: 1,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Main Form Card
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.surface(widget.isDark),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border(widget.isDark).withValues(alpha: 0.7)),
              boxShadow: AppDesign.cardShadow(widget.isDark),
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section 1: Core Identity
                  _buildSectionHeader("1. Product Identity"),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        flex: 6,
                        child: _buildTextField(
                          controller: _nameCtrl,
                          label: "Product Name *",
                          icon: Icons.label_outline_rounded,
                          validator: (v) => v == null || v.trim().isEmpty ? "Product Name is required" : null,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        flex: 4,
                        child: _buildTextField(
                          controller: _brandCtrl,
                          label: "Brand / Manufacturer",
                          icon: Icons.business_outlined,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          controller: _gtinCtrl,
                          label: "Barcode / GTIN / EAN",
                          icon: Icons.qr_code_rounded,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _buildTextField(
                          controller: _hsnCtrl,
                          label: "HSN Tax Code",
                          icon: Icons.receipt_long_outlined,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 26),
                  const Divider(height: 1),
                  const SizedBox(height: 22),

                  // Section 2: Classification
                  _buildSectionHeader("2. Classification & Packaging"),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedCat,
                          dropdownColor: AppColors.surface(widget.isDark),
                          style: TextStyle(color: AppColors.textMain(widget.isDark), fontSize: 13),
                          decoration: InputDecoration(
                            labelText: "Category *",
                            prefixIcon: const Icon(Icons.category_outlined, size: 20),
                            filled: true,
                            fillColor: AppColors.inputBg(widget.isDark),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                          ),
                          items: _categoryOptions.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                          onChanged: (val) {
                            setState(() {
                              _selectedCat = val;
                              _selectedSubCat = null;
                            });
                          },
                          validator: (v) => v == null ? "Select Category" : null,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedSubCat,
                          dropdownColor: AppColors.surface(widget.isDark),
                          style: TextStyle(color: AppColors.textMain(widget.isDark), fontSize: 13),
                          decoration: InputDecoration(
                            labelText: "Sub-Category",
                            prefixIcon: const Icon(Icons.subdirectory_arrow_right_rounded, size: 20),
                            filled: true,
                            fillColor: AppColors.inputBg(widget.isDark),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                          ),
                          items: _currentSubCatOptions.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                          onChanged: (val) => setState(() => _selectedSubCat = val),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedUom,
                          dropdownColor: AppColors.surface(widget.isDark),
                          style: TextStyle(color: AppColors.textMain(widget.isDark), fontSize: 13),
                          decoration: InputDecoration(
                            labelText: "Unit of Measure (UOM)",
                            prefixIcon: const Icon(Icons.straighten_rounded, size: 20),
                            filled: true,
                            fillColor: AppColors.inputBg(widget.isDark),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                          ),
                          items: _uomOptions.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                          onChanged: (val) => setState(() => _selectedUom = val),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 26),
                  const Divider(height: 1),
                  const SizedBox(height: 22),

                  // Section 3: Financials & Live Profit Margin Card
                  _buildSectionHeader("3. Financials & Retail Profit Margin"),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 6,
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _buildTextField(
                                    controller: _costCtrl,
                                    label: "Base Cost Price (₹) *",
                                    icon: Icons.money_off_rounded,
                                    keyboardType: TextInputType.number,
                                    onChanged: (_) => setState(() {}),
                                    validator: (v) => v == null || v.trim().isEmpty ? "Required" : null,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: _buildTextField(
                                    controller: _mrpCtrl,
                                    label: "Selling M.R.P (₹) *",
                                    icon: Icons.attach_money_rounded,
                                    keyboardType: TextInputType.number,
                                    onChanged: (_) => setState(() {}),
                                    validator: (v) => v == null || v.trim().isEmpty ? "Required" : null,
                                  ),
                                ),
                              ],
                            ),
                            if (!isEditing) ...[
                              const SizedBox(height: 16),
                              _buildTextField(
                                controller: _qtyCtrl,
                                label: "Initial Physical Inventory Units *",
                                icon: Icons.inventory_rounded,
                                keyboardType: TextInputType.number,
                                validator: (v) => v == null || v.trim().isEmpty ? "Quantity is required" : null,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),
                      // Live Profit Margin Radar Card
                      Expanded(
                        flex: 4,
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: AppColors.inputBg(widget.isDark),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border(widget.isDark).withValues(alpha: 0.6)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text("Profit Margin Calculator", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark))),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: marginPct >= 20 ? AppColors.success.withValues(alpha: 0.15) : AppColors.accentAmber.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      "${marginPct.toStringAsFixed(1)}% Margin",
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: marginPct >= 20 ? AppColors.success : AppColors.accentAmber,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text("Net Profit / Unit:", style: TextStyle(fontSize: 12, color: AppColors.textMuted(widget.isDark))),
                                  Text("₹${profit.toStringAsFixed(2)}", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.success)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text("Markup Multiplier:", style: TextStyle(fontSize: 12, color: AppColors.textMuted(widget.isDark))),
                                  Text(cost > 0 ? "${(mrp / cost).toStringAsFixed(2)}×" : "—", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark))),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 26),
                  const Divider(height: 1),
                  const SizedBox(height: 22),

                  // Section 4: Physical Specs
                  _buildSectionHeader("4. Technical & Physical Specifications"),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedColor,
                          dropdownColor: AppColors.surface(widget.isDark),
                          style: TextStyle(color: AppColors.textMain(widget.isDark), fontSize: 13),
                          decoration: InputDecoration(
                            labelText: "Color",
                            prefixIcon: const Icon(Icons.palette_outlined, size: 20),
                            filled: true,
                            fillColor: AppColors.inputBg(widget.isDark),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                          ),
                          items: _colorOptions.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                          onChanged: (val) => setState(() => _selectedColor = val),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedMaterial,
                          dropdownColor: AppColors.surface(widget.isDark),
                          style: TextStyle(color: AppColors.textMain(widget.isDark), fontSize: 13),
                          decoration: InputDecoration(
                            labelText: "Material",
                            prefixIcon: const Icon(Icons.widgets_outlined, size: 20),
                            filled: true,
                            fillColor: AppColors.inputBg(widget.isDark),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                          ),
                          items: _materialOptions.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                          onChanged: (val) => setState(() => _selectedMaterial = val),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _buildTextField(
                          controller: _sizeCtrl,
                          label: "Size / Dimensions",
                          icon: Icons.aspect_ratio_rounded,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),

                  // Save & Action Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: widget.onSaveComplete,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text("Discard Changes", style: TextStyle(color: AppColors.textMuted(widget.isDark))),
                      ),
                      const SizedBox(width: 14),
                      ElevatedButton(
                        onPressed: _isLoading ? null : _submitData,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryVibrant,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 2,
                        ),
                        child: _isLoading 
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : Text(
                                isEditing ? "Save Modifications" : "Register Product",
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        color: AppColors.textMain(widget.isDark),
        letterSpacing: -0.2,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    void Function(String)? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      onChanged: onChanged,
      style: TextStyle(color: AppColors.textMain(widget.isDark), fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        filled: true,
        fillColor: AppColors.inputBg(widget.isDark),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
      ),
    );
  }
}
