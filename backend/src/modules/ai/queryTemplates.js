const ROLE = { OWNER: 'owner', STORE_MANAGER: 'store_manager' };

module.exports = [
    {
        id: 'top_selling_items',
        roleScope: ROLE.STORE_MANAGER,
        chartable: true,
        examples: [
            'What were our top 3 selling items last month?',
            'top selling products',
            'best selling items',
            'which products sold the most',
            'show me our best sellers',
            'most popular products',
        ],
        buildSql: ({ storeId, limit, period }) =>
            `SELECT p.product_name, SUM(sli.qty) AS total_qty FROM sales_line_items sli ` +
            `JOIN sales_header sh ON sli.invoice_id = sh.invoice_id ` +
            `JOIN products p ON sli.product_code = p.product_code ` +
            `WHERE sh.store_id = ${storeId} AND ${period.condition('sh.created_at')} ` +
            `GROUP BY p.product_name ORDER BY total_qty DESC LIMIT ${limit}`,
        buildContext: ({ limit, period }) => `Showing top ${limit} selling items for ${period.label}`,
    },
    {
        id: 'low_stock_items',
        roleScope: ROLE.STORE_MANAGER,
        chartable: true,
        examples: [
            'Show me items with less than 10 units in stock',
            'low stock items',
            'slow-moving inventory',
            'list slow-moving inventory',
            'which products are running low',
            'current stock level',
        ],
        buildSql: ({ storeId, threshold }) =>
            `SELECT p.product_name, i.quantity FROM inventory i ` +
            `JOIN products p ON i.product_code = p.product_code ` +
            `WHERE i.store_id = ${storeId} AND i.quantity < ${threshold} ORDER BY i.quantity ASC`,
        buildContext: ({ threshold }) => `Showing items with fewer than ${threshold} units in stock`,
    },
    {
        id: 'total_sales',
        roleScope: ROLE.STORE_MANAGER,
        chartable: false,
        examples: [
            "Yesterday's total sales",
            'total sales today',
            'what were our sales last week',
            'revenue last month',
            'how much did we sell',
            'sales last week',
        ],
        buildSql: ({ storeId, period }) =>
            `SELECT COALESCE(SUM(total_amount), 0) AS total_sales FROM sales_header ` +
            `WHERE store_id = ${storeId} AND ${period.condition('created_at')}`,
        buildContext: ({ period }) => `Showing total sales for ${period.label}`,
    },
    {
        id: 'products_by_brand',
        roleScope: ROLE.STORE_MANAGER,
        chartable: true,
        examples: [
            'List products by brand',
            'show products grouped by brand',
            'how many products per brand',
            'products by brand',
            'break down products by brand',
        ],
        buildSql: ({ storeId }) =>
            `SELECT brand, COUNT(*) AS product_count FROM products WHERE store_id = ${storeId} ` +
            `GROUP BY brand ORDER BY product_count DESC`,
        buildContext: () => 'Showing product counts grouped by brand',
    },
    {
        id: 'list_products',
        roleScope: ROLE.STORE_MANAGER,
        chartable: true,
        examples: [
            'what products are there',
            'which products are there',
            'show me all products',
            'list all products',
            'what items do we sell',
            'what do we have in the catalog',
        ],
        buildSql: ({ storeId }) =>
            `SELECT product_name, brand, mrp FROM products WHERE store_id = ${storeId} ` +
            `ORDER BY product_name ASC LIMIT 50`,
        buildContext: () => 'Showing up to 50 products',
    },
];
