const jwt = require('jsonwebtoken');
const config = require('../../shared/config');
const pool = require('../../shared/db/pool');
const { logActivity } = require('../../shared/utils/auditLogger');

const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

function createToken(user) {
    return jwt.sign(
        { userId: user.id, email: user.email, store_id: user.store_id, role: user.role || 'owner' },
        config.jwtSecret,
        { expiresIn: '7d' }
    );
}

exports.createStore = async (req, res) => {
    const { store_name, store_address, gstin, email, contact_number } = req.body;
    const owner_id = req.user.userId;

    if (!store_name || !store_address || !email || !contact_number) {
        return res.status(400).json({ error: 'Store name, address, email, and contact number are required.' });
    }

    if (!emailRegex.test(email)) {
        return res.status(400).json({ error: 'Please enter a valid store email address.' });
    }

    const client = await pool.connect();
    try {
        await client.query('BEGIN');

        const existingStore = await client.query('SELECT id FROM stores WHERE owner_id = $1', [owner_id]);
        if (existingStore.rows.length > 0) {
            await client.query('ROLLBACK');
            return res.status(400).json({ error: 'User already has a registered store.' });
        }

        const storeResult = await client.query(
            `INSERT INTO stores (store_name, store_address, gstin, email, contact_number, owner_id)
             VALUES ($1, $2, $3, $4, $5, $6)
             RETURNING id`,
            [store_name, store_address, gstin || null, email, contact_number, owner_id]
        );

        const store_id = storeResult.rows[0].id;
        await client.query('UPDATE users SET store_id = $1 WHERE id = $2', [store_id, owner_id]);

        await logActivity(client, {
            storeId: store_id,
            actorEmail: req.user.email,
            actorRole: req.user.role,
            action: 'STORE_CREATED',
            entityType: 'STORE',
            entityId: store_id,
            details: `Registered store "${store_name}"`,
        });

        await client.query('COMMIT');

        const userResult = await pool.query('SELECT * FROM users WHERE id = $1', [owner_id]);
        const user = userResult.rows[0];
        const token = createToken(user);

        res.status(201).json({
            message: 'Store profile created successfully.',
            store_id,
            token,
        });
    } catch (err) {
        await client.query('ROLLBACK');
        console.error('Create store error:', err);
        res.status(500).json({ error: 'Server error' });
    } finally {
        client.release();
    }
};

exports.getStore = async (req, res) => {
    const owner_id = req.user.userId;

    try {
        const result = await pool.query('SELECT * FROM stores WHERE owner_id = $1', [owner_id]);
        if (result.rows.length === 0) {
            return res.status(404).json({ error: 'Store not found for this user.' });
        }
        res.json(result.rows[0]);
    } catch (err) {
        console.error('Get store error:', err);
        res.status(500).json({ error: 'Server error' });
    }
};

exports.updateStore = async (req, res) => {
    const { store_name, store_address, gstin, email, contact_number } = req.body;
    const owner_id = req.user.userId;

    if (!store_name || !store_address || !email || !contact_number) {
        return res.status(400).json({ error: 'Store name, address, email, and contact number are required.' });
    }

    if (!emailRegex.test(email)) {
        return res.status(400).json({ error: 'Please enter a valid store email address.' });
    }

    try {
        const result = await pool.query(
            `UPDATE stores
             SET store_name = $1, store_address = $2, gstin = $3, email = $4, contact_number = $5
             WHERE owner_id = $6
             RETURNING *`,
            [store_name, store_address, gstin || null, email, contact_number, owner_id]
        );

        if (result.rows.length === 0) {
            return res.status(404).json({ error: 'Store not found.' });
        }

        await logActivity(pool, {
            storeId: result.rows[0].id,
            actorEmail: req.user.email,
            actorRole: req.user.role,
            action: 'STORE_UPDATED',
            entityType: 'STORE',
            entityId: result.rows[0].id,
            details: `Updated profile for "${store_name}"`,
        });

        res.json({
            message: 'Store profile updated successfully.',
            store: result.rows[0],
        });
    } catch (err) {
        console.error('Update store error:', err);
        res.status(500).json({ error: 'Server error' });
    }
};
