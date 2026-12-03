const pool = require('../../shared/db/pool');

exports.getAuditLogs = async (req, res) => {
    const store_id = req.user.store_id;
    if (!store_id) return res.status(400).json({ error: 'Store profile not found.' });

    try {
        const { rows } = await pool.query(
            `SELECT id, actor_email, actor_role, action, entity_type, entity_id, details, created_at
             FROM activity_logs
             WHERE store_id = $1
             ORDER BY created_at DESC
             LIMIT 100`,
            [store_id]
        );
        res.json(rows);
    } catch (err) {
        console.error('Audit logs error:', err);
        res.status(500).json({ error: 'Failed to load activity audit logs.' });
    }
};

exports.getGstSummary = async (req, res) => {
    const store_id = req.user.store_id;
    if (!store_id) return res.status(400).json({ error: 'Store profile not found.' });

    try {
        const { rows } = await pool.query(
            `SELECT
                 COALESCE(p.hsn_code, '0000') AS hsn_code,
                 COALESCE(li.applied_vat_rate, 0) AS gst_rate,
                 COUNT(DISTINCT sh.invoice_id) AS invoice_count,
                 COALESCE(SUM(li.qty), 0) AS total_qty,
                 COALESCE(SUM(li.sales_value), 0) AS taxable_value,
                 COALESCE(SUM(li.tax_value), 0) AS total_tax,
                 COALESCE(SUM(li.tax_value) / 2.0, 0) AS cgst,
                 COALESCE(SUM(li.tax_value) / 2.0, 0) AS sgst,
                 COALESCE(SUM(li.sales_value + li.tax_value), 0) AS gross_total
             FROM sales_line_items li
             JOIN sales_header sh ON sh.invoice_id::text = li.invoice_id::text
             LEFT JOIN products p ON p.product_code = li.product_code AND p.store_id = $1
             WHERE sh.store_id = $1
             GROUP BY COALESCE(p.hsn_code, '0000'), COALESCE(li.applied_vat_rate, 0)
             ORDER BY taxable_value DESC`,
            [store_id]
        );
        res.json(rows);
    } catch (err) {
        console.error('GST summary error:', err);
        res.status(500).json({ error: 'Failed to calculate GST summary.' });
    }
};
