const pool = require('../../shared/db/pool');
const { logActivity } = require('../../shared/utils/auditLogger');

exports.getAllSuppliers = async (req, res) => {
    const store_id = req.user.store_id;
    if (!store_id) return res.status(400).json({ error: 'Store profile not found.' });

    try {
        const { rows } = await pool.query(
            `SELECT s.*,
                    COUNT(po.po_id) AS po_count,
                    COALESCE(SUM(po.total_amount), 0) AS total_purchased
             FROM suppliers s
             LEFT JOIN purchase_orders po ON po.supplier_id = s.id AND po.store_id = $1
             WHERE s.store_id = $1
             GROUP BY s.id
             ORDER BY s.created_at DESC`,
            [store_id]
        );
        res.json(rows);
    } catch (err) {
        console.error('Get suppliers error:', err);
        res.status(500).json({ error: 'Failed to load suppliers.' });
    }
};

exports.createSupplier = async (req, res) => {
    const store_id = req.user.store_id;
    const { name, contact_person, phone, email, gstin, address, payment_terms } = req.body;

    if (!store_id) return res.status(400).json({ error: 'Store profile not found.' });
    if (!name || String(name).trim().isEmpty) return res.status(400).json({ error: 'Supplier name is required.' });

    const supplierCode = 'SUP-' + Date.now().toString().slice(-5);

    try {
        const { rows } = await pool.query(
            `INSERT INTO suppliers (supplier_code, name, contact_person, phone, email, gstin, address, payment_terms, store_id)
             VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
             RETURNING *`,
            [supplierCode, String(name).trim(), contact_person || '', phone || '', email || '', gstin || '', address || '', payment_terms || 'Net 30', store_id]
        );

        await logActivity(pool, {
            storeId: store_id,
            actorEmail: req.user.email,
            actorRole: req.user.role,
            action: 'SUPPLIER_CREATED',
            entityType: 'SUPPLIER',
            entityId: supplierCode,
            details: `Added vendor "${rows[0].name}"`,
        });

        res.status(201).json(rows[0]);
    } catch (err) {
        console.error('Create supplier error:', err);
        res.status(500).json({ error: 'Failed to create supplier.' });
    }
};

exports.updateSupplier = async (req, res) => {
    const store_id = req.user.store_id;
    const { id } = req.params;
    const { name, contact_person, phone, email, gstin, address, payment_terms } = req.body;

    if (!store_id) return res.status(400).json({ error: 'Store profile not found.' });
    if (!name) return res.status(400).json({ error: 'Supplier name is required.' });

    try {
        const { rows } = await pool.query(
            `UPDATE suppliers
             SET name = $1, contact_person = $2, phone = $3, email = $4, gstin = $5, address = $6, payment_terms = $7
             WHERE id = $8 AND store_id = $9
             RETURNING *`,
            [String(name).trim(), contact_person || '', phone || '', email || '', gstin || '', address || '', payment_terms || 'Net 30', id, store_id]
        );

        if (rows.length === 0) return res.status(404).json({ error: 'Supplier not found.' });

        await logActivity(pool, {
            storeId: store_id,
            actorEmail: req.user.email,
            actorRole: req.user.role,
            action: 'SUPPLIER_UPDATED',
            entityType: 'SUPPLIER',
            entityId: rows[0].supplier_code,
            details: `Updated vendor "${rows[0].name}"`,
        });

        res.json(rows[0]);
    } catch (err) {
        console.error('Update supplier error:', err);
        res.status(500).json({ error: 'Failed to update supplier.' });
    }
};

exports.deleteSupplier = async (req, res) => {
    const store_id = req.user.store_id;
    const { id } = req.params;

    if (!store_id) return res.status(400).json({ error: 'Store profile not found.' });

    try {
        const result = await pool.query('DELETE FROM suppliers WHERE id = $1 AND store_id = $2 RETURNING name, supplier_code', [id, store_id]);
        if (result.rowCount === 0) return res.status(404).json({ error: 'Supplier not found.' });

        await logActivity(pool, {
            storeId: store_id,
            actorEmail: req.user.email,
            actorRole: req.user.role,
            action: 'SUPPLIER_DELETED',
            entityType: 'SUPPLIER',
            entityId: result.rows[0].supplier_code,
            details: `Deleted vendor "${result.rows[0].name}"`,
        });

        res.json({ message: 'Supplier deleted' });
    } catch (err) {
        console.error('Delete supplier error:', err);
        res.status(500).json({ error: 'Failed to delete supplier.' });
    }
};

exports.getPurchaseOrders = async (req, res) => {
    const store_id = req.user.store_id;
    if (!store_id) return res.status(400).json({ error: 'Store profile not found.' });

    try {
        const { rows: orders } = await pool.query(
            `SELECT po.*, COALESCE(s.name, po.supplier_name, 'Direct Supplier') AS resolved_supplier_name
             FROM purchase_orders po
             LEFT JOIN suppliers s ON s.id = po.supplier_id
             WHERE po.store_id = $1
             ORDER BY po.created_at DESC
             LIMIT 100`,
            [store_id]
        );

        const poIds = orders.map((o) => o.po_id);
        let itemsByPo = {};
        if (poIds.length > 0) {
            const { rows: items } = await pool.query(
                `SELECT * FROM purchase_order_items WHERE po_id = ANY($1::text[])`,
                [poIds]
            );
            for (const item of items) {
                itemsByPo[item.po_id] = itemsByPo[item.po_id] || [];
                itemsByPo[item.po_id].push(item);
            }
        }

        res.json(orders.map((o) => ({ ...o, items: itemsByPo[o.po_id] || [] })));
    } catch (err) {
        console.error('Get purchase orders error:', err);
        res.status(500).json({ error: 'Failed to load purchase orders.' });
    }
};

