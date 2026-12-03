import 'dart:convert' as convert;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../../core/config/app_config.dart';
import '../../core/demo/demo_store.dart';
import '../../core/theme/app_theme.dart';
import '../../features/analytics/presentation/reports_view.dart';
import '../../features/auth/services/auth_service.dart';
import '../../features/customers/presentation/customers_view.dart';
import '../../features/dashboard/presentation/dashboard_view.dart';
import '../../features/inventory/presentation/add_product_view.dart';
import '../../features/inventory/presentation/hsn_master_view.dart';
import '../../features/inventory/presentation/inventory_update_view.dart';
import '../../features/inventory/presentation/product_list_view.dart';
import '../../features/invoices/presentation/invoice_history_view.dart';
import '../../features/pos/presentation/pos_view.dart';
import '../../features/store/presentation/store_profile_view.dart';
import '../../features/suppliers/presentation/suppliers_view.dart';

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
    "Inventory Master",
    "Add Product",
    "Stock-In (Receive)",
    "Reports, GST & Audit",
    "Tax & HSN Master",
    "Point of Sale (POS)",
    "Billing Invoices",
    "Store Profile",
    "Suppliers & POs",
    "Customer CRM",
  ];

  @override
  void initState() {
    super.initState();
    _fetchProducts();
  }

  Future<void> _fetchProducts() async {
    if (DemoStore.instance.isDemoMode) {
      if (mounted) {
        setState(() {
          _products = List<dynamic>.from(DemoStore.instance.products);
          _isLoading = false;
        });
      }
      return;
    }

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
    if (DemoStore.instance.isDemoMode) {
      DemoStore.instance.deleteProduct(code);
      _fetchProducts();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Item deleted from Demo Catalog"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return;
    }

    try {
      final response = await http.delete(
        Uri.parse('$_baseUrl/products/$code'),
        headers: await _authHeaders(),
      );
      if (response.statusCode == 200) {
        _fetchProducts();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Item permanently deleted from master catalog"),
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
          "Are you sure you want to securely sign out of the ERP system?",
          style: TextStyle(color: AppColors.textMain(widget.isDark)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text("Cancel", style: TextStyle(color: AppColors.textMuted(widget.isDark))),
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

  void _openCommandPalette() {
    showDialog(
      context: context,
      builder: (ctx) => _CommandPaletteDialog(
        isDark: widget.isDark,
        onSelectIndex: (idx) {
          setState(() {
            _selectedIndex = idx;
            if (idx != 2) _editingProduct = null;
          });
        },
        toggleTheme: widget.toggleTheme,
        onLogout: widget.onLogout,
      ),
    );
  }

  void _openNotificationDialog() {
    showDialog(
      context: context,
      builder: (ctx) => _NotificationCenterDialog(isDark: widget.isDark),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isMobile = MediaQuery.of(context).size.width < 960;

    final List<Widget> views = [
      DashboardView(
        isDark: widget.isDark,
        products: _products,
        onRefresh: _fetchProducts,
      ), // 0

      _isLoading
          ? Center(child: CircularProgressIndicator(color: AppColors.primaryVibrant))
          : ProductListView(
              products: _products,
              isDark: widget.isDark,
              onDelete: _deleteProduct,
              onEdit: _editProduct,
              onRefresh: _fetchProducts,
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
          ? Center(child: CircularProgressIndicator(color: AppColors.primaryVibrant))
          : ReportsView(products: _products, isDark: widget.isDark), // 4

      HsnMasterView(isDark: widget.isDark), // 5

      PosView(
        isDark: widget.isDark,
        authService: widget.authService ?? AuthService(),
        onCheckoutComplete: _fetchProducts,
      ), // 6

      InvoiceHistoryView(
        isDark: widget.isDark,
        authService: widget.authService ?? AuthService(),
      ), // 7

      StoreProfileView(
        isDark: widget.isDark,
        products: _products,
      ), // 8

      SuppliersView(
        isDark: widget.isDark,
        products: _products,
        onStockUpdated: _fetchProducts,
      ), // 9

      CustomersView(
        isDark: widget.isDark,
      ), // 10
    ];

    if (isMobile) {
      return Scaffold(
        backgroundColor: AppColors.bg(widget.isDark),
        appBar: AppBar(
          backgroundColor: AppColors.surface(widget.isDark),
          elevation: 0,
          leading: Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu_rounded),
              tooltip: "Open Menu",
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
                _viewTitles[_selectedIndex],
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMain(widget.isDark),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.search_rounded),
              onPressed: _openCommandPalette,
              tooltip: "Quick Search (Ctrl+K)",
            ),
            IconButton(
              icon: const Icon(Icons.notifications_none_rounded),
              onPressed: _openNotificationDialog,
              tooltip: "Notifications",
            ),
            IconButton(
              icon: Icon(widget.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
              onPressed: widget.toggleTheme,
              tooltip: "Toggle Theme",
            ),
          ],
        ),
        drawer: _buildDrawer(),
        body: views[_selectedIndex],
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _getBottomNavIndex(_selectedIndex),
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.surface(widget.isDark),
          selectedItemColor: AppColors.primaryVibrant,
          unselectedItemColor: AppColors.textMuted(widget.isDark),
          onTap: (index) {
            setState(() {
              _selectedIndex = _mapBottomNavToViewIndex(index);
              if (_selectedIndex != 2) _editingProduct = null;
            });
          },
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded), label: "Overview"),
            BottomNavigationBarItem(icon: Icon(Icons.inventory_2_rounded), label: "Inventory"),
            BottomNavigationBarItem(icon: Icon(Icons.point_of_sale_rounded), label: "POS"),
            BottomNavigationBarItem(icon: Icon(Icons.receipt_long_rounded), label: "Invoices"),
            BottomNavigationBarItem(icon: Icon(Icons.insights_rounded), label: "Reports"),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bg(widget.isDark),
      body: Row(
        children: [
          // Collapsible Executive Sidebar
          _buildSidebar(),

          // Main App Canvas with TopBar
          Expanded(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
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
                        padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 26.0),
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

  int _getBottomNavIndex(int selectedIndex) {
    switch (selectedIndex) {
      case 0:
        return 0; // Overview
      case 1:
        return 1; // Inventory
      case 6:
        return 2; // POS
      case 7:
        return 3; // Invoices
      case 4:
        return 4; // Reports
      default:
        return 0;
    }
  }

  int _mapBottomNavToViewIndex(int bottomIndex) {
    switch (bottomIndex) {
      case 0:
        return 0; // Overview
      case 1:
        return 1; // Inventory
      case 2:
        return 6; // POS
      case 3:
        return 7; // Invoices
      case 4:
        return 4; // Reports
      default:
        return 0;
    }
  }

  Widget _buildTopBar() {
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: BoxDecoration(
        color: AppColors.surface(widget.isDark),
        border: Border(
          bottom: BorderSide(
            color: AppColors.border(widget.isDark).withValues(alpha: 0.7),
          ),
        ),
      ),
      child: Row(
        children: [
          // Breadcrumb Navigation Trail
          Row(
            children: [
              Text(
                "IMA Suite",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted(widget.isDark),
                  letterSpacing: 0.5,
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
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),

          const SizedBox(width: 16),

          // Live Branch / Demo Mode Status Beacon
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: (DemoStore.instance.isDemoMode ? AppColors.amber500 : AppColors.success).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: DemoStore.instance.isDemoMode ? AppColors.amber500 : AppColors.success,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  DemoStore.instance.isDemoMode ? "Interactive Demo Sandbox" : "Main Branch • Live",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: DemoStore.instance.isDemoMode ? AppColors.amber500 : AppColors.success,
                  ),
                ),
              ],
            ),
          ),

          if (DemoStore.instance.isDemoMode) ...[
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: () {
                DemoStore.instance.resetDemoData();
                _fetchProducts();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Demo store reset to initial sample data')),
                );
              },
              icon: const Icon(Icons.restart_alt_rounded, size: 15),
              label: const Text('Reset Demo', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
            ),
          ],

          const Spacer(),

          // Interactive Command Palette Bar
          InkWell(
            onTap: _openCommandPalette,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppColors.inputBg(widget.isDark),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.border(widget.isDark).withValues(alpha: 0.6),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, size: 16, color: AppColors.textMuted(widget.isDark)),
                  const SizedBox(width: 8),
                  Text(
                    "Search or jump to...",
                    style: TextStyle(color: AppColors.textMuted(widget.isDark), fontSize: 13),
                  ),
                  const SizedBox(width: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.surface(widget.isDark),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.border(widget.isDark).withValues(alpha: 0.6)),
                    ),
                    child: Text(
                      "Ctrl K",
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMuted(widget.isDark),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 14),

          // Quick Action "+ New" Button
          PopupMenuButton<int>(
            color: AppColors.surface(widget.isDark),
            elevation: 8,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            onSelected: (idx) {
              setState(() {
                _selectedIndex = idx;
                if (idx != 2) _editingProduct = null;
              });
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(
                value: 6,
                child: Row(
                  children: [
                    Icon(Icons.point_of_sale_rounded, color: AppColors.primaryVibrant, size: 18),
                    SizedBox(width: 10),
                    Text("New Sale (POS)", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 2,
                child: Row(
                  children: [
                    Icon(Icons.add_box_rounded, color: AppColors.success, size: 18),
                    SizedBox(width: 10),
                    Text("Add Master Product", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 3,
                child: Row(
                  children: [
                    Icon(Icons.move_to_inbox_rounded, color: AppColors.accentAmber, size: 18),
                    SizedBox(width: 10),
                    Text("Receive Stock-In", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  ],
                ),
              ),
            ],
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(10),
                boxShadow: AppDesign.glowShadow(AppColors.primaryVibrant, opacity: 0.2),
              ),
              child: const Row(
                children: [
                  Icon(Icons.add_rounded, color: Colors.white, size: 18),
                  SizedBox(width: 6),
                  Text(
                    "Create",
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Notifications Center Button with Badge
          IconButton(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.notifications_none_rounded, size: 22),
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.accentRose,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
            onPressed: _openNotificationDialog,
            tooltip: "Notifications & Alerts",
          ),

          // Cloud Sync Trigger
          IconButton(
            icon: const Icon(Icons.sync_rounded, size: 20),
            onPressed: _fetchProducts,
            tooltip: 'Sync Cloud Database',
          ),

          // Theme Toggle
          IconButton(
            icon: Icon(
              widget.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              size: 20,
            ),
            onPressed: widget.toggleTheme,
            tooltip: widget.isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
          ),

          const SizedBox(width: 12),

          // Profile & Workspace Dropdown
          PopupMenuButton<String>(
            color: AppColors.surface(widget.isDark),
            elevation: 8,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            onSelected: (value) {
              if (value == 'logout') _confirmLogout();
              if (value == 'profile') {
                setState(() => _selectedIndex = 8);
              }
            },
            itemBuilder: (BuildContext context) => [
              PopupMenuItem(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Store Administrator",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.textMain(widget.isDark),
                      ),
                    ),
                    Text(
                      "owner@retailstore.com",
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted(widget.isDark),
                      ),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(height: 1),
              PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    const Icon(Icons.storefront_rounded, color: AppColors.primaryVibrant, size: 18),
                    const SizedBox(width: 12),
                    Text(
                      "Store Settings",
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
            child: Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: AppColors.primaryVibrant,
                  child: const Text(
                    "SA",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: AppColors.textMuted(widget.isDark),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    final width = _isSidebarCollapsed ? 76.0 : 256.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOutCubic,
      width: width,
      decoration: BoxDecoration(
        color: AppColors.surface(widget.isDark),
        border: Border(
          right: BorderSide(
            color: AppColors.border(widget.isDark).withValues(alpha: 0.7),
          ),
        ),
      ),
      child: Column(
        children: [
          // Sidebar Header Brand
          Container(
            height: 72,
            padding: EdgeInsets.symmetric(horizontal: _isSidebarCollapsed ? 12 : 20),
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: AppDesign.glowShadow(AppColors.primaryVibrant, opacity: 0.2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.asset('assets/images/app_icon.png', height: 24, width: 24),
                  ),
                ),
                if (!_isSidebarCollapsed) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "IMA ERP",
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textMain(widget.isDark),
                            letterSpacing: -0.5,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppColors.primaryVibrant.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            "ENTERPRISE",
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: AppColors.primaryVibrant,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ],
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
          const SizedBox(height: 8),

          // Categorized Navigation List
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeader("OPERATIONS"),
                  _buildNavItem(0, "Overview", Icons.dashboard_rounded),
                  _buildNavItem(1, "Inventory Master", Icons.inventory_2_rounded),
                  _buildNavItem(2, "Add Product", Icons.add_circle_outline_rounded),
                  _buildNavItem(3, "Stock-In (Receive)", Icons.move_to_inbox_rounded),
                  _buildNavItem(9, "Suppliers & POs", Icons.local_shipping_rounded),

                  const SizedBox(height: 14),
                  _buildSectionHeader("COMMERCE & CRM"),
                  _buildNavItem(6, "POS Terminal", Icons.point_of_sale_rounded, badge: "FAST"),
                  _buildNavItem(7, "Invoices & Billing", Icons.receipt_long_rounded),
                  _buildNavItem(10, "Customer CRM", Icons.groups_rounded),
                  _buildNavItem(5, "Tax & HSN Master", Icons.account_balance_rounded),

                  const SizedBox(height: 14),
                  _buildSectionHeader("ANALYTICS & AI"),
                  _buildNavItem(4, "Reports, GST & Audit", Icons.insights_rounded),

                  const SizedBox(height: 14),
                  _buildSectionHeader("MANAGEMENT"),
                  _buildNavItem(8, "Store Profile", Icons.storefront_rounded),
                ],
              ),
            ),
          ),

          // Bottom Cloud Status Bar
          if (!_isSidebarCollapsed)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.inputBg(widget.isDark),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border(widget.isDark).withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.cloud_done_rounded, color: AppColors.success, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "${_products.length} SKUs Synced",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMain(widget.isDark),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Sign Out Button
          const Divider(height: 1),
          InkWell(
            onTap: _confirmLogout,
            child: Container(
              padding: EdgeInsets.symmetric(
                vertical: 16,
                horizontal: _isSidebarCollapsed ? 0 : 20,
              ),
              alignment: _isSidebarCollapsed ? Alignment.center : Alignment.centerLeft,
              child: Row(
                mainAxisAlignment: _isSidebarCollapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
                children: [
                  const Icon(Icons.logout_rounded, color: Colors.redAccent, size: 18),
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

  Widget _buildSectionHeader(String title) {
    if (_isSidebarCollapsed) return const SizedBox(height: 6);
    return Padding(
      padding: const EdgeInsets.only(left: 20, top: 6, bottom: 6),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: AppColors.textMuted(widget.isDark),
          letterSpacing: 1.1,
        ),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DrawerHeader(
                    decoration: const BoxDecoration(
                      gradient: AppColors.primaryGradient,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset('assets/images/app_icon.png', height: 44, width: 44),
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
                  _buildDrawerNavItem(0, "Overview", Icons.dashboard_rounded),
                  _buildDrawerNavItem(1, "Inventory Master", Icons.inventory_2_rounded),
                  _buildDrawerNavItem(2, "Add Products", Icons.add_circle_outline_rounded),
                  _buildDrawerNavItem(3, "Stock-In (Receive)", Icons.move_to_inbox_rounded),
                  _buildDrawerNavItem(9, "Suppliers & POs", Icons.local_shipping_rounded),
                  _buildDrawerNavItem(6, "POS Terminal", Icons.point_of_sale_rounded),
                  _buildDrawerNavItem(7, "Billing Invoices", Icons.receipt_long_rounded),
                  _buildDrawerNavItem(10, "Customer CRM", Icons.groups_rounded),
                  _buildDrawerNavItem(5, "Tax & HSN Master", Icons.account_balance_rounded),
                  _buildDrawerNavItem(4, "Reports, GST & Audit", Icons.insights_rounded),
                  _buildDrawerNavItem(8, "Store Profile", Icons.storefront_rounded),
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

  Widget _buildDrawerNavItem(int index, String title, IconData icon) {
    final bool isSelected = _selectedIndex == index;
    return ListTile(
      leading: Icon(
        icon,
        color: isSelected ? AppColors.primaryVibrant : AppColors.textMuted(widget.isDark),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isSelected ? AppColors.primaryVibrant : AppColors.textMain(widget.isDark),
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          fontSize: 14,
        ),
      ),
      onTap: () {
        setState(() {
          _selectedIndex = index;
          if (index != 2) _editingProduct = null;
        });
        Navigator.pop(context);
      },
    );
  }

  Widget _buildNavItem(
    int index,
    String title,
    IconData icon, {
    String? badge,
  }) {
    final bool isSelected = _selectedIndex == index;
    final bool showCompact = _isSidebarCollapsed;

    Widget itemContent = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      margin: EdgeInsets.symmetric(
        horizontal: showCompact ? 8 : 12,
        vertical: 2,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: showCompact ? 0 : 12,
        vertical: 9,
      ),
      alignment: showCompact ? Alignment.center : Alignment.centerLeft,
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.primaryVibrant.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        border: isSelected
            ? Border.all(
                color: AppColors.primaryVibrant.withValues(alpha: 0.35),
                width: 1,
              )
            : null,
      ),
      child: Row(
        mainAxisAlignment: showCompact ? MainAxisAlignment.center : MainAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 19,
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
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? AppColors.primaryVibrant
                      : AppColors.textMain(widget.isDark),
                ),
              ),
            ),
            if (badge != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: AppColors.success,
                  ),
                ),
              )
            else if (isSelected)
              Container(
                width: 5,
                height: 5,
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
      },
      child: itemContent,
    );
  }
}

// Interactive Spotlight / Command Palette Dialog
class _CommandPaletteDialog extends StatefulWidget {
  final bool isDark;
  final Function(int) onSelectIndex;
  final VoidCallback toggleTheme;
  final VoidCallback onLogout;

  const _CommandPaletteDialog({
    required this.isDark,
    required this.onSelectIndex,
    required this.toggleTheme,
    required this.onLogout,
  });

  @override
  State<_CommandPaletteDialog> createState() => _CommandPaletteDialogState();
}

class _CommandPaletteDialogState extends State<_CommandPaletteDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _filter = "";

  final List<Map<String, dynamic>> _allCommands = [
    {"title": "Open Point of Sale (POS)", "subtitle": "Process billing & scan barcodes", "icon": Icons.point_of_sale_rounded, "index": 6},
    {"title": "Overview & Executive Dashboard", "subtitle": "View revenue, low stock & metrics", "icon": Icons.dashboard_rounded, "index": 0},
    {"title": "Inventory Catalog Master", "subtitle": "Browse, CSV import/export & print labels", "icon": Icons.inventory_2_rounded, "index": 1},
    {"title": "Add New Product", "subtitle": "Register a new SKU with GST/HSN", "icon": Icons.add_circle_outline_rounded, "index": 2},
    {"title": "Stock-In (Receive)", "subtitle": "Log incoming stock batches", "icon": Icons.move_to_inbox_rounded, "index": 3},
    {"title": "Suppliers & Purchase Orders", "subtitle": "Manage vendors & receive restock POs", "icon": Icons.local_shipping_rounded, "index": 9},
    {"title": "Customer CRM & Loyalty", "subtitle": "Profiles, store credit & order history", "icon": Icons.groups_rounded, "index": 10},
    {"title": "Reports, GSTR-1 & Audit Log", "subtitle": "Export GST summaries, P&L & activity logs", "icon": Icons.insights_rounded, "index": 4},
    {"title": "Billing Invoices History", "subtitle": "View previous customer bills and PDFs", "icon": Icons.receipt_long_rounded, "index": 7},
    {"title": "Tax & HSN Master", "subtitle": "Configure tax brackets and GST rates", "icon": Icons.account_balance_rounded, "index": 5},
    {"title": "Store Profile & Settings", "subtitle": "Manage store identity and address", "icon": Icons.storefront_rounded, "index": 8},
  ];

  @override
  Widget build(BuildContext context) {
    final filtered = _allCommands.where((cmd) {
      final text = "${cmd["title"]} ${cmd["subtitle"]}".toLowerCase();
      return text.contains(_filter.toLowerCase());
    }).toList();

    return Dialog(
      backgroundColor: AppColors.surface(widget.isDark),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580, maxHeight: 520),
        child: Column(
          children: [
            // Search Input Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.border(widget.isDark).withValues(alpha: 0.6)),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, color: AppColors.primaryVibrant, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      autofocus: true,
                      onChanged: (val) => setState(() => _filter = val),
                      style: TextStyle(color: AppColors.textMain(widget.isDark), fontSize: 14),
                      decoration: InputDecoration(
                        hintText: "Type a command or jump to module...",
                        hintStyle: TextStyle(color: AppColors.textMuted(widget.isDark), fontSize: 14),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  if (_searchCtrl.text.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.clear, size: 16),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _filter = "");
                      },
                    ),
                ],
              ),
            ),

            // Command Items List
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: filtered.length,
                separatorBuilder: (context, index) => Divider(
                  height: 1,
                  color: AppColors.border(widget.isDark).withValues(alpha: 0.3),
                ),
                itemBuilder: (ctx, i) {
                  final cmd = filtered[i];
                  return ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryVibrant.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(cmd["icon"] as IconData, color: AppColors.primaryVibrant, size: 18),
                    ),
                    title: Text(
                      cmd["title"] as String,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMain(widget.isDark),
                      ),
                    ),
                    subtitle: Text(
                      cmd["subtitle"] as String,
                      style: TextStyle(fontSize: 11, color: AppColors.textMuted(widget.isDark)),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 12),
                    onTap: () {
                      Navigator.pop(context);
                      widget.onSelectIndex(cmd["index"] as int);
                    },
                  );
                },
              ),
            ),

            // Footer Quick Actions
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.inputBg(widget.isDark),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
                border: Border(
                  top: BorderSide(color: AppColors.border(widget.isDark).withValues(alpha: 0.6)),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Quick Shortcuts",
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMuted(widget.isDark)),
                  ),
                  Row(
                    children: [
                      TextButton.icon(
                        icon: Icon(widget.isDark ? Icons.light_mode : Icons.dark_mode, size: 14),
                        label: Text(widget.isDark ? "Light Mode" : "Dark Mode", style: const TextStyle(fontSize: 11)),
                        onPressed: () {
                          widget.toggleTheme();
                          Navigator.pop(context);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Operational Notifications Dialog
class _NotificationCenterDialog extends StatelessWidget {
  final bool isDark;

  const _NotificationCenterDialog({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final notifications = [
      {
        "title": "Low Stock Threshold Alert",
        "desc": "4 master products have reached reorder level (<= 5 units remaining).",
        "time": "12m ago",
        "icon": Icons.warning_amber_rounded,
        "color": AppColors.accentAmber,
      },
      {
        "title": "POS Checkout Complete",
        "desc": "Invoice #1042 generated successfully for ₹1,420 (CASH).",
        "time": "45m ago",
        "icon": Icons.check_circle_outline_rounded,
        "color": AppColors.success,
      },
      {
        "title": "Cloud Master Sync Complete",
        "desc": "Catalog data safely verified with cloud PostgreSQL storage.",
        "time": "2h ago",
        "icon": Icons.cloud_done_rounded,
        "color": AppColors.primaryVibrant,
      },
      {
        "title": "AI Demand Velocity Forecast",
        "desc": "Groq LLM projects a 25% surge in Dairy categories this weekend.",
        "time": "4h ago",
        "icon": Icons.bolt_rounded,
        "color": AppColors.accentViolet,
      },
    ];

    return Dialog(
      backgroundColor: AppColors.surface(isDark),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.notifications_active_rounded, color: AppColors.primaryVibrant, size: 20),
                      const SizedBox(width: 10),
                      Text(
                        "Activity & Alerts",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textMain(isDark),
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: notifications.length,
                separatorBuilder: (context, index) => Divider(
                  height: 1,
                  color: AppColors.border(isDark).withValues(alpha: 0.3),
                ),
                itemBuilder: (ctx, i) {
                  final item = notifications[i];
                  final color = item["color"] as Color;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(item["icon"] as IconData, color: color, size: 18),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    item["title"] as String,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: AppColors.textMain(isDark),
                                    ),
                                  ),
                                  Text(
                                    item["time"] as String,
                                    style: TextStyle(fontSize: 10, color: AppColors.textMuted(isDark)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item["desc"] as String,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSub(isDark),
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
