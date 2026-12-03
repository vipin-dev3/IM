import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/demo/demo_store.dart';
import 'package:frontend/core/utils/csv_helper.dart';

void main() {
  group('CsvHelper Verification', () {
    test('toCsv escapes commas and quotes correctly and parseCsv round-trips rows', () {
      final csv = CsvHelper.toCsv(
        ['product_name', 'brand', 'mrp', 'quantity'],
        [
          ['AeroSound, Pro', 'Sonyx', 3999, 10],
          ['Cotton "Crew" Tee', 'UrbanThread', 899, 25],
        ],
      );

      final parsed = CsvHelper.parseCsv(csv);
      expect(parsed.length, 2);
      expect(parsed[0]['product_name'], 'AeroSound, Pro');
      expect(parsed[0]['brand'], 'Sonyx');
      expect(parsed[1]['product_name'], 'Cotton "Crew" Tee');
      expect(parsed[1]['quantity'], '25');
    });
  });

  group('Interactive DemoStore Engine', () {
    setUp(() {
      DemoStore.instance.enterDemoMode();
      DemoStore.instance.resetDemoData();
    });

    test('receivePurchaseOrder transitions PO status and increments product stock', () {
      final watchBefore = DemoStore.instance.products.firstWhere((p) => p['product_code'] == 'PRD-1006');
      expect(watchBefore['total_quantity'], 0);

      DemoStore.instance.receivePurchaseOrder('PO-2026-019');

      final watchAfter = DemoStore.instance.products.firstWhere((p) => p['product_code'] == 'PRD-1006');
      expect(watchAfter['total_quantity'], 8);

      final po = DemoStore.instance.purchaseOrders.firstWhere((p) => p['po_id'] == 'PO-2026-019');
      expect(po['status'], 'RECEIVED');
    });

    test('createDemoInvoice deducts stock, awards loyalty points, and updates GST summary', () {
      final beforeQty = DemoStore.instance.products.firstWhere((p) => p['product_code'] == 'PRD-1001')['total_quantity'] as int;
      final beforePts = DemoStore.instance.customers.firstWhere((c) => c['id'] == 1)['loyalty_points'] as int;

      final res = DemoStore.instance.createDemoInvoice(
        items: [
          {
            'product_code': 'PRD-1001',
            'product_name': 'AeroSound ANC Headphones',
            'sku': 'SONY-EA-PL-BL-00',
            'hsn_code': '8518',
            'qty': 1,
            'mrp': 3999.0,
            'discount': 0.0,
            'gst_rate': 18.0,
          }
        ],
        customerId: 'Aarav Sharma',
        customerRefId: 1,
        paymentMethod: 'UPI',
      );

      expect(res['success'], true);
      final afterQty = DemoStore.instance.products.firstWhere((p) => p['product_code'] == 'PRD-1001')['total_quantity'] as int;
      final afterPts = DemoStore.instance.customers.firstWhere((c) => c['id'] == 1)['loyalty_points'] as int;

      expect(afterQty, beforeQty - 1);
      expect(afterPts, greaterThan(beforePts));
      expect(DemoStore.instance.computeGstSummary(), isNotEmpty);
    });
  });
}
