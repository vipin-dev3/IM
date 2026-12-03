import 'package:flutter/foundation.dart';

/// Client-side stateful sandbox powering Interactive Live Demo Mode
/// (ideal for static GitHub Pages hosting without a live PostgreSQL server).
class DemoStore extends ChangeNotifier {
  DemoStore._internal() {
    _seedData();
  }

  static final DemoStore instance = DemoStore._internal();

  bool _isDemoMode = false;
  bool get isDemoMode => _isDemoMode;

  void enterDemoMode() {
    if (!_isDemoMode) {
      _isDemoMode = true;
      _seedData();
      notifyListeners();
    }
  }

  void exitDemoMode() {
    _isDemoMode = false;
    notifyListeners();
  }

  void resetDemoData() {
    _seedData();
    notifyListeners();
  }

  late Map<String, dynamic> storeProfile;
  late List<Map<String, dynamic>> products;
  late List<Map<String, dynamic>> hsnMaster;
  late List<Map<String, dynamic>> suppliers;
  late List<Map<String, dynamic>> purchaseOrders;
  late List<Map<String, dynamic>> customers;
  late List<Map<String, dynamic>> invoices;
  late List<Map<String, dynamic>> auditLogs;

  void _seedData() {
    storeProfile = {
      'id': 1,
      'store_name': 'NexaMart Flagship Retail',
      'store_address': '42 MG Road, Indiranagar, Bengaluru, Karnataka 560038',
      'gstin': '29AABCN1234F1Z5',
      'email': 'ops@nexamart-demo.io',
      'contact_number': '+91 98450 11223',
    };

    hsnMaster = [
      {
        'hsnid': 'HSN-851801',
        'category': 'Electronics',
        'product_sub_type': 'Wireless Audio',
        'hsn_code': '8518',
        'uqc': 'PCS',
        'description': 'Wireless headphones, earbuds & portable speakers',
        'gst_rate': 18.0,
        'status': 'ACTIVE',
      },
      {
        'hsnid': 'HSN-850402',
        'category': 'Electronics',
        'product_sub_type': 'Chargers & Power',
        'hsn_code': '8504',
        'uqc': 'PCS',
        'description': 'USB-C GaN fast chargers & adapters',
        'gst_rate': 18.0,
        'status': 'ACTIVE',
      },
      {
        'hsnid': 'HSN-610903',
        'category': 'Apparel & Clothing',
        'product_sub_type': 'T-Shirts & Casuals',
        'hsn_code': '6109',
        'uqc': 'PCS',
        'description': 'Knitted cotton t-shirts and polo apparel',
        'gst_rate': 12.0,
        'status': 'ACTIVE',
      },
      {
        'hsnid': 'HSN-640304',
        'category': 'Apparel & Clothing',
        'product_sub_type': 'Footwear',
        'hsn_code': '6403',
        'uqc': 'PRS',
        'description': 'Running sneakers and athletic footwear',
        'gst_rate': 12.0,
        'status': 'ACTIVE',
      },
      {
        'hsnid': 'HSN-220205',
        'category': 'Beverages',
        'product_sub_type': 'Energy & Cold Drinks',
        'hsn_code': '2202',
        'uqc': 'PCS',
        'description': 'Craft beverages and sparkling refreshments',
        'gst_rate': 18.0,
        'status': 'ACTIVE',
      },
      {
        'hsnid': 'HSN-482006',
        'category': 'Stationery',
        'product_sub_type': 'Notebooks & Journals',
        'hsn_code': '4820',
        'uqc': 'PCS',
        'description': 'Hardbound executive journals & stationery',
        'gst_rate': 12.0,
        'status': 'ACTIVE',
      },
    ];

    products = [
      {
        'product_code': 'PRD-1001',
        'gtin': '8901234500011',
        'product_name': 'AeroSound ANC Headphones',
        'brand': 'Sonyx',
        'category_id': 'Electronics',
        'sub_category_id': 'Earphones & Audio',
        'hsn_code': '8518',
        'uom': 'Pcs',
        'material': 'Plastic',
        'color': 'Black',
        'size': 'STD',
        'sku': 'SONY-EA-PL-BL-00',
        'cost': 2450.0,
        'mrp': 3999.0,
        'gst_rate': 18.0,
        'total_quantity': 24,
        'reorder_level': 6,
      },
      {
        'product_code': 'PRD-1002',
        'gtin': '8901234500028',
        'product_name': 'VoltPro 65W GaN Charger',
        'brand': 'Ankerz',
        'category_id': 'Electronics',
        'sub_category_id': 'Chargers & Cables',
        'hsn_code': '8504',
        'uom': 'Pcs',
        'material': 'Metal',
        'color': 'White',
        'size': '65W',
        'sku': 'ANKE-CC-ME-WH-65',
        'cost': 1150.0,
        'mrp': 1999.0,
        'gst_rate': 18.0,
        'total_quantity': 4,
        'reorder_level': 8,
      },
      {
        'product_code': 'PRD-1003',
        'gtin': '8901234500035',
        'product_name': 'Supima Cotton Crew Tee',
        'brand': 'UrbanThread',
        'category_id': 'Apparel & Clothing',
        'sub_category_id': 'Shirts & T-Shirts',
        'hsn_code': '6109',
        'uom': 'Pcs',
        'material': 'Cotton',
        'color': 'Blue',
        'size': '40',
        'sku': 'URBA-ST-CO-BL-40',
        'cost': 420.0,
        'mrp': 899.0,
        'gst_rate': 12.0,
        'total_quantity': 42,
        'reorder_level': 10,
      },
      {
        'product_code': 'PRD-1004',
        'gtin': '8901234500042',
        'product_name': 'CloudStride Running Sneakers',
        'brand': 'Kinetix',
        'category_id': 'Apparel & Clothing',
        'sub_category_id': 'Shoes & Sandals',
        'hsn_code': '6403',
        'uom': 'Pairs',
        'material': 'Synthetic',
        'color': 'Grey',
        'size': '42',
        'sku': 'KINE-SS-SY-GR-42',
        'cost': 1850.0,
        'mrp': 3499.0,
        'gst_rate': 12.0,
        'total_quantity': 3,
        'reorder_level': 5,
      },
      {
        'product_code': 'PRD-1005',
        'gtin': '8901234500059',
        'product_name': 'Artisan Cold Brew Bottle',
        'brand': 'RoastCraft',
        'category_id': 'Beverages',
        'sub_category_id': 'Tea & Coffee',
        'hsn_code': '2202',
        'uom': 'Pcs',
        'material': 'Glass',
        'color': 'Brown',
        'size': '250',
        'sku': 'ROAS-TC-GL-BR-25',
        'cost': 75.0,
        'mrp': 160.0,
        'gst_rate': 18.0,
        'total_quantity': 68,
        'reorder_level': 15,
      },
      {
        'product_code': 'PRD-1006',
        'gtin': '8901234500066',
        'product_name': 'ChronoFit AMOLED Watch',
        'brand': 'PulseTech',
        'category_id': 'Electronics',
        'sub_category_id': 'Smartwatches',
        'hsn_code': '8518',
        'uom': 'Pcs',
        'material': 'Metal',
        'color': 'Silver',
        'size': '44',
        'sku': 'PULS-SM-ME-SI-44',
        'cost': 3200.0,
        'mrp': 5499.0,
        'gst_rate': 18.0,
        'total_quantity': 0,
        'reorder_level': 4,
      },
      {
        'product_code': 'PRD-1007',
        'gtin': '8901234500073',
        'product_name': 'Moleskine Hardcover Journal',
        'brand': 'PaperHaus',
        'category_id': 'Stationery',
        'sub_category_id': 'Notebooks',
        'hsn_code': '4820',
        'uom': 'Pcs',
        'material': 'Paper',
        'color': 'Black',
        'size': 'A5',
        'sku': 'PAPE-NO-PA-BL-05',
        'cost': 260.0,
        'mrp': 549.0,
        'gst_rate': 12.0,
        'total_quantity': 31,
        'reorder_level': 8,
      },
    ];

    suppliers = [
      {
        'id': 1,
        'supplier_code': 'SUP-101',
        'name': 'Apex Electronics Distribution',
        'contact_person': 'Rajesh Verma',
        'phone': '+91 98110 45678',
        'email': 'orders@apexelectronics.in',
        'gstin': '27AABCA4567D1Z2',
        'address': 'Andheri East Industrial Estate, Mumbai',
        'payment_terms': 'Net 30',
        'po_count': 2,
        'total_purchased': 74500.0,
      },
      {
        'id': 2,
        'supplier_code': 'SUP-102',
        'name': 'Vanguard Apparel Mills',
        'contact_person': 'Meera Nair',
        'phone': '+91 97400 88211',
        'email': 'dispatch@vanguardmills.com',
        'gstin': '33AAACV8910E1Z9',
        'address': 'Tiruppur Textile Park, Tamil Nadu',
        'payment_terms': 'Net 15',
        'po_count': 1,
        'total_purchased': 29500.0,
      },
      {
        'id': 3,
        'supplier_code': 'SUP-103',
        'name': 'CraftBev & Gourmet Supply',
        'contact_person': 'Kabir Shetty',
        'phone': '+91 99001 23456',
        'email': 'supply@craftbev.co',
        'gstin': '29AAACC7788K1Z1',
        'address': 'Whitefield Logistics Hub, Bengaluru',
        'payment_terms': 'COD / Immediate',
        'po_count': 0,
        'total_purchased': 0.0,
      },
    ];

    purchaseOrders = [
      {
        'po_id': 'PO-2026-019',
        'supplier_id': 1,
        'resolved_supplier_name': 'Apex Electronics Distribution',
        'status': 'PENDING',
        'total_amount': 34500.0,
        'notes': 'Urgent restock for smartwatches & GaN chargers',
        'created_at': DateTime.now().subtract(const Duration(hours: 18)).toIso8601String(),
        'items': [
          {
            'product_code': 'PRD-1006',
            'product_name': 'ChronoFit AMOLED Watch',
            'sku': 'PULS-SM-ME-SI-44',
            'qty': 8,
            'unit_cost': 3200.0,
          },
          {
            'product_code': 'PRD-1002',
            'product_name': 'VoltPro 65W GaN Charger',
            'sku': 'ANKE-CC-ME-WH-65',
            'qty': 10,
            'unit_cost': 890.0,
          },
        ],
      },
      {
        'po_id': 'PO-2026-014',
        'supplier_id': 2,
        'resolved_supplier_name': 'Vanguard Apparel Mills',
        'status': 'RECEIVED',
        'total_amount': 29500.0,
        'notes': 'Q4 cotton tees and sneakers batch',
        'created_at': DateTime.now().subtract(const Duration(days: 5)).toIso8601String(),
        'received_at': DateTime.now().subtract(const Duration(days: 3)).toIso8601String(),
        'items': [
          {
            'product_code': 'PRD-1003',
            'product_name': 'Supima Cotton Crew Tee',
            'sku': 'URBA-ST-CO-BL-40',
            'qty': 40,
            'unit_cost': 420.0,
          },
          {
            'product_code': 'PRD-1004',
            'product_name': 'CloudStride Running Sneakers',
            'sku': 'KINE-SS-SY-GR-42',
            'qty': 7,
            'unit_cost': 1814.0,
          },
        ],
      },
    ];

    customers = [
      {
        'id': 1,
        'customer_code': 'CUST-001',
        'name': 'Aarav Sharma',
        'phone': '+91 98860 11220',
        'email': 'aarav.sharma@example.com',
        'address': '12th Main, HAL 2nd Stage, Bengaluru',
        'loyalty_points': 240,
        'credit_balance': 0.0,
        'total_spent': 18450.0,
        'order_count': 3,
      },
      {
        'id': 2,
        'customer_code': 'CUST-002',
        'name': 'Priya Menon',
        'phone': '+91 99801 44552',
        'email': 'priya.menon@example.com',
        'address': 'Koramangala 4th Block, Bengaluru',
        'loyalty_points': 165,
        'credit_balance': 1200.0,
        'total_spent': 12680.0,
        'order_count': 2,
      },
      {
        'id': 3,
        'customer_code': 'CUST-003',
        'name': 'Rohan Kulkarni',
        'phone': '+91 98455 77889',
        'email': 'rohan.k@example.com',
        'address': 'Jayanagar 3rd Block, Bengaluru',
        'loyalty_points': 95,
        'credit_balance': 0.0,
        'total_spent': 6420.0,
        'order_count': 1,
      },
    ];

    invoices = [
      {
        'invoice_id': 'INV-904218',
        'customer_id': 'Aarav Sharma',
        'payment_method': 'UPI',
        'total_amount': 8542.68,
        'item_count': 2,
        'total_qty': 2,
        'created_at': DateTime.now().subtract(const Duration(hours: 6)).toIso8601String(),
        'items': [
          {
            'product_code': 'PRD-1001',
            'product_name': 'AeroSound ANC Headphones',
            'sku': 'SONY-EA-PL-BL-00',
            'hsn_code': '8518',
            'qty': 1,
            'mrp': 3999.0,
            'discount': 0.0,
            'applied_vat_rate': 18.0,
            'tax_value': 719.82,
            'sales_value': 3999.0,
            'line_total': 4718.82,
          },
          {
            'product_code': 'PRD-1004',
            'product_name': 'CloudStride Running Sneakers',
            'sku': 'KINE-SS-SY-GR-42',
            'hsn_code': '6403',
            'qty': 1,
            'mrp': 3499.0,
            'discount': 2.3,
            'applied_vat_rate': 12.0,
            'tax_value': 410.22,
            'sales_value': 3418.52,
            'line_total': 3828.74,
          },
        ],
      },
      {
        'invoice_id': 'INV-904182',
        'customer_id': 'Priya Menon',
        'payment_method': 'CARD',
        'total_amount': 4373.44,
        'item_count': 2,
        'total_qty': 4,
        'created_at': DateTime.now().subtract(const Duration(days: 1, hours: 3)).toIso8601String(),
        'items': [
          {
            'product_code': 'PRD-1002',
            'product_name': 'VoltPro 65W GaN Charger',
            'sku': 'ANKE-CC-ME-WH-65',
            'hsn_code': '8504',
            'qty': 1,
            'mrp': 1999.0,
            'discount': 0.0,
            'applied_vat_rate': 18.0,
            'tax_value': 359.82,
            'sales_value': 1999.0,
            'line_total': 2358.82,
          },
          {
            'product_code': 'PRD-1003',
            'product_name': 'Supima Cotton Crew Tee',
            'sku': 'URBA-ST-CO-BL-40',
            'hsn_code': '6109',
            'qty': 2,
            'mrp': 899.0,
            'discount': 0.0,
            'applied_vat_rate': 12.0,
            'tax_value': 215.76,
            'sales_value': 1798.0,
            'line_total': 2013.76,
          },
        ],
      },
      {
        'invoice_id': 'INV-904109',
        'customer_id': 'Walk-in',
        'payment_method': 'CASH',
        'total_amount': 1152.16,
        'item_count': 2,
        'total_qty': 4,
        'created_at': DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
        'items': [
          {
            'product_code': 'PRD-1005',
            'product_name': 'Artisan Cold Brew Bottle',
            'sku': 'ROAS-TC-GL-BR-25',
            'hsn_code': '2202',
            'qty': 3,
            'mrp': 160.0,
            'discount': 0.0,
            'applied_vat_rate': 18.0,
            'tax_value': 86.40,
            'sales_value': 480.0,
            'line_total': 566.40,
          },
          {
            'product_code': 'PRD-1007',
            'product_name': 'Moleskine Hardcover Journal',
            'sku': 'PAPE-NO-PA-BL-05',
            'hsn_code': '4820',
            'qty': 1,
            'mrp': 549.0,
            'discount': 5.0,
            'applied_vat_rate': 12.0,
            'tax_value': 62.59,
            'sales_value': 521.55,
            'line_total': 584.14,
          },
        ],
      },
    ];

    auditLogs = [
      {
        'id': 1,
        'actor_email': 'demo-owner@nexamart.io',
        'actor_role': 'owner',
        'action': 'POS_CHECKOUT',
        'entity_type': 'INVOICE',
        'entity_id': 'INV-904218',
        'details': 'Completed UPI checkout for Aarav Sharma (₹8542.68)',
        'created_at': DateTime.now().subtract(const Duration(hours: 6)).toIso8601String(),
      },
      {
        'id': 2,
        'actor_email': 'demo-owner@nexamart.io',
        'actor_role': 'owner',
        'action': 'PO_CREATED',
        'entity_type': 'PURCHASE_ORDER',
        'entity_id': 'PO-2026-019',
        'details': 'Ordered restock from Apex Electronics Distribution (₹34500.00)',
        'created_at': DateTime.now().subtract(const Duration(hours: 18)).toIso8601String(),
      },
      {
        'id': 3,
        'actor_email': 'demo-owner@nexamart.io',
        'actor_role': 'owner',
        'action': 'PO_RECEIVED',
        'entity_type': 'PURCHASE_ORDER',
        'entity_id': 'PO-2026-014',
        'details': 'Received 47 apparel units into Main Warehouse',
        'created_at': DateTime.now().subtract(const Duration(days: 3)).toIso8601String(),
      },
    ];
  }

