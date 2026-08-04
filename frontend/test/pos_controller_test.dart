// test/pos_controller_test.dart

import 'package:flutter_test/flutter_test.dart';
// Note: Adjust the import path based on your exact app name
import 'package:frontend/controllers/pos_controller.dart'; 

void main() {
  // We use a 'group' to keep our POS tests organized
  group('POS Controller Core Math & Logic', () {
    late PosController controller;

    // setUp() runs once before EVERY single test to give us a fresh, empty cart
    setUp(() {
      controller = PosController();
    });

    test('Adding a new item calculates Subtotal and Tax correctly', () {
      // 1. Setup Data
      final product = {
        'sku': 'SHOE-001',
        'mrp': 1000.0,
        'gst_rate': 18.0, // 18% tax
        'stock': 10
      };

      // 2. Perform Action
      controller.addItem(product);

      // 3. Verify Results (Expectations)
      expect(controller.cart.length, 1);
      expect(controller.subtotal, 1000.0);
      expect(controller.taxTotal, 180.0);       // 18% of 1000
      expect(controller.grandTotal, 1180.0); 
    });

    test('Adding multiple items aggregates totals correctly', () {
      controller.addItem({'sku': 'ITEM-1', 'mrp': 500.0, 'gst_rate': 5.0, 'stock': 5});
      controller.addItem({'sku': 'ITEM-2', 'mrp': 200.0, 'gst_rate': 12.0, 'stock': 5});

      expect(controller.subtotal, 700.0);
      expect(controller.taxTotal, 25.0 + 24.0); // 5% of 500 + 12% of 200
      expect(controller.grandTotal, 749.0);
    });

    test('Applying a discount reduces tax and total proportionally', () {
      controller.addItem({'sku': 'ITEM-1', 'mrp': 1000.0, 'gst_rate': 18.0, 'stock': 5});
      
      // Give a 200 Rupee discount
      controller.applyDiscount('ITEM-1', 200.0);

      // Tax should now be calculated on 800, not 1000.
      expect(controller.subtotal, 800.0);
      expect(controller.taxTotal, 144.0); // 18% of 800
      expect(controller.grandTotal, 944.0);
    });

    test('Stock limits prevent adding more items than available', () {
      final product = {'sku': 'LIMITED-ITEM', 'mrp': 100.0, 'gst_rate': 0.0, 'stock': 2};
      
      controller.addItem(product); // Qty = 1
      controller.addItem(product); // Qty = 2

      // The 3rd attempt should throw our custom Exception
      expect(() => controller.addItem(product), throwsException);
      expect(controller.cart[0]['qty'], 2); // Qty should remain safely at 2
    });

    test('Setting quantity to 0 removes the item from the cart', () {
      controller.addItem({'sku': 'ITEM-1', 'mrp': 1000.0, 'gst_rate': 18.0, 'stock': 5});
      expect(controller.cart.length, 1);

      controller.updateQuantity('ITEM-1', 0);
      expect(controller.cart.length, 0); // Cart should be empty
      expect(controller.grandTotal, 0.0);
    });
  });
}