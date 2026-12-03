const pool = require('../../shared/db/pool');
const { logActivity } = require('../../shared/utils/auditLogger');

exports.getAllCustomers = async (req, res) => {
    const store_id = req.user.store_id;
    if (!store_id) return res.status(400).json({ error: 'Store profile not found.' });

    try {
        const { rows } = await pool.query(
            `SELECT c.*,
                    (SELECT COUNT(*) FROM sales_header sh WHERE sh.store_id = $1 AND (sh.customer_id = c.name OR sh.customer_id = c.customer_code OR sh.customer_id = c.phone)) AS order_count
             FROM customers c
             WHERE c.store_id = $1
             ORDER BY c.created_at DESC`,
            [store_id]
        );
        res.json(rows);
    } catch (err) {
        console.error('Get customers error:', err);
        res.status(500).json({ error: 'Failed to load customers.' });
    }
};

exports.createCustomer = async (req, res) => {
    const store_id = req.user.store_id;
    const { name, phone, email, address, credit_balance } = req.body;

    if (!store_id) return res.status(400).json({ error: 'Store profile not found.' });
    if (!name || !String(name).trim()) return res.status(400).json({ error: 'Customer name is required.' });

    const code = 'CUST-' + Date.now().toString().slice(-5);

    try {
        const { rows } = await pool.query(
            `INSERT INTO customers (customer_code, name, phone, email, address, credit_balance, store_id)
             VALUES ($1, $2, $3, $4, $5, $6, $7)
             RETURNING *`,
            [code, String(name).trim(), phone || '', email || '', address || '', parseFloat(credit_balance || 0), store_id]
        );

        await logActivity(pool, {
            storeId: store_id,
            actorEmail: req.user.email,
            actorRole: req.user.role,
            action: 'CUSTOMER_CREATED',
            entityType: 'CUSTOMER',
            entityId: code,
            details: `Registered customer "${rows[0].name}"`,
        });

        res.status(201).json(rows[0]);
    } catch (err) {
        console.error('Create customer error:', err);
        res.status(500).json({ error: 'Failed to create customer.' });
    }
};

exports.updateCustomer = async (req, res) => {
    const store_id = req.user.store_id;
    const { id } = req.params;
    const { name, phone, email, address, credit_balance, loyalty_points } = req.body;

    if (!store_id) return res.status(400).json({ error: 'Store profile not found.' });
    if (!name || !String(name).trim()) return res.status(400).json({ error: 'Customer name is required.' });

    try {
        const { rows } = await pool.query(
            `UPDATE customers
             SET name = $1,
                 phone = $2,
                 email = $3,
                 address = $4,
                 credit_balance = COALESCE($5, credit_balance),
                 loyalty_points = COALESCE($6, loyalty_points)
             WHERE id = $7 AND store_id = $8
             RETURNING *`,
            [
                String(name).trim(),
                phone || '',
                email || '',
                address || '',
                credit_balance !== undefined ? parseFloat(credit_balance) : null,
                loyalty_points !== undefined ? parseInt(loyalty_points, 10) : null,
                id,
                store_id,
            ]
        );

        if (rows.length === 0) return res.status(404).json({ error: 'Customer not found.' });

        await logActivity(pool, {
            storeId: store_id,
            actorEmail: req.user.email,
            actorRole: req.user.role,
            action: 'CUSTOMER_UPDATED',
            entityType: 'CUSTOMER',
            entityId: rows[0].customer_code,
            details: `Updated customer ledger for "${rows[0].name}"`,
        });

        res.json(rows[0]);
    } catch (err) {
        console.error('Update customer error:', err);
        res.status(500).json({ error: 'Failed to update customer.' });
    }
};

exports.getCustomerOrders = async (req, res) => {
    const store_id = req.user.store_id;
    const { id } = req.params;
    if (!store_id) return res.status(400).json({ error: 'Store profile not found.' });

    try {
        const { rows: custRows } = await pool.query('SELECT * FROM customers WHERE id = $1 AND store_id = $2', [id, store_id]);
        if (custRows.length === 0) return res.status(404).json({ error: 'Customer not found.' });
        const customer = custRows[0];

        const { rows: orders } = await pool.query(
            `SELECT invoice_id, customer_id, total_amount, payment_method, created_at
             FROM sales_header
             WHERE store_id = $1 AND (customer_id = $2 OR customer_id = $3 OR customer_id = $4)
             ORDER BY created_at DESC
             LIMIT 50`,
            [store_id, customer.name, customer.customer_code, customer.phone]
        );

        res.json({ customer, orders });
    } catch (err) {
        console.error('Customer orders error:', err);
        res.status(500).json({ error: 'Failed to fetch customer order history.' });
    }
};