  void addAuditLog({
    required String action,
    required String entityType,
    String? entityId,
    required String details,
  }) {
    auditLogs.insert(0, {
      'id': auditLogs.length + 1,
      'actor_email': 'demo-owner@nexamart.io',
      'actor_role': 'owner',
      'action': action,
      'entity_type': entityType,
      'entity_id': entityId ?? '-',
      'details': details,
      'created_at': DateTime.now().toIso8601String(),
    });
    notifyListeners();
  }

  Map<String, dynamic> addProduct(Map<String, dynamic> payload) {
    final code = 'PRD-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}';
    final brand = (payload['brand'] ?? 'GEN').toString().toUpperCase();
    final bSeg = brand.length >= 4 ? brand.substring(0, 4) : brand.padRight(4, 'X');
    final sku = (payload['sku']?.toString().isNotEmpty == true)
        ? payload['sku'].toString().toUpperCase()
        : '$bSeg-DM-ST-DF-00';

    final newProduct = {
      'product_code': code,
      'gtin': payload['gtin'] ?? '890${DateTime.now().millisecondsSinceEpoch.toString().substring(4)}',
      'product_name': payload['product_name'] ?? 'New Item',
      'brand': payload['brand'] ?? 'General',
      'category_id': payload['category_id'] ?? 'General',
      'sub_category_id': payload['sub_category_id'] ?? 'Standard',
      'hsn_code': payload['hsn_code'] ?? '8518',
      'uom': payload['uom'] ?? 'Pcs',
      'material': payload['material'] ?? 'Standard',
      'color': payload['color'] ?? 'Black',
      'size': payload['size'] ?? 'STD',
      'sku': sku,
      'cost': double.tryParse(payload['cost']?.toString() ?? '') ?? 0.0,
      'mrp': double.tryParse(payload['mrp']?.toString() ?? '') ?? 0.0,
      'gst_rate': double.tryParse(payload['gst_rate']?.toString() ?? '') ?? 18.0,
      'total_quantity': int.tryParse(payload['quantity']?.toString() ?? '') ?? 0,
      'reorder_level': int.tryParse(payload['reorder_level']?.toString() ?? '') ?? 5,
    };

    products.insert(0, newProduct);
    addAuditLog(
      action: 'PRODUCT_CREATED',
      entityType: 'PRODUCT',
      entityId: sku,
      details: 'Added "${newProduct['product_name']}" (Qty: ${newProduct['total_quantity']})',
    );
    return newProduct;
  }

