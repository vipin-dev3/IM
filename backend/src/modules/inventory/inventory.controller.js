const pool = require('../../shared/db/pool');
const { logActivity } = require('../../shared/utils/auditLogger');

exports.allocateInventory = async (req, res) => {
    const { product_code, quantity, tray_id, location_id, user_id } = req.body;
    const store_id = req.user.store_id;

    if (!store_id) return res.status(400).json({ error: 'Store profile not found. Please complete your store setup.' });

    const qty = parseInt(quantity, 10);
    if (!product_code || !Number.isInteger(qty) || qty === 0) {
        return res.status(400).json({ error: 'Valid product_code and non-zero quantity are required.' });
    }

    const invId = 'INV-' + Date.now().toString().slice(-6) + Math.floor(Math.random() * 100);
    try {
        await pool.query(
            `INSERT INTO inventory (inventory_id, product_code, quantity, tray_id, location_id, user_id, store_id) VALUES ($1, $2, $3, $4, $5, $6, $7)`,
            [invId, product_code, qty, tray_id || 'DEFAULT_TRAY', location_id || 'MAIN_STORE', user_id || req.user.email || 'STORE_KEEPER', store_id]
        );

        await logActivity(pool, {
            storeId: store_id,
            actorEmail: req.user.email,
            actorRole: req.user.role,
            action: 'STOCK_ALLOCATED',
            entityType: 'INVENTORY',
            entityId: product_code,
            details: `Allocated ${qty > 0 ? '+' : ''}${qty} units to ${tray_id} (${location_id})`,
        });

        res.status(201).json({ message: 'Inventory allocated.', inventory_id: invId });
    } catch (err) {
        res.status(500).json({ error: 'We encountered an unexpected error. Please try again later.' });
    }
};
