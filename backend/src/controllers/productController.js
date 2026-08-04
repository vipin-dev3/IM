const pool = require('../db/pool');
const { generateSegment } = require('../utils/sku');

exports.createProduct = async (req, res) => {
    const { gtin, product_name, brand, category_id, sub_category_id, hsn_code, uom, material, color, size, power, cost, mrp, quantity, user_id } = req.body;
    const store_id = req.user.store_id;

    if (!store_id) return res.status(400).json({ error: 'Store profile not found. Please complete your store setup.' });
    if (!product_name || !brand || !category_id || !sub_category_id || !color) return res.status(400).json({ error: 'Missing mandatory fields.' });

    const systemCode = 'PRD-' + Date.now().toString().slice(-6);
    const pBrand = generateSegment(brand, 4, false, false);
    const pSubCat = generateSegment(sub_category_id, 2, true, false);
    const pMat = generateSegment(material, 2, true, false);
    const pCol = generateSegment(color, 2, false, false);
    const pSize = generateSegment(size, 2, false, true);
    const generatedSku = `${pBrand}-${pSubCat}-${pMat}-${pCol}-${pSize}`;

    const sql = `INSERT INTO products (product_code, gtin, product_name, brand, category_id, sub_category_id, hsn_code, uom, material, color, size, power, sku, cost, mrp, user_id, store_id) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17)`;
    const params = [systemCode, gtin || null, product_name, brand, category_id, sub_category_id, hsn_code || '0000', uom || 'Pcs', material || null, color, size || null, power || null, generatedSku, cost || 0.0, mrp || 0.0, user_id || 'ADMIN', store_id];

    try {
        await pool.query(sql, params);
        const initialQty = parseInt(quantity || 0);
        if (initialQty > 0) {
            const invId = 'INV-INIT-' + systemCode;
            await pool.query(`INSERT INTO inventory (inventory_id, product_code, quantity, tray_id, location_id, user_id, store_id) VALUES ($1, $2, $3, $4, $5, $6, $7)`, [invId, systemCode, initialQty, 'DEFAULT_TRAY', 'MAIN_STORE', user_id || 'ADMIN', store_id]);
        }
        res.status(201).json({ message: 'Product saved', product_code: systemCode, sku: generatedSku });
    } catch (err) {
        if (err.code === '23505') return res.status(400).json({ error: `Duplicate SKU (${generatedSku}).` });
        res.status(500).json({ error: 'We encountered an unexpected error. Please try again later.' });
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

    try {
        const { rows } = await pool.query(`SELECT * FROM products WHERE store_id = $1 AND (gtin ILIKE $2 OR product_code ILIKE $2)`, [store_id, query]);
        res.json(rows);
    } catch (err) {
        res.status(500).json({ error: 'We encountered an unexpected error. Please try again later.' });
    }
};

exports.updateProduct = async (req, res) => {
    const pCode = req.params.code;
    const store_id = req.user.store_id;
    const { product_name, brand, category_id, sub_category_id, hsn_code, uom, material, color, size, power, cost, mrp } = req.body;

    if (!store_id) return res.status(400).json({ error: 'Store profile not found. Please complete your store setup.' });

    const pBrand = generateSegment(brand, 4, false, false);
    const pSubCat = generateSegment(sub_category_id, 2, true, false);
    const pMat = generateSegment(material, 2, true, false);
    const pCol = generateSegment(color, 2, false, false);
    const pSize = generateSegment(size, 2, false, true);
    const generatedSku = `${pBrand}-${pSubCat}-${pMat}-${pCol}-${pSize}`;

    const sql = `UPDATE products SET product_name = $1, brand = $2, category_id = $3, sub_category_id = $4, hsn_code = $5, uom = $6, material = $7, color = $8, size = $9, power = $10, sku = $11, cost = $12, mrp = $13 WHERE product_code = $14 AND store_id = $15`;
    const params = [product_name, brand, category_id, sub_category_id, hsn_code || '0000', uom || 'Pcs', material || null, color, size || null, power || null, generatedSku, cost || 0.0, mrp || 0.0, pCode, store_id];

    try {
        const result = await pool.query(sql, params);
        if (result.rowCount === 0) return res.status(404).json({ error: 'The requested item could not be located.' });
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
        const result = await pool.query(`DELETE FROM products WHERE product_code = $1 AND store_id = $2`, [req.params.code, store_id]);
        if (result.rowCount === 0) return res.status(404).json({ error: 'The requested item could not be located.' });
        res.json({ message: 'Deleted' });
    } catch (err) {
        res.status(500).json({ error: 'We encountered an unexpected error. Please try again later.' });
    }
};