  void updateProduct(String productCode, Map<String, dynamic> payload) {
    final idx = products.indexWhere((p) => p['product_code'] == productCode);
    if (idx >= 0) {
      products[idx] = {
        ...products[idx],
        ...payload,
        'cost': double.tryParse(payload['cost']?.toString() ?? '') ?? products[idx]['cost'],
        'mrp': double.tryParse(payload['mrp']?.toString() ?? '') ?? products[idx]['mrp'],
      };
      addAuditLog(
        action: 'PRODUCT_UPDATED',
        entityType: 'PRODUCT',
        entityId: products[idx]['sku']?.toString() ?? productCode,
        details: 'Updated "${products[idx]['product_name']}"',
      );
    }
  }

  void deleteProduct(String productCode) {
    final idx = products.indexWhere((p) => p['product_code'] == productCode);
    if (idx >= 0) {
      final removed = products.removeAt(idx);
      addAuditLog(
        action: 'PRODUCT_DELETED',
        entityType: 'PRODUCT',
        entityId: removed['sku']?.toString(),
        details: 'Removed "${removed['product_name']}" from demo catalog',
      );
    }
  }

  void allocateStock(String productCode, int qty, String trayId, String locId) {
    final idx = products.indexWhere((p) => p['product_code'] == productCode);
    if (idx >= 0) {
      final current = int.tryParse(products[idx]['total_quantity']?.toString() ?? '') ?? 0;
      products[idx]['total_quantity'] = current + qty;
      addAuditLog(
        action: 'STOCK_ALLOCATED',
        entityType: 'INVENTORY',
        entityId: productCode,
        details: 'Added +$qty units to $trayId ($locId)',
      );
    }
  }

