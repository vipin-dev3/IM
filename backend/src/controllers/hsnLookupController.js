const pool = require('../db/pool');

exports.lookupHsn = async (req, res) => {
    const { code } = req.query;
    if (!code) return res.status(400).json({ error: 'HSN code is required.' });

    try {
        // Search for existing HSN details in the database across all stores
        // to provide "auto-fetch" suggestions
        const { rows } = await pool.query(
            `SELECT category, product_sub_type, uqc FROM hsn_master WHERE hsn_code = $1 LIMIT 1`,
            [code]
        );

        if (rows.length > 0) {
            res.json(rows[0]);
        } else {
            // If not found in hsn_master, maybe look in products if there's any link (though less likely useful for UQC)
            res.status(404).json({ error: 'HSN code details not found.' });
        }
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
};
