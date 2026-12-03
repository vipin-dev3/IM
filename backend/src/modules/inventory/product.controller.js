const pool = require('../../shared/db/pool');
const { generateSegment } = require('./sku.util');
const { logActivity } = require('../../shared/utils/auditLogger');

function buildGeneratedSku({ brand, sub_category_id, material, color, size }) {
    const pBrand = generateSegment(brand, 4, false, false);
    const pSubCat = generateSegment(sub_category_id, 2, true, false);
    const pMat = generateSegment(material, 2, true, false);
    const pCol = generateSegment(color, 2, false, false);
    const pSize = generateSegment(size, 2, false, true);
    return `${pBrand}-${pSubCat}-${pMat}-${pCol}-${pSize}`;
}

exports.createProduct = async (req, res) => {
    const { gtin, product_name, brand, category_id, sub_category_id, hsn_code, uom, material, color, size, power, cost, mrp, quantity, reorder_level, user_id } = req.body;
    const store_id = req.user.store_id;

    if (!store_id) return res.status(400).json({ error: 'Store profile not found. Please complete your store setup.' });
    if (!product_name || !brand || !category_id || !sub_category_id || !color) return res.status(400).json({ error: 'Missing mandatory fields.' });

    const systemCode = 'PRD-' + Date.now().toString().slice(-6) + Math.floor(Math.random() * 10);
    const generatedSku = buildGeneratedSku({ brand, sub_category_id, material, color, size });

    const sql = `INSERT INTO products (product_code, gtin, product_name, brand, category_id, sub_category_id, hsn_code, uom, material, color, size, power, sku, cost, mrp, reorder_level, user_id, store_id)
                 VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18)`;
    const params = [systemCode, gtin || null, product_name, brand, category_id, sub_category_id, hsn_code || '0000', uom || 'Pcs', material || null, color, size || null, power || null, generatedSku, cost || 0.0, mrp || 0.0, parseInt(reorder_level || 5, 10), user_id || req.user.email || 'ADMIN', store_id];

    try {
        await pool.query(sql, params);
        const initialQty = parseInt(quantity || 0, 10);
        if (initialQty > 0) {
            const invId = 'INV-INIT-' + systemCode;
            await pool.query(
                `INSERT INTO inventory (inventory_id, product_code, quantity, tray_id, location_id, user_id, store_id) VALUES ($1, $2, $3, $4, $5, $6, $7)`,
                [invId, systemCode, initialQty, 'DEFAULT_TRAY', 'MAIN_STORE', user_id || req.user.email || 'ADMIN', store_id]
            );
        }

        await logActivity(pool, {
            storeId: store_id,
            actorEmail: req.user.email,
            actorRole: req.user.role,
            action: 'PRODUCT_CREATED',
            entityType: 'PRODUCT',
            entityId: generatedSku,
            details: `Added "${product_name}" (Initial Qty: ${initialQty})`,
        });

        res.status(201).json({ message: 'Product saved', product_code: systemCode, sku: generatedSku });
    } catch (err) {
        if (err.code === '23505') return res.status(400).json({ error: `Duplicate SKU (${generatedSku}).` });
        res.status(500).json({ error: 'We encountered an unexpected error. Please try again later.' });
    }
};

exports.bulkImportProducts = async (req, res) => {
    const store_id = req.user.store_id;
    const { products } = req.body;

    if (!store_id) return res.status(400).json({ error: 'Store profile not found. Please complete your store setup.' });
    if (!Array.isArray(products) || products.length === 0) {
        return res.status(400).json({ error: 'Products array is required for bulk import.' });
    }

    const client = await pool.connect();
    let importedCount = 0;
    const skipped = [];

    try {
        await client.query('BEGIN');

        for (let i = 0; i < products.length; i++) {
            const item = products[i];
            if (!item.product_name || !item.brand || !item.category_id) {
                skipped.push({ row: i + 1, reason: 'Missing product_name, brand, or category_id' });
                continue;
            }

            const systemCode = 'PRD-' + Date.now().toString().slice(-6) + '-' + i;
            const sku = item.sku && String(item.sku).trim().length > 0
                ? String(item.sku).trim().toUpperCase()
                : buildGeneratedSku({
                    brand: item.brand,
                    sub_category_id: item.sub_category_id || item.category_id,
                    material: item.material || 'Standard',
                    color: item.color || 'Default',
                    size: item.size || '00',
                });

            try {
                await client.query(
                    `INSERT INTO products (product_code, gtin, product_name, brand, category_id, sub_category_id, hsn_code, uom, material, color, size, power, sku, cost, mrp, reorder_level, user_id, store_id)
                     VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18)`,
                    [
                        systemCode,
                        item.gtin || null,
                        item.product_name,
                        item.brand,
                        item.category_id,
                        item.sub_category_id || item.category_id,
                        item.hsn_code || '0000',
                        item.uom || 'Pcs',
                        item.material || null,
                        item.color || 'Standard',
                        item.size || null,
                        item.power || null,
                        sku,
                        parseFloat(item.cost || 0),
                        parseFloat(item.mrp || 0),
                        parseInt(item.reorder_level || 5, 10),
                        req.user.email || 'CSV_IMPORT',
                        store_id,
                    ]
                );

                const qty = parseInt(item.quantity || 0, 10);
                if (qty > 0) {
                    await client.query(
                        `INSERT INTO inventory (inventory_id, product_code, quantity, tray_id, location_id, user_id, store_id)
                         VALUES ($1, $2, $3, $4, $5, $6, $7)`,
                        ['INV-CSV-' + systemCode, systemCode, qty, 'BULK_IMPORT', 'MAIN_STORE', req.user.email || 'CSV_IMPORT', store_id]
                    );
                }
                importedCount++;
            } catch (rowErr) {
                skipped.push({ row: i + 1, sku, reason: rowErr.code === '23505' ? 'Duplicate SKU' : rowErr.message });
            }
        }

        await logActivity(client, {
            storeId: store_id,
            actorEmail: req.user.email,
            actorRole: req.user.role,
            action: 'PRODUCTS_BULK_IMPORTED',
            entityType: 'PRODUCT',
            details: `Bulk imported ${importedCount} SKUs (${skipped.length} skipped)`,
        });

        await client.query('COMMIT');
        res.status(201).json({ imported: importedCount, skipped });
    } catch (err) {
        await client.query('ROLLBACK');
        res.status(500).json({ error: 'Bulk CSV import failed.' });
    } finally {
        client.release();
    }
};