  Map<String, dynamic> createDemoInvoice({
    required List<Map<String, dynamic>> items,
    required String customerId,
    required String paymentMethod,
    int? customerRefId,
  }) {
    final invId = 'INV-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    double totalAmount = 0.0;
    int totalQty = 0;
    final lineItems = <Map<String, dynamic>>[];

    for (final item in items) {
      final qty = int.tryParse(item['qty']?.toString() ?? '') ?? 1;
      final mrp = double.tryParse(item['mrp']?.toString() ?? '') ?? 0.0;
      final disc = double.tryParse(item['discount']?.toString() ?? '') ?? 0.0;
      final gst = double.tryParse(item['gst_rate']?.toString() ?? '') ?? 18.0;

      final salesValue = (mrp * (1 - disc / 100)) * qty;
      final taxValue = salesValue * (gst / 100);
      final lineTotal = salesValue + taxValue;

      totalAmount += lineTotal;
      totalQty += qty;

      lineItems.add({
        'product_code': item['product_code'],
        'product_name': item['product_name'],
        'sku': item['sku'],
        'hsn_code': item['hsn_code'] ?? '8518',
        'qty': qty,
        'mrp': mrp,
        'discount': disc,
        'applied_vat_rate': gst,
        'tax_value': NumberFormatHelper.round2(taxValue),
        'sales_value': NumberFormatHelper.round2(salesValue),
        'line_total': NumberFormatHelper.round2(lineTotal),
      });

      final pIdx = products.indexWhere((p) => p['product_code'] == item['product_code']);
      if (pIdx >= 0) {
        final cur = int.tryParse(products[pIdx]['total_quantity']?.toString() ?? '') ?? 0;
        products[pIdx]['total_quantity'] = (cur - qty).clamp(0, 999999);
      }
    }

    final invoice = {
      'invoice_id': invId,
      'customer_id': customerId.isEmpty ? 'Walk-in' : customerId,
      'payment_method': paymentMethod,
      'total_amount': NumberFormatHelper.round2(totalAmount),
      'item_count': lineItems.length,
      'total_qty': totalQty,
      'created_at': DateTime.now().toIso8601String(),
      'store_name': storeProfile['store_name'],
      'items': lineItems,
    };

    invoices.insert(0, invoice);

    final loyaltyEarned = (totalAmount / 100).floor();
    for (final c in customers) {
      if ((customerRefId != null && c['id'] == customerRefId) ||
          (customerId.isNotEmpty && c['name'].toString().toLowerCase() == customerId.toLowerCase())) {
        c['loyalty_points'] = (c['loyalty_points'] as int) + loyaltyEarned;
        c['total_spent'] = (c['total_spent'] as double) + totalAmount;
        c['order_count'] = (c['order_count'] as int) + 1;
        break;
      }
    }

    addAuditLog(
      action: 'POS_CHECKOUT',
      entityType: 'INVOICE',
      entityId: invId,
      details: 'Completed $paymentMethod checkout for ${invoice['customer_id']} (₹${totalAmount.toStringAsFixed(2)})',
    );

    return {
      'success': true,
      'invoice_id': invId,
      'total': NumberFormatHelper.round2(totalAmount),
      'store_name': storeProfile['store_name'],
      'loyalty_earned': loyaltyEarned,
    };
  }

