import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/auth_service.dart';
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

class SaasLayoutScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback toggleTheme;
  final VoidCallback onLogout;
  final AuthService? authService;

  const SaasLayoutScreen({
    super.key,
    required this.isDark,
    required this.toggleTheme,
    required this.onLogout,
    this.authService,
  });

  @override
  State<SaasLayoutScreen> createState() => _SaasLayoutScreenState();
}

class _SaasLayoutScreenState extends State<SaasLayoutScreen> {
  int _selectedIndex = 0;
  List<dynamic> _products = [];
  bool _isLoading = true;
  bool _isSidebarCollapsed = false;
  Map<String, dynamic>? _editingProduct;

  final String _baseUrl = AppConfig.baseUrl;
  final _storage = const FlutterSecureStorage();

  final List<String> _viewTitles = [
    "Overview",
    "Inventory Table",
    "Add Products",
    "Stock-In (Receive)",
    "Insights & Reports",
    "Tax & HSN Master",
    "Point of Sale (POS)",
    "Billing Invoices",
    "Store Profile",
  ];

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

      if (response.statusCode == 401 || response.statusCode == 403) {
        response = await http.get(
          Uri.parse('$_baseUrl/products'),
          headers: await _authHeaders(forceRefresh: true),
        );
      }

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          _products = convert.jsonDecode(response.body);
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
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
    } catch (_) {
      // Ignore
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
        return 0;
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

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface(widget.isDark),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          "Sign Out",
          style: TextStyle(color: AppColors.textMain(widget.isDark), fontWeight: FontWeight.bold),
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
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              widget.onLogout();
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
      DashboardView(isDark: widget.isDark), // 0

      _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ProductListView(
              products: _products,
              isDark: widget.isDark,
              onDelete: _deleteProduct,
              onEdit: _editProduct,
            ), // 1

      AddProductView(
        isDark: widget.isDark,
        productData: _editingProduct,
        onSaveComplete: () {
          setState(() {
            _editingProduct = null;
            _selectedIndex = 1;
          });
          _fetchProducts();
        },
      ), // 2

      InventoryUpdateView(
        isDark: widget.isDark,
        onInventoryAdded: () {
          _fetchProducts();
        },
      ), // 3

      _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ReportsView(products: _products, isDark: widget.isDark), // 4

      HsnMasterView(isDark: widget.isDark), // 5

      PosView(
        isDark: widget.isDark,
        authService: widget.authService ?? AuthService(),
      ), // 6

      InvoiceHistoryView(
        isDark: widget.isDark,
        authService: widget.authService ?? AuthService(),
      ), // 7

      StoreProfileView(
        isDark: widget.isDark,
        products: _products,
      ), // 8
    ];

    if (isMobile) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.surface(widget.isDark),
          elevation: 0,
          leading: Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu_rounded),
              tooltip: "",
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),
          title: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset('assets/images/app_icon.png', height: 28, width: 28),
              ),
              const SizedBox(width: 10),
              Text(
                'IMA',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: AppColors.textMain(widget.isDark),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: Icon(widget.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
              onPressed: widget.toggleTheme,
            ),
            IconButton(icon: const Icon(Icons.sync_rounded), onPressed: _fetchProducts),
          ],
        ),
        drawer: _buildDrawer(),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, animation) => FadeTransition(opacity: animation, child: child),
            child: KeyedSubtree(
              key: ValueKey(_selectedIndex),
              child: views[_selectedIndex],
            ),
          ),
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
          selectedItemColor: AppColors.primaryVibrant,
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

    // Modern Web / Desktop Layout with Collapsible Sidebar & Smooth Page Transitions
    return Scaffold(
      body: Row(
        children: [
          _buildSidebar(),
          Expanded(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.015, 0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: KeyedSubtree(
                      key: ValueKey(_selectedIndex),
                      child: Container(
                        color: AppColors.bg(widget.isDark),
                        padding: const EdgeInsets.all(28.0),
                        child: views[_selectedIndex],
                      ),
                    ),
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
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: BoxDecoration(
        color: AppColors.surface(widget.isDark),
        border: Border(
          bottom: BorderSide(
            color: AppColors.border(widget.isDark).withValues(alpha: 0.8),
          ),
        ),
      ),
      child: Row(
        children: [
          // Breadcrumb Title
          Row(
            children: [
              Text(
                "IMA",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted(widget.isDark),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.textMuted(widget.isDark)),
              ),
              Text(
                _viewTitles[_selectedIndex],
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMain(widget.isDark),
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),

          const SizedBox(width: 16),

          // Live Sync Status Indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  "Cloud Synced",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          // Quick Action: Point of Sale button
          if (_selectedIndex != 6)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryVibrant.withValues(alpha: 0.12),
                  foregroundColor: AppColors.primaryVibrant,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () {
                  setState(() => _selectedIndex = 6);
                },
                icon: const Icon(Icons.point_of_sale_rounded, size: 16),
                label: const Text("Open POS", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ),

          IconButton(
            icon: const Icon(Icons.sync_rounded),
            onPressed: _fetchProducts,
            tooltip: 'Sync Cloud Database',
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(widget.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
            onPressed: widget.toggleTheme,
            tooltip: widget.isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
          ),
          const SizedBox(width: 12),

          // Profile Menu with Sign Out
          PopupMenuButton<String>(
            color: AppColors.surface(widget.isDark),
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
                    const Icon(Icons.storefront_rounded, color: AppColors.primaryVibrant, size: 18),
                    const SizedBox(width: 12),
                    Text(
                      "Store Profile",
                      style: TextStyle(
                        color: AppColors.textMain(widget.isDark),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(height: 1),
              PopupMenuItem(
                value: 'logout',
                child: const Row(
                  children: [
                    Icon(Icons.logout_rounded, color: Colors.redAccent, size: 18),
                    SizedBox(width: 12),
                    Text(
                      "Sign Out",
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            child: CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primaryVibrant,
              child: const Text(
                "AD",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    final width = _isSidebarCollapsed ? 76.0 : 250.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeInOutCubic,
      width: width,
      decoration: BoxDecoration(
        color: AppColors.surface(widget.isDark),
        border: Border(
          right: BorderSide(
            color: AppColors.border(widget.isDark).withValues(alpha: 0.8),
          ),
        ),
      ),
      child: Column(
        children: [
          // Sidebar Header
          Container(
            height: 70,
            padding: EdgeInsets.symmetric(horizontal: _isSidebarCollapsed ? 12 : 20),
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset('assets/images/app_icon.png', height: 36, width: 36),
                ),
                if (!_isSidebarCollapsed) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "IMA",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textMain(widget.isDark),
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                ],
                IconButton(
                  icon: Icon(
                    _isSidebarCollapsed ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
                    size: 20,
                    color: AppColors.textMuted(widget.isDark),
                  ),
                  tooltip: _isSidebarCollapsed ? "Expand Sidebar" : "Collapse Sidebar",
                  onPressed: () {
                    setState(() => _isSidebarCollapsed = !_isSidebarCollapsed);
                  },
                ),
              ],
            ),
          ),

          const Divider(height: 1),
          const SizedBox(height: 12),

          // Nav Items
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _buildNavItem(0, "Overview", Icons.space_dashboard_rounded),
                  _buildNavItem(1, "Inventory Table", Icons.table_chart_rounded),
                  _buildNavItem(2, "Add Products", Icons.add_circle_outline_rounded),
                  _buildNavItem(3, "Stock-In (Receive)", Icons.move_to_inbox_rounded),
                  _buildNavItem(4, "Insights & Reports", Icons.insights_rounded),
                  _buildNavItem(5, "Tax & HSN Master", Icons.account_balance_rounded),
                  _buildNavItem(6, "Point of Sale (POS)", Icons.point_of_sale_rounded),
                  _buildNavItem(7, "Billing Invoices", Icons.receipt_long_rounded),
                  _buildNavItem(8, "Store Profile", Icons.storefront_rounded),
                ],
              ),
            ),
          ),

          // Sign Out Button
          const Divider(height: 1),
          InkWell(
            onTap: _confirmLogout,
            child: Container(
              padding: EdgeInsets.symmetric(
                vertical: 18,
                horizontal: _isSidebarCollapsed ? 0 : 20,
              ),
              alignment: _isSidebarCollapsed ? Alignment.center : Alignment.centerLeft,
              child: Row(
                mainAxisAlignment: _isSidebarCollapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
                children: [
                  const Icon(Icons.logout_rounded, color: Colors.redAccent, size: 20),
                  if (!_isSidebarCollapsed) ...[
                    const SizedBox(width: 14),
                    const Text(
                      "Sign Out",
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: AppColors.surface(widget.isDark),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  DrawerHeader(
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset('assets/images/app_icon.png', height: 48, width: 48),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            "IMA Retail Suite",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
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
          const Divider(height: 1),
          InkWell(
            onTap: () {
              Navigator.pop(context);
              _confirmLogout();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
              child: const Row(
                children: [
                  Icon(Icons.logout_rounded, color: Colors.redAccent),
                  SizedBox(width: 16),
                  Text(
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
    final bool isSelected = _selectedIndex == index;
    final bool showCompact = !isDrawer && _isSidebarCollapsed;

    Widget itemContent = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      margin: EdgeInsets.symmetric(
        horizontal: showCompact ? 8 : 12,
        vertical: 3,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: showCompact ? 0 : 14,
        vertical: 10,
      ),
      alignment: showCompact ? Alignment.center : Alignment.centerLeft,
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.primaryVibrant.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        border: isSelected
            ? Border.all(
                color: AppColors.primaryVibrant.withValues(alpha: 0.3),
                width: 1,
              )
            : null,
      ),
      child: Row(
        mainAxisAlignment: showCompact ? MainAxisAlignment.center : MainAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: isSelected
                ? AppColors.primaryVibrant
                : AppColors.textMuted(widget.isDark),
          ),
          if (!showCompact) ...[
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected
                      ? AppColors.primaryVibrant
                      : AppColors.textMain(widget.isDark),
                ),
              ),
            ),
            if (isSelected)
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppColors.primaryVibrant,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ],
      ),
    );

    if (showCompact) {
      itemContent = Tooltip(
        message: title,
        preferBelow: false,
        child: itemContent,
      );
    }

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () {
        setState(() {
          _selectedIndex = index;
          if (index != 2) _editingProduct = null;
        });
        if (isDrawer) Navigator.pop(context);
      },
      child: itemContent,
    );
  }
}

