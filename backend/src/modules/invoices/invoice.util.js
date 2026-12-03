const pool = require('../../shared/db/pool');

function escapeHtml(value) {
    return String(value ?? '')
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&#39;');
}

function formatMoney(value) {
    const amount = Number(value || 0);
    return amount.toFixed(2);
}

async function getInvoiceDetails(invoiceId) {
    const headerResult = await pool.query(
        `SELECT h.invoice_id, h.store_id, s.store_name, h.customer_id, h.customer_address, h.total_amount, h.payment_method, h.created_at
         FROM sales_header h
         LEFT JOIN stores s ON s.id = h.store_id
         WHERE h.invoice_id::text = $1`,
        [invoiceId]
    );

    if (headerResult.rows.length === 0) return null;

    const lineResult = await pool.query(
        `SELECT
             COALESCE(li.line_id, li.line_item_id) AS line_id,
             li.invoice_id,
             li.sku,
             li.product_code,
             COALESCE(p.product_name, li.product_code) AS product_name,
             li.category,
             li.sub_category,
             li.power,
             li.qty,
             li.mrp,
             li.discount,
             li.applied_vat_rate,
             li.tax_value,
             li.sales_value,
             (li.sales_value + li.tax_value) AS line_total
         FROM sales_line_items li
         LEFT JOIN products p ON p.product_code = li.product_code
         WHERE li.invoice_id::text = $1
         ORDER BY COALESCE(li.line_id, li.line_item_id) ASC`,
        [invoiceId]
    );

    return {
        ...headerResult.rows[0],
        items: lineResult.rows,
    };
}

function buildInvoiceHtml(invoice) {
    const items = invoice.items || [];
    const subtotal = items.reduce((sum, item) => sum + Number(item.sales_value || 0), 0);
    const taxTotal = items.reduce((sum, item) => sum + Number(item.tax_value || 0), 0);
    const createdAt = invoice.created_at
        ? new Date(invoice.created_at).toLocaleString('en-IN')
        : '';

    const rows = items.map((item, index) => `
        <tr>
            <td>${index + 1}</td>
            <td>
                <strong>${escapeHtml(item.product_name)}</strong><br>
                <span>${escapeHtml(item.product_code)} | ${escapeHtml(item.sku)}</span>
            </td>
            <td>${escapeHtml(item.category || '-')}</td>
            <td>${escapeHtml(item.power || '-')}</td>
            <td class="num">${escapeHtml(item.qty)}</td>
            <td class="num">Rs.${formatMoney(item.mrp)}</td>
            <td class="num">${formatMoney(item.discount)}%</td>
            <td class="num">${formatMoney(item.applied_vat_rate)}%</td>
            <td class="num">Rs.${formatMoney(item.tax_value)}</td>
            <td class="num">Rs.${formatMoney(item.line_total)}</td>
        </tr>
    `).join('');

    return `<!doctype html>
<html>
<head>
    <meta charset="utf-8">
    <title>Invoice ${escapeHtml(invoice.invoice_id)}</title>
    <style>
        body { font-family: Arial, sans-serif; color: #172033; margin: 32px; }
        .top { display: flex; justify-content: space-between; gap: 24px; border-bottom: 2px solid #1e88e5; padding-bottom: 18px; }
        h1 { margin: 0 0 8px; font-size: 28px; }
        .muted { color: #667085; font-size: 13px; }
        .box { margin-top: 24px; display: grid; grid-template-columns: 1fr 1fr; gap: 16px; }
        .panel { border: 1px solid #d0d5dd; border-radius: 8px; padding: 14px; }
        table { width: 100%; border-collapse: collapse; margin-top: 24px; font-size: 13px; }
        th { background: #f2f4f7; text-align: left; }
        th, td { border: 1px solid #d0d5dd; padding: 10px; vertical-align: top; }
        td span { color: #667085; font-size: 12px; }
        .num { text-align: right; white-space: nowrap; }
        .totals { margin-left: auto; margin-top: 20px; width: 320px; }
        .totals div { display: flex; justify-content: space-between; padding: 8px 0; }
        .grand { border-top: 2px solid #172033; font-size: 18px; font-weight: 700; }
    </style>
</head>
<body>
    <div class="top">
        <div>
            <h1>IM • Inventory Management</h1>
            <div class="muted">Billing Invoice</div>
        </div>
        <div>
            <strong>Invoice:</strong> ${escapeHtml(invoice.invoice_id)}<br>
            <strong>Date:</strong> ${escapeHtml(createdAt)}<br>
            <strong>Payment:</strong> ${escapeHtml(invoice.payment_method)}
        </div>
    </div>
    <div class="box">
        <div class="panel">
            <strong>Customer</strong><br>
            ${escapeHtml(invoice.customer_id || 'Walk-in')}<br>
            <span class="muted">${escapeHtml(invoice.customer_address || '')}</span>
        </div>
        <div class="panel">
            <strong>Store</strong><br>
            ${escapeHtml(invoice.store_name || invoice.store_id || 'STORE-001')}
        </div>
    </div>
    <table>
        <thead>
            <tr>
                <th>#</th>
                <th>Product</th>
                <th>Category</th>
                <th>Power</th>
                <th class="num">Qty</th>
                <th class="num">MRP</th>
                <th class="num">Disc</th>
                <th class="num">Tax</th>
                <th class="num">Tax Value</th>
                <th class="num">Line Total</th>
            </tr>
        </thead>
        <tbody>${rows}</tbody>
    </table>
    <div class="totals">
        <div><span>Subtotal</span><strong>Rs.${formatMoney(subtotal)}</strong></div>
        <div><span>Tax</span><strong>Rs.${formatMoney(taxTotal)}</strong></div>
        <div class="grand"><span>Total</span><span>Rs.${formatMoney(invoice.total_amount)}</span></div>
    </div>
</body>
</html>`;
}

module.exports = {
    buildInvoiceHtml,
    getInvoiceDetails,
};