  void receivePurchaseOrder(String poId) {
    final idx = purchaseOrders.indexWhere((po) => po['po_id'] == poId);
    if (idx < 0 || purchaseOrders[idx]['status'] == 'RECEIVED') return;

    final items = List<Map<String, dynamic>>.from(purchaseOrders[idx]['items'] ?? []);
    int units = 0;
    for (final item in items) {
      final qty = int.tryParse(item['qty']?.toString() ?? '') ?? 0;
      units += qty;
      final pIdx = products.indexWhere((p) => p['product_code'] == item['product_code']);
      if (pIdx >= 0) {
        final cur = int.tryParse(products[pIdx]['total_quantity']?.toString() ?? '') ?? 0;
        products[pIdx]['total_quantity'] = cur + qty;
      }
    }

    purchaseOrders[idx]['status'] = 'RECEIVED';
    purchaseOrders[idx]['received_at'] = DateTime.now().toIso8601String();

    addAuditLog(
      action: 'PO_RECEIVED',
      entityType: 'PURCHASE_ORDER',
      entityId: poId,
      details: 'Received PO $poId and added $units units to catalog inventory',
    );
  }

  List<Map<String, dynamic>> computeGstSummary() {
    final Map<String, Map<String, dynamic>> byHsnRate = {};
    for (final inv in invoices) {
      final items = List<dynamic>.from(inv['items'] ?? []);
      for (final item in items) {
        final hsn = item['hsn_code']?.toString() ?? '8518';
        final rate = double.tryParse(item['applied_vat_rate']?.toString() ?? '') ?? 0.0;
        final key = '$hsn|$rate';

        final entry = byHsnRate.putIfAbsent(key, () => {
          'hsn_code': hsn,
          'gst_rate': rate,
          'invoice_count': 0,
          'total_qty': 0,
          'taxable_value': 0.0,
          'total_tax': 0.0,
          'cgst': 0.0,
          'sgst': 0.0,
          'gross_total': 0.0,
        });

        final qty = int.tryParse(item['qty']?.toString() ?? '') ?? 0;
        final salesVal = double.tryParse(item['sales_value']?.toString() ?? '') ?? 0.0;
        final taxVal = double.tryParse(item['tax_value']?.toString() ?? '') ?? 0.0;

        entry['invoice_count'] = (entry['invoice_count'] as int) + 1;
        entry['total_qty'] = (entry['total_qty'] as int) + qty;
        entry['taxable_value'] = (entry['taxable_value'] as double) + salesVal;
        entry['total_tax'] = (entry['total_tax'] as double) + taxVal;
        entry['cgst'] = (entry['total_tax'] as double) / 2.0;
        entry['sgst'] = (entry['total_tax'] as double) / 2.0;
        entry['gross_total'] = (entry['taxable_value'] as double) + (entry['total_tax'] as double);
      }
    }
    return byHsnRate.values.toList();
  }