exports.createPurchaseOrder = async (req, res) => {
    const store_id = req.user.store_id;
    const { supplier_id, supplier_name, items, notes } = req.body;

    if (!store_id) return res.status(400).json({ error: 'Store profile not found.' });
    if (!Array.isArray(items) || items.length === 0) {
        return res.status(400).json({ error: 'At least one purchase order item is required.' });
    }

    const poId = 'PO-' + Date.now().toString().slice(-6) + '-' + Math.floor(Math.random() * 90 + 10);
    let totalAmount = 0;

    for (const item of items) {
        const qty = parseInt(item.qty, 10);
        const unitCost = parseFloat(item.unit_cost || 0);
        if (!Number.isInteger(qty) || qty <= 0) return res.status(400).json({ error: 'Invalid item quantity.' });
        totalAmount += qty * unitCost;
    }

    const client = await pool.connect();
    try {
        await client.query('BEGIN');

        await client.query(
            `INSERT INTO purchase_orders (po_id, supplier_id, supplier_name, store_id, status, total_amount, notes)
             VALUES ($1, $2, $3, $4, 'PENDING', $5, $6)`,
            [poId, supplier_id || null, supplier_name || 'Vendor', store_id, Number(totalAmount.toFixed(2)), notes || '']
        );

        for (const item of items) {
            await client.query(
                `INSERT INTO purchase_order_items (po_id, product_code, product_name, sku, qty, unit_cost)
                 VALUES ($1, $2, $3, $4, $5, $6)`,
                [poId, item.product_code, item.product_name || item.sku, item.sku, parseInt(item.qty, 10), parseFloat(item.unit_cost || 0)]
            );
        }

        await logActivity(client, {
            storeId: store_id,
            actorEmail: req.user.email,
            actorRole: req.user.role,
            action: 'PO_CREATED',
            entityType: 'PURCHASE_ORDER',
            entityId: poId,
            details: `Created PO ${poId} for ₹${totalAmount.toFixed(2)} (${items.length} line items)`,
        });

        await client.query('COMMIT');
        res.status(201).json({ po_id: poId, status: 'PENDING', total_amount: Number(totalAmount.toFixed(2)) });
    } catch (err) {
        await client.query('ROLLBACK');
        console.error('Create PO error:', err);
        res.status(500).json({ error: 'Failed to create purchase order.' });
    } finally {
        client.release();
    }
};

exports.receivePurchaseOrder = async (req, res) => {
    const store_id = req.user.store_id;
    const { poId } = req.params;

    if (!store_id) return res.status(400).json({ error: 'Store profile not found.' });

    const client = await pool.connect();
    try {
        await client.query('BEGIN');

        const { rows: poRows } = await client.query(
            `SELECT * FROM purchase_orders WHERE po_id = $1 AND store_id = $2`,
            [poId, store_id]
        );
        if (poRows.length === 0) {
            await client.query('ROLLBACK');
            return res.status(404).json({ error: 'Purchase order not found.' });
        }
        if (poRows[0].status === 'RECEIVED') {
            await client.query('ROLLBACK');
            return res.status(400).json({ error: 'Purchase order already received.' });
        }

        const { rows: items } = await client.query(
            `SELECT * FROM purchase_order_items WHERE po_id = $1`,
            [poId]
        );

        for (const item of items) {
            if (item.product_code) {
                const invId = 'PO-RCV-' + Date.now().toString().slice(-6) + '-' + item.id;
                await client.query(
                    `INSERT INTO inventory (inventory_id, product_code, quantity, tray_id, location_id, user_id, store_id)
                     VALUES ($1, $2, $3, $4, $5, $6, $7)`,
                    [invId, item.product_code, item.qty, 'PO-INBOUND', 'MAIN_WAREHOUSE', req.user.email || 'PO_RECEIPT', store_id]
                );
            }
        }

        await client.query(
            `UPDATE purchase_orders SET status = 'RECEIVED', received_at = CURRENT_TIMESTAMP WHERE po_id = $1 AND store_id = $2`,
            [poId, store_id]
        );

        await logActivity(client, {
            storeId: store_id,
            actorEmail: req.user.email,
            actorRole: req.user.role,
            action: 'PO_RECEIVED',
            entityType: 'PURCHASE_ORDER',
            entityId: poId,
            details: `Received PO ${poId} and stocked ${items.reduce((s, x) => s + Number(x.qty || 0), 0)} units`,
        });

        await client.query('COMMIT');
        res.json({ message: 'Purchase order received and stock updated.', po_id: poId, status: 'RECEIVED' });
    } catch (err) {
        await client.query('ROLLBACK');
        console.error('Receive PO error:', err);
        res.status(500).json({ error: 'Failed to receive purchase order.' });
    } finally {
        client.release();
    }
};
