const pool = require('../../shared/db/pool');
const { logActivity } = require('../../shared/utils/auditLogger');

exports.getAllHsn = async (req, res) => {
    const store_id = req.user.store_id;
    if (!store_id) return res.status(400).json({ error: 'Store not registered.' });

    try {
        const { rows } = await pool.query(`SELECT * FROM hsn_master WHERE store_id = $1 AND status = 'ACTIVE' ORDER BY created_at DESC`, [store_id]);
        res.json(rows);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
};

exports.createOrUpdateHsn = async (req, res) => {
    const { old_hsnid, category, product_sub_type, hsn_code, uqc, description, gst_rate } = req.body;
    const store_id = req.user.store_id;

    if (!store_id) return res.status(400).json({ error: 'Store not registered.' });

    const newHsnId = 'HSN-' + Date.now().toString().slice(-6) + Math.floor(Math.random() * 100);
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        if (old_hsnid) await client.query(`UPDATE hsn_master SET status = 'INACTIVE' WHERE hsnid = $1 AND store_id = $2`, [old_hsnid, store_id]);
        const insertSql = `INSERT INTO hsn_master (hsnid, category, product_sub_type, hsn_code, uqc, description, gst_rate, status, store_id) VALUES ($1, $2, $3, $4, $5, $6, $7, 'ACTIVE', $8)`;
        await client.query(insertSql, [newHsnId, category, product_sub_type, hsn_code, uqc, description, parseFloat(gst_rate), store_id]);

        await logActivity(client, {
            storeId: store_id,
            actorEmail: req.user.email,
            actorRole: req.user.role,
            action: old_hsnid ? 'HSN_UPDATED' : 'HSN_CREATED',
            entityType: 'HSN',
            entityId: hsn_code,
            details: `${old_hsnid ? 'Updated' : 'Created'} HSN ${hsn_code} (${gst_rate}% GST)`,
        });

        await client.query('COMMIT');
        res.status(201).json({ message: old_hsnid ? 'HSN updated' : 'New HSN created.', new_hsnid: newHsnId });
    } catch (err) {
        await client.query('ROLLBACK');
        res.status(500).json({ error: err.message });
    } finally {
        client.release();
    }
};