  String buildClientInvoiceHtml(Map<String, dynamic> invoice) {
    final items = List<dynamic>.from(invoice['items'] ?? []);
    final rows = items.asMap().entries.map((entry) {
      final i = entry.key + 1;
      final item = entry.value;
      return '''<tr>
        <td>$i</td>
        <td><strong>${item['product_name']}</strong><br><small>${item['sku']}</small></td>
        <td>${item['qty']}</td>
        <td>₹${item['mrp']}</td>
        <td>${item['applied_vat_rate']}%</td>
        <td>₹${item['tax_value']}</td>
        <td><strong>₹${item['line_total']}</strong></td>
      </tr>''';
    }).join();

    return '''<!doctype html><html><head><meta charset="utf-8"><title>Invoice ${invoice['invoice_id']}</title>
    <style>body{font-family:Arial,sans-serif;margin:32px;color:#0f172a}table{width:100%;border-collapse:collapse;margin-top:20px}th,td{border:1px solid #cbd5e1;padding:10px;text-align:left}th{background:#f1f5f9}</style>
    </head><body>
    <h2>${storeProfile['store_name']}</h2>
    <p>GSTIN: ${storeProfile['gstin']} • Invoice: <strong>${invoice['invoice_id']}</strong> • Customer: ${invoice['customer_id']} • Payment: ${invoice['payment_method']}</p>
    <table><thead><tr><th>#</th><th>Item</th><th>Qty</th><th>MRP</th><th>GST %</th><th>Tax</th><th>Total</th></tr></thead><tbody>$rows</tbody></table>
    <h3 style="text-align:right;margin-top:20px;">Grand Total: ₹${invoice['total_amount']}</h3>
    </body></html>''';
  }
}

class NumberFormatHelper {
  static double round2(double value) => double.parse(value.toStringAsFixed(2));
}
