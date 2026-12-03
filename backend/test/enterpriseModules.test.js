const { generateSegment } = require('../src/modules/inventory/sku.util');
const { validateSQL } = require('../src/shared/middleware/sqlValidator');
const { logActivity } = require('../src/shared/utils/auditLogger');

describe('Inventory SKU & Shared Security/Audit Modules', () => {
    test('generateSegment creates clean fixed-length SKU segments', () => {
        expect(generateSegment('Apple', 4)).toBe('APPL');
        expect(generateSegment('Running Shoes', 2, true)).toBe('RS');
        expect(generateSegment('Size 42', 2, false, true)).toBe('42');
        expect(generateSegment('', 3)).toBe('XXX');
    });

    test('validateSQL allows safe SELECT queries and rejects destructive statements', () => {
        expect(validateSQL('SELECT product_name, mrp FROM products WHERE store_id = 1')).toBe(true);
        expect(() => validateSQL('DROP TABLE products')).toThrow();
        expect(() => validateSQL('SELECT * FROM products; DELETE FROM users')).toThrow();
    });

    test('logActivity safely records activity into activity_logs', async () => {
        const mockPool = { query: jest.fn().mockResolvedValue({ rowCount: 1 }) };
        await logActivity(mockPool, {
            storeId: 1,
            actorEmail: 'owner@erp.dev',
            actorRole: 'owner',
            action: 'PRODUCT_CREATED',
            entityType: 'PRODUCT',
            entityId: 'APPL-RS-01',
            details: 'Created test item',
        });

        expect(mockPool.query).toHaveBeenCalledWith(
            expect.stringContaining('INSERT INTO activity_logs'),
            [1, 'owner@erp.dev', 'owner', 'PRODUCT_CREATED', 'PRODUCT', 'APPL-RS-01', 'Created test item']
        );
    });
});
