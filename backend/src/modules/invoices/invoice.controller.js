const { buildInvoiceHtml, getInvoiceDetails } = require('./invoice.util');
const { generatePdfFromHtml } = require('./pdf.util');
const pool = require('../../shared/db/pool');

exports.getAllInvoices = async (req, res) => {
    const store_id = req.user.store_id;
    if (!store_id) return res.status(400).json({ error: 'Store profile not found. Please complete your store setup.' });

    try {
        const { rows } = await pool.query(
            `SELECT
                 h.invoice_id,
                 h.customer_id,
                 h.total_amount,
                 h.payment_method,
                 h.created_at,
                 COALESCE(COUNT(COALESCE(li.line_id, li.line_item_id)), 0) AS item_count,
                 COALESCE(SUM(li.qty), 0) AS total_qty
             FROM sales_header h
             LEFT JOIN sales_line_items li ON li.invoice_id::text = h.invoice_id::text
             WHERE h.store_id = $1
             GROUP BY h.invoice_id, h.customer_id, h.total_amount, h.payment_method, h.created_at
             ORDER BY h.created_at DESC
             LIMIT 200`,
            [store_id]
        );
        res.json(rows);
    } catch (err) {
        res.status(500).json({ error: 'We encountered an unexpected error. Please try again later.' });
    }
};

exports.getInvoiceById = async (req, res) => {
    const store_id = req.user.store_id;
    if (!store_id) return res.status(400).json({ error: 'Store profile not found. Please complete your store setup.' });

    try {
        const invoice = await getInvoiceDetails(req.params.invoiceId);
        if (!invoice || invoice.store_id !== store_id) return res.status(404).json({ error: 'The requested item could not be located.' });
        res.json(invoice);
    } catch (err) {
        res.status(500).json({ error: 'We encountered an unexpected error. Please try again later.' });
    }
};

exports.downloadInvoice = async (req, res) => {
    const store_id = req.user.store_id;
    if (!store_id) return res.status(400).json({ error: 'Store profile not found. Please complete your store setup.' });

    try {
        const invoice = await getInvoiceDetails(req.params.invoiceId);
        if (!invoice || invoice.store_id !== store_id) return res.status(404).json({ error: 'The requested item could not be located.' });

        const html = buildInvoiceHtml(invoice);
        const safeInvoiceId = String(invoice.invoice_id).replace(/[^a-zA-Z0-9_-]/g, '_');

        res.setHeader('Content-Type', 'text/html; charset=utf-8');
        res.setHeader('Content-Disposition', `attachment; filename="invoice-${safeInvoiceId}.html"`);
        res.send(html);
    } catch (err) {
        res.status(500).json({ error: 'We encountered an unexpected error. Please try again later.' });
    }
};

exports.downloadInvoicePdf = async (req, res) => {
    const store_id = req.user.store_id;
    if (!store_id) return res.status(400).json({ error: 'Store profile not found. Please complete your store setup.' });

    try {
        const invoice = await getInvoiceDetails(req.params.invoiceId);
        if (!invoice || invoice.store_id !== store_id) return res.status(404).json({ error: 'The requested item could not be located.' });

        const html = buildInvoiceHtml(invoice);
        const safeInvoiceId = String(invoice.invoice_id).replace(/[^a-zA-Z0-9_-]/g, '_');

        const pdfBuffer = await generatePdfFromHtml(html);

        res.setHeader('Content-Type', 'application/pdf');
        res.setHeader('Content-Disposition', `attachment; filename="invoice-${safeInvoiceId}.pdf"`);
        res.send(pdfBuffer);
    } catch (err) {
        res.status(500).json({ error: 'We encountered an unexpected error. Please try again later.' });
    }
};