exports.getAllProducts = async (req, res) => {
    const store_id = req.user.store_id;
    if (!store_id) return res.status(400).json({ error: 'Store profile not found. Please complete your store setup.' });

    const sql = `SELECT p.*, COALESCE(SUM(i.quantity), 0) as total_quantity
                 FROM products p
                 LEFT JOIN inventory i ON p.product_code = i.product_code AND i.store_id = $1
                 WHERE p.store_id = $1
                 GROUP BY p.product_code
                 ORDER BY p.timestamp DESC`;
    try {
        const { rows } = await pool.query(sql, [store_id]);
        res.json(rows);
    } catch (err) {
        res.status(500).json({ error: 'We encountered an unexpected error. Please try again later.' });
    }
};

exports.searchProducts = async (req, res) => {
    const store_id = req.user.store_id;
    const { query } = req.query;
    if (!store_id) return res.status(400).json({ error: 'Store profile not found. Please complete your store setup.' });

    const pattern = `%${String(query || '').trim()}%`;
    try {
        const { rows } = await pool.query(
            `SELECT * FROM products WHERE store_id = $1 AND (gtin ILIKE $2 OR product_code ILIKE $2 OR sku ILIKE $2 OR product_name ILIKE $2) LIMIT 25`,
            [store_id, pattern]
        );
        res.json(rows);
    } catch (err) {
        res.status(500).json({ error: 'We encountered an unexpected error. Please try again later.' });
    }
};

exports.updateProduct = async (req, res) => {
    const pCode = req.params.code;
    const store_id = req.user.store_id;
    const { product_name, brand, category_id, sub_category_id, hsn_code, uom, material, color, size, power, cost, mrp, reorder_level } = req.body;

    if (!store_id) return res.status(400).json({ error: 'Store profile not found. Please complete your store setup.' });

    const generatedSku = buildGeneratedSku({ brand, sub_category_id, material, color, size });

    const sql = `UPDATE products SET product_name = $1, brand = $2, category_id = $3, sub_category_id = $4, hsn_code = $5, uom = $6, material = $7, color = $8, size = $9, power = $10, sku = $11, cost = $12, mrp = $13, reorder_level = COALESCE($14, reorder_level)
                 WHERE product_code = $15 AND store_id = $16`;
    const params = [product_name, brand, category_id, sub_category_id, hsn_code || '0000', uom || 'Pcs', material || null, color, size || null, power || null, generatedSku, cost || 0.0, mrp || 0.0, reorder_level !== undefined ? parseInt(reorder_level, 10) : null, pCode, store_id];

    try {
        const result = await pool.query(sql, params);
        if (result.rowCount === 0) return res.status(404).json({ error: 'The requested item could not be located.' });

        await logActivity(pool, {
            storeId: store_id,
            actorEmail: req.user.email,
            actorRole: req.user.role,
            action: 'PRODUCT_UPDATED',
            entityType: 'PRODUCT',
            entityId: generatedSku,
            details: `Updated catalog details for "${product_name}"`,
        });

        res.json({ message: 'Updated' });
    } catch (err) {
        if (err.code === '23505') return res.status(400).json({ error: 'Duplicate Error.' });
        res.status(500).json({ error: 'We encountered an unexpected error. Please try again later.' });
    }
};

exports.deleteProduct = async (req, res) => {
    const store_id = req.user.store_id;
    if (!store_id) return res.status(400).json({ error: 'Store profile not found. Please complete your store setup.' });

    try {
        const result = await pool.query(`DELETE FROM products WHERE product_code = $1 AND store_id = $2 RETURNING product_name, sku`, [req.params.code, store_id]);
        if (result.rowCount === 0) return res.status(404).json({ error: 'The requested item could not be located.' });

        await logActivity(pool, {
            storeId: store_id,
            actorEmail: req.user.email,
            actorRole: req.user.role,
            action: 'PRODUCT_DELETED',
            entityType: 'PRODUCT',
            entityId: result.rows[0].sku || req.params.code,
            details: `Removed "${result.rows[0].product_name}" from catalog`,
        });

        res.json({ message: 'Deleted' });
    } catch (err) {
        res.status(500).json({ error: 'We encountered an unexpected error. Please try again later.' });
    }
};
