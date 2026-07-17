import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert' as convert;
import 'package:flutter_secure_storage/flutter_secure_storage.dart'; // NEW: For secure API requests
import '../core/theme.dart';
import '../core/config.dart';
import '../services/ai_service.dart';

class AddProductView extends StatefulWidget {
  final bool isDark;
  final Map<String, dynamic>? productData;
  final VoidCallback onSaveComplete;

  const AddProductView({super.key, required this.isDark, this.productData, required this.onSaveComplete});

  @override
  State<AddProductView> createState() => _AddProductViewState();
}

class _AddProductViewState extends State<AddProductView> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  
  // NEW: Secure storage instance
  final _storage = const FlutterSecureStorage();
  final _aiService = AiService();

  // Controllers
  late TextEditingController _nameCtrl, _brandCtrl, _gtinCtrl, _sizeCtrl, _costCtrl, _mrpCtrl, _qtyCtrl, _hsnCtrl, _powerCtrl;
  late TextEditingController _customCatCtrl, _customSubCatCtrl, _customColorCtrl, _customMaterialCtrl;

  String? _selectedCat;
  String? _selectedSubCat;
  String? _selectedColor;
  String? _selectedMaterial;
  String? _selectedUom = 'Pcs';

  // ==========================================
  // SUPER SIMPLE CASCADING LISTS
  // ==========================================
  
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
    
    String? existingCat = p['category_id'];
    if (existingCat != null && existingCat.isNotEmpty) {
      if (_categoryOptions.contains(existingCat)) {
        _selectedCat = existingCat;
      } else {
        _selectedCat = 'Other';
        _customCatCtrl.text = existingCat;
      }
    }

    String? existingSubCat = p['sub_category_id'];
    if (existingSubCat != null && existingSubCat.isNotEmpty) {
      if (_currentSubCatOptions.contains(existingSubCat)) {
        _selectedSubCat = existingSubCat;
      } else {
        _selectedSubCat = 'Other';
        _customSubCatCtrl.text = existingSubCat;
      }
    }
  }

  Future<void> _getAiSuggestions() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please enter a product name first")));
      return;
    }

    setState(() => _isLoading = true);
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
          final material = suggestions['material'];
          if (_materialOptions.contains(material)) {
            _selectedMaterial = material;
          } else {
            _selectedMaterial = 'Other';
            _customMaterialCtrl.text = material;
          }
        }
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("AI suggestions applied!")));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("AI Error: ${e.toString()}")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _setupDropdown(dynamic existingValue, List<String> options, Function(String?) setSelection, TextEditingController customCtrl) {
    if (existingValue != null && existingValue.toString().isNotEmpty) {
      if (options.contains(existingValue)) {
        setSelection(existingValue);
      } else {
        setSelection('Other');
        customCtrl.text = existingValue;
      }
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
      "product_name": _nameCtrl.text,
      "brand": _brandCtrl.text,
      "category_id": finalCat,
      "sub_category_id": finalSubCat,
      "gtin": _gtinCtrl.text,
      "material": finalMaterial,
      "color": finalColor,
      "size": _sizeCtrl.text,
      "power": _powerCtrl.text, 
      "uom": _selectedUom,
      "hsn_code": _hsnCtrl.text,
      "cost": _costCtrl.text.isEmpty ? 0 : double.parse(_costCtrl.text),
      "mrp": _mrpCtrl.text.isEmpty ? 0 : double.parse(_mrpCtrl.text),
    };

    try {
      // NEW: Securely fetch the JWT token
      String? token = await _storage.read(key: 'jwt_token');
      
      // NEW: Prepare headers with the Authorization Bearer token
      final headers = {
        "Content-Type": "application/json",
        if (token != null) "Authorization": "Bearer $token"
      };

      http.Response res;
      if (widget.productData == null) {
        payload["quantity"] = _qtyCtrl.text.isEmpty ? 0 : int.parse(_qtyCtrl.text);
        res = await http.post(
          Uri.parse('${AppConfig.baseUrl}/products'), 
          headers: headers, // Applied Secure Headers
          body: convert.jsonEncode(payload)
        );
      } else {
        String code = widget.productData!['product_code'];
        res = await http.put(
          Uri.parse('${AppConfig.baseUrl}/products/$code'),
          headers: headers, // Applied Secure Headers
          body: convert.jsonEncode(payload)
        );
      }

      if (res.statusCode == 201 || res.statusCode == 200) {
        widget.onSaveComplete();
      } else if (res.statusCode == 401 || res.statusCode == 403) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Error: Unauthorized. Please log in again."), backgroundColor: Colors.red));
      } else {
        final error = convert.jsonDecode(res.body)['error'];
        if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $error"), backgroundColor: Colors.red));
      }
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Network Error: ${e.toString()}"), backgroundColor: Colors.red));
    } finally {
      if(mounted) setState(() => _isLoading = false);
    }
  }


  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.productData == null ? "Add New Product" : "Edit Product", 
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.textMain(widget.isDark), letterSpacing: -1)
              ),
              if (widget.productData != null)
                TextButton.icon(
                  icon: const Icon(Icons.close_rounded), label: const Text("Cancel"),
                  onPressed: widget.onSaveComplete,
                  style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                )
            ],
          ),
          const SizedBox(height: 24),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface(widget.isDark),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border(widget.isDark).withOpacity(0.5)),
              boxShadow: AppDesign.softShadow,
            ),
            padding: const EdgeInsets.all(32.0),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionTitle("1. Core Identification"),
                      _buildResponsiveRow([
                        _buildTextFieldWithAi(_nameCtrl, "Product Name *", isRequired: true, icon: Icons.shopping_bag_outlined, onAiTap: _getAiSuggestions),
                        _buildTextField(_brandCtrl, "Brand *", isRequired: true, icon: Icons.branding_watermark_outlined),
                      ], constraints),
                      
                      _buildResponsiveRow([
                        _buildDropdownWithOther("Category *", _categoryOptions, _selectedCat, _customCatCtrl, (v) {
                          setState(() {
                            _selectedCat = v;
                            _selectedSubCat = null; 
                            _customSubCatCtrl.clear();
                          });
                        }, isRequired: true),
                        
                        _buildDropdownWithOther("Sub Category *", _currentSubCatOptions, _selectedSubCat, _customSubCatCtrl, (v) {
                          setState(() => _selectedSubCat = v);
                        }, isRequired: true),
                      ], constraints),
                      
                      _buildResponsiveRow([
                        _buildTextField(_gtinCtrl, "GTIN / Barcode", icon: Icons.qr_code_rounded),
                        _buildTextField(_hsnCtrl, "HSN Code", icon: Icons.account_balance_rounded),
                      ], constraints),

                      const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Divider(height: 1)),
                      
                      _buildSectionTitle("2. Specifications"),
                      _buildResponsiveRow([
                        _buildDropdownWithOther("Color *", _colorOptions, _selectedColor, _customColorCtrl, (v) => setState(() => _selectedColor = v), isRequired: true),
                        _buildTextField(_sizeCtrl, "Size", icon: Icons.straighten_rounded),
                        _buildDropdownWithOther("Material", _materialOptions, _selectedMaterial, _customMaterialCtrl, (v) => setState(() => _selectedMaterial = v), isRequired: false),
                      ], constraints),
                      _buildResponsiveRow([
                        _buildTextField(_powerCtrl, "Power", icon: Icons.bolt_rounded),
                        _buildScrollableDropdown("Unit of Measure", _uomOptions, _selectedUom, (val) => setState(() => _selectedUom = val)),
                      ], constraints),

                      const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Divider(height: 1)),

                      _buildSectionTitle("3. Financials & Stock"),
                      _buildResponsiveRow([
                        _buildTextField(_costCtrl, "Cost Price (₹)", isNum: true, icon: Icons.payments_outlined),
                        _buildTextField(_mrpCtrl, "M.R.P (₹)", isNum: true, icon: Icons.sell_outlined),
                        if (widget.productData == null) 
                          _buildTextField(_qtyCtrl, "Initial Stock Qty", isNum: true, icon: Icons.warehouse_outlined)
                        else 
                          const SizedBox(), 
                      ], constraints),

                      const SizedBox(height: 40),
                      SizedBox(
                        width: double.infinity,
                        height: 60,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary, 
                            foregroundColor: Colors.white,
                            shape: const StadiumBorder(),
                            elevation: 4,
                          ),
                          onPressed: _isLoading ? null : _submitData,
                          child: _isLoading 
                            ? const CircularProgressIndicator(color: Colors.white) 
                            : Text(widget.productData == null ? "Register Product" : "Save Changes", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      )
                    ],
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary)),
    );
  }

  Widget _buildResponsiveRow(List<Widget> children, BoxConstraints constraints) {
    if (constraints.maxWidth < 600) {
      return Column(children: children.map((c) => Padding(padding: const EdgeInsets.only(bottom: 16), child: c)).toList());
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children.map((c) => Expanded(child: Padding(padding: EdgeInsets.only(right: children.last == c ? 0 : 16), child: c))).toList()
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, {bool isRequired = false, bool isNum = false, IconData? icon}) {
    return TextFormField(
      controller: controller,
      keyboardType: isNum ? TextInputType.number : TextInputType.text,
      style: TextStyle(color: AppColors.textMain(widget.isDark)),
      validator: (value) => (isRequired && (value == null || value.isEmpty)) ? 'Required Field' : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon != null ? Icon(icon, color: AppColors.textMuted(widget.isDark)) : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Widget _buildTextFieldWithAi(TextEditingController controller, String label, {bool isRequired = false, bool isNum = false, IconData? icon, required VoidCallback onAiTap}) {
    return TextFormField(
      controller: controller,
      keyboardType: isNum ? TextInputType.number : TextInputType.text,
      style: TextStyle(color: AppColors.textMain(widget.isDark)),
      validator: (value) => (isRequired && (value == null || value.isEmpty)) ? 'Required Field' : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon != null ? Icon(icon, color: AppColors.textMuted(widget.isDark)) : null,
        suffixIcon: IconButton(
          icon: Image.asset('assets/images/ai_logo.png', width: 24, height: 24),
          tooltip: "Get AI Suggestions",
          onPressed: onAiTap,
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Widget _buildScrollableDropdown(String label, List<String> options, String? currentValue, ValueChanged<String?> onChanged, {bool isRequired = false}) {
    String? safeValue = (currentValue != null && options.contains(currentValue)) ? currentValue : null;

    return DropdownButtonFormField<String>(
      value: safeValue,
      validator: (value) => (isRequired && (value == null || value.isEmpty)) ? 'Required Field' : null,
      decoration: InputDecoration(labelText: label, border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
      dropdownColor: AppColors.surface(widget.isDark),
      style: TextStyle(color: AppColors.textMain(widget.isDark)),
      menuMaxHeight: 300, 
      items: options.map((String val) {
        return DropdownMenuItem(value: val, child: Text(val));
      }).toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildDropdownWithOther(String label, List<String> options, String? currentValue, TextEditingController customCtrl, ValueChanged<String?> onChanged, {bool isRequired = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildScrollableDropdown(label, options, currentValue, onChanged, isRequired: isRequired),
        if (currentValue == 'Other') ...[
          const SizedBox(height: 12),
          _buildTextField(customCtrl, "Please Specify $label *", isRequired: true),
        ]
      ],
    );
  }
}
