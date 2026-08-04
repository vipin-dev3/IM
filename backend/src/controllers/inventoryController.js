const pool = require('../db/pool');

exports.allocateInventory = async (req, res) => {
    const { product_code, quantity, tray_id, location_id, user_id } = req.body;
    const store_id = req.user.store_id;

    if (!store_id) return res.status(400).json({ error: 'Store profile not found. Please complete your store setup.' });

    const invId = 'INV-' + Date.now().toString().slice(-6) + Math.floor(Math.random() * 100);
    try {
        await pool.query(`INSERT INTO inventory (inventory_id, product_code, quantity, tray_id, location_id, user_id, store_id) VALUES ($1, $2, $3, $4, $5, $6, $7)`, [invId, product_code, parseInt(quantity), tray_id, location_id, user_id || 'STORE_KEEPER', store_id]);
        res.status(201).json({ message: 'Inventory allocated.', inventory_id: invId });
    } catch (err) {
        res.status(500).json({ error: 'We encountered an unexpected error. Please try again later.' });
    }
};
