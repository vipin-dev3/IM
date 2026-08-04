const pool = require('../db/pool');

exports.scanProduct = async (req, res) => {
    const code = req.params.code;
    const store_id = req.user.store_id;

    if (!store_id) return res.status(400).json({ error: 'Store profile not found. Please complete your store setup.' });

    const sql = `
        SELECT
            p.*,
            COALESCE(SUM(i.quantity), 0) as stock,
            COALESCE(h.gst_rate, 0) as gst_rate
        FROM products p
        LEFT JOIN inventory i ON p.product_code = i.product_code AND i.store_id = $2
        LEFT JOIN hsn_master h ON p.hsn_code = h.hsn_code AND h.status = 'ACTIVE' AND h.store_id = $2
        WHERE p.store_id = $2 AND (p.sku = $1 OR p.gtin = $1)
        GROUP BY p.product_code, h.gst_rate
    `;

    try {
        const { rows } = await pool.query(sql, [code, store_id]);
        if (rows.length === 0) return res.status(404).json({ error: 'The requested item could not be located.' });
        if (parseInt(rows[0].stock) <= 0) return res.status(400).json({ error: 'Product out of stock!' });
        res.json(rows[0]);
    } catch (err) {
        res.status(500).json({ error: 'We encountered an unexpected error. Please try again later.' });
    }
};

exports.checkout = async (req, res) => {
    const { items, customer_id, payment_method } = req.body;
    const store_id = req.user.store_id;

    if (!store_id) return res.status(400).json({ error: 'Store profile not found. Please complete your store setup.' });

    if (!items || !Array.isArray(items) || items.length === 0) {
        return res.status(400).json({ error: 'Cart is empty or invalid' });
    }

    const invoiceId = 'INV-' + Date.now().toString().slice(-8) + '-' + Math.floor(Math.random() * 1000);
    const preparedItems = [];
    let serverTotal = 0;

    try {
        for (const item of items) {
            // ... validation logic stays same ...
            const productCode = item.product_code || item.id;
            const sku = item.sku || productCode;
            const qty = parseInt(item.qty, 10);
            const mrp = parseFloat(item.mrp);
            const discount = parseFloat(item.discount || 0);
            const gstRate = parseFloat(item.gst_rate || item.applied_vat_rate || 0);

            if (!productCode) throw new Error(`Product code is missing for ${item.product_name || 'unknown item'}`);
            if (!sku) throw new Error(`SKU is missing for ${item.product_name || productCode}`);
            if (!Number.isInteger(qty) || qty <= 0) throw new Error(`Invalid quantity for ${item.product_name || productCode}`);
            if (!Number.isFinite(mrp) || mrp < 0) throw new Error(`Invalid MRP for ${item.product_name || productCode}`);
            if (!Number.isFinite(discount) || discount < 0 || discount > 100) throw new Error(`Invalid discount for ${item.product_name || productCode}`);
            if (!Number.isFinite(gstRate) || gstRate < 0) throw new Error(`Invalid tax rate for ${item.product_name || productCode}`);

            const discountedUnitPrice = mrp * (1 - (discount / 100));
            const salesValue = discountedUnitPrice * qty;
            const taxValue = salesValue * (gstRate / 100);

            serverTotal += salesValue + taxValue;
            preparedItems.push({
                productCode,
                sku,
                category: item.category || null,
                subCategory: item.sub_category || null,
                power: item.power || null,
                qty,
                mrp,
                discount,
                gstRate,
                taxValue,
                salesValue,
            });
        }
    } catch (e) {
        return res.status(400).json({ error: e.message });
    }

    const client = await pool.connect();
    try {
        await client.query('BEGIN');

        // Check if items belong to the store and have enough stock
        for (const item of preparedItems) {
             const stockRes = await client.query(
                 'SELECT COALESCE(SUM(quantity), 0) as stock FROM inventory WHERE product_code = $1 AND store_id = $2',
                 [item.productCode, store_id]
             );
             if (parseInt(stockRes.rows[0].stock) < item.qty) {
                 throw new Error(`Insufficient stock for ${item.sku}`);
             }
        }

        const invoiceMeta = await client.query(
            `SELECT data_type
             FROM information_schema.columns
             WHERE table_name = 'sales_header' AND column_name = 'invoice_id'
             LIMIT 1`
        );
        const invoiceType = invoiceMeta.rows[0]?.data_type || '';
        const hasTextInvoiceId = invoiceType.includes('character') || invoiceType === 'text';
        let savedInvoiceId = invoiceId;

        if (hasTextInvoiceId) {
            await client.query(
                'INSERT INTO sales_header (invoice_id, customer_id, total_amount, payment_method, store_id) VALUES ($1, $2, $3, $4, $5)',
                [savedInvoiceId, customer_id || 'Walk-in', Number(serverTotal.toFixed(2)), payment_method || 'CASH', store_id]
            );
        } else {
            const headerRes = await client.query(
                'INSERT INTO sales_header (customer_id, total_amount, payment_method, store_id) VALUES ($1, $2, $3, $4) RETURNING invoice_id',
                [customer_id || 'Walk-in', Number(serverTotal.toFixed(2)), payment_method || 'CASH', store_id]
            );
            savedInvoiceId = headerRes.rows[0].invoice_id;
        }

        for (const item of preparedItems) {
            await client.query(
                `INSERT INTO sales_line_items
                    (invoice_id, sku, product_code, category, sub_category, power, qty, mrp, discount, applied_vat_rate, tax_value, sales_value)
                 VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12)`,
                [
                    savedInvoiceId,
                    item.sku,
                    item.productCode,
                    item.category,
                    item.subCategory,
                    item.power,
                    item.qty,
                    item.mrp,
                    item.discount,
                    item.gstRate,
                    Number(item.taxValue.toFixed(2)),
                    Number(item.salesValue.toFixed(2)),
                ]
            );

            // Deduct inventory
            await client.query(
                `INSERT INTO inventory (inventory_id, product_code, quantity, tray_id, location_id, user_id, store_id)
                 VALUES ($1, $2, $3, $4, $5, $6, $7)`,
                ['SALE-' + savedInvoiceId + '-' + item.sku, item.productCode, -item.qty, 'SOLD', 'CUSTOMER', req.user.email, store_id]
            );
        }

        await client.query('COMMIT');

        const storeRes = await client.query('SELECT store_name FROM stores WHERE id = $1', [store_id]);
        const storeName = storeRes.rows[0]?.store_name || 'My Store';

        res.status(201).json({
            success: true,
            invoice_id: savedInvoiceId,
            total: Number(serverTotal.toFixed(2)),
            store_name: storeName
        });
    } catch (e) {
        await client.query('ROLLBACK');
        console.error('Checkout Transaction Failed:', e.message);
        res.status(500).json({ error: 'We encountered an unexpected error. Please try again later.' });
    } finally {
        client.release();
    }
};
