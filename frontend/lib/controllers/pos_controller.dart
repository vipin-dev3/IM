// lib/controllers/pos_controller.dart

class PosController {
  List<Map<String, dynamic>> cart = [];

  // Add an item to the cart
  void addItem(Map<String, dynamic> product) {
    // SAFE PARSER: Protects against PostgreSQL returning stock as a String
    int availableStock = int.tryParse(product['stock']?.toString() ?? '') ?? 0;

    int existingIndex = cart.indexWhere((item) => item['sku'] == product['sku']);
    if (existingIndex >= 0) {
      if (cart[existingIndex]['qty'] < availableStock) {
        cart[existingIndex]['qty'] += 1;
      } else {
        throw Exception("Cannot exceed available stock ($availableStock)");
      }
    } else {
      cart.add({
        ...product,
        'qty': 1,
        'stock': availableStock, // Save parsed stock securely into the cart
        'discount': 0.0,
        'mrp': double.tryParse(product['mrp']?.toString() ?? '') ?? 0.0,
        'gst_rate': double.tryParse(product['gst_rate']?.toString() ?? '') ?? 0.0,
      });
    }
  }

  // Update item quantity
  void updateQuantity(String sku, int newQty) {
    int index = cart.indexWhere((item) => item['sku'] == sku);
    if (index >= 0) {
      if (newQty <= 0) {
        cart.removeAt(index);
      } else if (newQty <= (cart[index]['stock'] as int)) {
        cart[index]['qty'] = newQty;
      } else {
        throw Exception("Cannot exceed available stock (${cart[index]['stock']})");
      }
    }
  }

  // Apply a manual discount to a specific item
  void applyDiscount(String sku, double discountAmount) {
    int index = cart.indexWhere((item) => item['sku'] == sku);
    if (index >= 0) {
      if (discountAmount >= cart[index]['mrp']) {
        throw Exception("Discount cannot exceed MRP");
      }
      cart[index]['discount'] = discountAmount;
    }
  }

  // Clear cart
  void clearCart() => cart.clear();

  // --- Core Financial Calculations ---
  double get subtotal => cart.fold(0, (sum, item) => sum + ((item['mrp'] - item['discount']) * item['qty']));
  
  double get taxTotal => cart.fold(0, (sum, item) => sum + (((item['mrp'] - item['discount']) * item['qty']) * (item['gst_rate'] / 100)));
  
  double get grandTotal => subtotal + taxTotal;
}