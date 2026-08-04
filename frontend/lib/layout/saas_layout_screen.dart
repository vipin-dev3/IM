import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../views/dashboard_view.dart';
import '../views/product_list_view.dart';
import '../views/add_product_view.dart';
import '../views/reports_view.dart';
import '../views/inventory_update_view.dart';
import '../views/hsn_master_view.dart';
import '../views/invoice_history_view.dart';
import '../views/pos_view.dart';
import '../views/store_profile_view.dart';
import 'package:http/http.dart' as http;
import 'dart:convert' as convert;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/config.dart';
import '../services/auth_service.dart';

class SaasLayoutScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback toggleTheme;
  final VoidCallback onLogout;
  final AuthService authService; // Added

  const SaasLayoutScreen({
    super.key,
    required this.isDark,
    required this.toggleTheme,
    required this.onLogout,
    required this.authService, // Added
  });

  @override
  State<SaasLayoutScreen> createState() => _SaasLayoutScreenState();
}

class _SaasLayoutScreenState extends State<SaasLayoutScreen> {
  int _selectedIndex = 0;
  List<dynamic> _products = [];
  bool _isLoading = true;
  Map<String, dynamic>? _editingProduct;

  final String _baseUrl = AppConfig.baseUrl;
  final _storage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    _fetchProducts();
  }

  Future<void> _fetchProducts() async {
    if (mounted) setState(() => _isLoading = true);

    try {
      var response = await http.get(
        Uri.parse('$_baseUrl/products'),
        headers: await _authHeaders(),
      );

      // Handle token expiration / forbidden access
      if (response.statusCode == 401 || response.statusCode == 403) {
        final success = await widget.authService.refreshSession();
        if (success) {
          // Retry the request with the new token
          response = await http.get(
            Uri.parse('$_baseUrl/products'),
            headers: await _authHeaders(),
          );
        }
      }

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          _products = convert.jsonDecode(response.body);
          _isLoading = false;
        });
      } else {
        String errorMsg = "Failed to fetch data (${response.statusCode})";
        try {
          final decoded = convert.jsonDecode(response.body);
          if (decoded['error'] != null) errorMsg = decoded['error'];
        } catch (_) {}
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMsg), backgroundColor: Colors.redAccent),
        );
        setState(() => _isLoading = false);
      }
    } catch (e) {
      print("Error during fetch: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Connection error: $e"), backgroundColor: Colors.redAccent),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  Future<Map<String, String>> _authHeaders({bool forceRefresh = false}) async {
    final token = await _storage.read(key: 'jwt_token');

    return {
      "Content-Type": "application/json",
      if (token != null && token.isNotEmpty) "Authorization": "Bearer $token",
    };
  }

  Future<void> _deleteProduct(String code) async {
    try {
      final response = await http.delete(Uri.parse('$_baseUrl/products/$code'));
      if (response.statusCode == 200) {
        _fetchProducts();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Item permanently deleted"),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      }
    } catch (e) {
      // Handle error silently
    }
  }

  void _editProduct(Map<String, dynamic> product) {
    setState(() {
      _editingProduct = product;
      _selectedIndex = 2;
    });
  }

  int _getBottomNavIndex(int selectedIndex) {
    switch (selectedIndex) {
      case 2:
        return 0; // Add Product
      case 3:
        return 1; // Stock-In
      case 5:
        return 2; // Tax & HSN
      case 6:
        return 3; // POS
      case 8:
        return 4; // Profile
      default:
        return 0; // Default to Add Product or similar if current view isn't in bottom bar
    }
  }

  int _mapBottomIndexToViewIndex(int index) {
    switch (index) {
      case 0:
        return 2; // Add Product
      case 1:
        return 3; // Stock-In
      case 2:
        return 5; // Tax & HSN
      case 3:
        return 6; // POS
      case 4:
        return 8; // Profile
      default:
        return 2;
    }
  }

  // NEW: Logout Confirmation Dialog
  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface(widget.isDark),
        title: Text(
          "Sign Out",
          style: TextStyle(color: AppColors.textMain(widget.isDark)),
        ),
        content: Text(
          "Are you sure you want to securely sign out of the ERP?",
          style: TextStyle(color: AppColors.textMain(widget.isDark)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              widget.onLogout(); // Triggers the JWT destruction in main.dart
            },
            child: const Text("Sign Out"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isMobile = MediaQuery.of(context).size.width < 900;

    final List<Widget> views = [
      DashboardView(
        isDark: widget.isDark,
        products: _products,
        onRefresh: _fetchProducts,
      ), // 0

      _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ProductListView(
              products: _products,
              isDark: widget.isDark,
              onDelete: _deleteProduct,
              onEdit: _editProduct,
            ), // 1

      AddProductView(
        // 2
        isDark: widget.isDark,
        productData: _editingProduct,
        onSaveComplete: () {
          setState(() {
            _editingProduct = null;
            _selectedIndex = 1;
          });
          _fetchProducts();
        },
      ),

      InventoryUpdateView(
        // 3
        isDark: widget.isDark,
        onInventoryAdded: () {
          _fetchProducts();
        },
      ),

      _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ReportsView(products: _products, isDark: widget.isDark), // 4

      HsnMasterView(isDark: widget.isDark), // 5

      PosView(
        isDark: widget.isDark,
        onCheckoutComplete: _fetchProducts,
        authService: widget.authService,
      ), // 6

      InvoiceHistoryView(
        isDark: widget.isDark,
        authService: widget.authService,
      ), // 7

      StoreProfileView(
        isDark: widget.isDark,
        products: _products,
      ), // 8
    ];

    if (isMobile) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.bg(widget.isDark),
          elevation: 0,
          leading: Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu),
              tooltip: "", // REMOVED default tooltip "Open navigation menu"
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),
          title: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset('assets/images/app_icon.png', height: 32, width: 32),
              ),
              const SizedBox(width: 12),
              Text(
                'IMA',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                  color: AppColors.textMain(widget.isDark),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: Icon(widget.isDark ? Icons.light_mode : Icons.dark_mode),
              onPressed: widget.toggleTheme,
            ),
            IconButton(icon: const Icon(Icons.sync), onPressed: _fetchProducts),
          ],
        ),
        drawer: _buildDrawer(),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: views[_selectedIndex],
        ),
        bottomNavigationBar: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.surface(widget.isDark),
          currentIndex: _getBottomNavIndex(_selectedIndex),
          onTap: (index) {
            setState(() {
              _selectedIndex = _mapBottomIndexToViewIndex(index);
              if (_selectedIndex != 2) _editingProduct = null;
            });
          },
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.textMuted(widget.isDark),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.add_circle_outline_rounded),
              label: 'Add',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.move_to_inbox_rounded),
              label: 'Stock-In',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.account_balance_rounded),
              label: 'Tax/HSN',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.point_of_sale_rounded),
              label: 'POS',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.storefront_rounded),
              label: 'Profile',
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          _buildSidebar(),
          Expanded(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: views[_selectedIndex],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      decoration: BoxDecoration(
        color: AppColors.surface(widget.isDark),
        border: Border(
          bottom: BorderSide(color: AppColors.border(widget.isDark)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: _fetchProducts,
            tooltip: 'Sync Cloud Database',
          ),
          const SizedBox(width: 16),
          IconButton(
            icon: Icon(widget.isDark ? Icons.light_mode : Icons.dark_mode),
            onPressed: widget.toggleTheme,
          ),
          const SizedBox(width: 16),

          // NEW: Profile Menu with Sign Out
          PopupMenuButton<String>(
            color: AppColors.surface(widget.isDark),
            onSelected: (value) {
              if (value == 'logout') _confirmLogout();
              if (value == 'profile') {
                setState(() => _selectedIndex = 8);
              }
            },
            itemBuilder: (BuildContext context) => [
              PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    const Icon(Icons.storefront, color: Colors.blueAccent, size: 20),
                    const SizedBox(width: 12),
                    Text(
                      "Store Profile",
                      style: TextStyle(
                        color: AppColors.textMain(widget.isDark),
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    const Icon(Icons.logout, color: Colors.redAccent, size: 20),
                    const SizedBox(width: 12),
                    Text(
                      "Sign Out",
                      style: TextStyle(
                        color: AppColors.textMain(widget.isDark),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            child: CircleAvatar(
              backgroundColor: AppColors.primary,
              child: const Text(
                "AD",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 250,
      color: AppColors.surface(widget.isDark),
      child: Column(
        children: [
          Container(
            height: 70,
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset('assets/images/app_icon.png', height: 40, width: 40),
                ),
                const SizedBox(width: 12),
                Text(
                  "IMA",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textMain(widget.isDark),
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _buildNavItem(0, "Overview", Icons.space_dashboard_rounded),
          _buildNavItem(1, "Inventory Table", Icons.table_chart_rounded),
          _buildNavItem(2, "Add Products", Icons.add_circle_outline_rounded),
          _buildNavItem(3, "Stock-In (Receive)", Icons.move_to_inbox_rounded),
          _buildNavItem(4, "Insights & Reports", Icons.insights_rounded),
          _buildNavItem(5, "Tax & HSN Master", Icons.account_balance_rounded),
          _buildNavItem(6, "Point of Sale (POS)", Icons.point_of_sale_rounded),
          _buildNavItem(7, "Billing Invoices", Icons.receipt_long_rounded),
          _buildNavItem(8, "Store Profile", Icons.storefront_rounded),

          const Spacer(), // NEW: Pushes the logout button to the bottom
          // NEW: Sidebar Sign Out Button
          const Divider(height: 1),
          InkWell(
            onTap: _confirmLogout,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
              child: Row(
                children: [
                  const Icon(Icons.logout, color: Colors.redAccent),
                  const SizedBox(width: 16),
                  const Text(
                    "Sign Out",
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    bool isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;

    return Drawer(
      backgroundColor: AppColors.surface(widget.isDark),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  DrawerHeader(
                    decoration: BoxDecoration(color: AppColors.primary),
                    margin: EdgeInsets.zero,
                    padding: EdgeInsets.symmetric(vertical: isLandscape ? 8 : 16),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset('assets/images/app_icon.png', height: isLandscape ? 40 : 60, width: isLandscape ? 40 : 60),
                          ),
                          SizedBox(height: isLandscape ? 4 : 12),
                          Text(
                            "IMA",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: isLandscape ? 18 : 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _buildNavItem(0, "Overview", Icons.space_dashboard_rounded, isDrawer: true),
                  _buildNavItem(1, "Inventory Table", Icons.table_chart_rounded, isDrawer: true),
                  _buildNavItem(2, "Add Products", Icons.add_circle_outline_rounded, isDrawer: true),
                  _buildNavItem(3, "Stock-In (Receive)", Icons.move_to_inbox_rounded, isDrawer: true),
                  _buildNavItem(4, "Insights & Reports", Icons.insights_rounded, isDrawer: true),
                  _buildNavItem(5, "Tax & HSN Master", Icons.account_balance_rounded, isDrawer: true),
                  _buildNavItem(6, "Point of Sale (POS)", Icons.point_of_sale_rounded, isDrawer: true),
                  _buildNavItem(7, "Billing Invoices", Icons.receipt_long_rounded, isDrawer: true),
                  _buildNavItem(8, "Store Profile", Icons.storefront_rounded, isDrawer: true),
                ],
              ),
            ),
          ),
          // NEW: Drawer Sign Out Button - Keep at bottom but ensure it doesn't overflow
          const Divider(height: 1),
          InkWell(
            onTap: () {
              Navigator.pop(context); // Close drawer
              _confirmLogout();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
              child: Row(
                children: [
                  const Icon(Icons.logout, color: Colors.redAccent),
                  const SizedBox(width: 16),
                  const Text(
                    "Sign Out",
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(
    int index,
    String title,
    IconData icon, {
    bool isDrawer = false,
  }) {
    bool isSelected = _selectedIndex == index;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedIndex = index;
          if (index != 2) _editingProduct = null;
        });
        if (isDrawer) Navigator.pop(context);
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected
                  ? AppColors.primary
                  : AppColors.textMuted(widget.isDark),
            ),
            const SizedBox(width: 16),
            Text(
              title,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected
                    ? AppColors.primary
                    : AppColors.textMain(widget.isDark),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
