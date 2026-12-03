class PosController {
  List<Map<String, dynamic>> cart = [];

  void addItem(Map<String, dynamic> product) {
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
        'stock': availableStock,
        'discount': 0.0,
        'mrp': double.tryParse(product['mrp']?.toString() ?? '') ?? 0.0,
        'gst_rate': double.tryParse(product['gst_rate']?.toString() ?? '') ?? 0.0,
      });
    }
  }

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

  void applyDiscount(String sku, double discountAmount) {
    int index = cart.indexWhere((item) => item['sku'] == sku);
    if (index >= 0) {
      if (discountAmount >= cart[index]['mrp']) {
        throw Exception("Discount cannot exceed MRP");
      }
      cart[index]['discount'] = discountAmount;
    }
  }

  void clearCart() => cart.clear();

  double get subtotal => cart.fold(0, (sum, item) => sum + ((item['mrp'] - item['discount']) * item['qty']));

  double get taxTotal => cart.fold(0, (sum, item) => sum + (((item['mrp'] - item['discount']) * item['qty']) * (item['gst_rate'] / 100)));

  double get grandTotal => subtotal + taxTotal;
}
