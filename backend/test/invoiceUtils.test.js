const { buildInvoiceHtml } = require('../src/modules/invoices/invoice.util');

describe('Invoice Utilities', () => {
    const mockInvoice = {
        invoice_id: 'INV-123',
        store_name: 'Test Store',
        customer_id: 'CUST-456',
        total_amount: 1180.00,
        payment_method: 'CASH',
        created_at: new Date().toISOString(),
        items: [
            {
                product_name: 'Product 1',
                product_code: 'P001',
                sku: 'SKU001',
                qty: 1,
                mrp: 1000.00,
                discount: 0,
                applied_vat_rate: 18,
                tax_value: 180.00,
                sales_value: 1000.00,
                line_total: 1180.00,
            },
        ],
    };

    test('buildInvoiceHtml should generate a valid HTML string containing key details', () => {
        const html = buildInvoiceHtml(mockInvoice);

        expect(typeof html).toBe('string');
        expect(html).toContain('INV-123');
        expect(html).toContain('Test Store');
        expect(html).toContain('CUST-456');
        expect(html).toContain('Rs.1180.00');
        expect(html).toContain('Product 1');
    });

    test('buildInvoiceHtml should handle missing optional fields', () => {
        const minimalInvoice = { ...mockInvoice, customer_id: null, store_name: null };
        const html = buildInvoiceHtml(minimalInvoice);

        expect(html).toContain('Walk-in');
        expect(html).toContain('INV-123');
    });
});
