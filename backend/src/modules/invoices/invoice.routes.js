const express = require('express');
const invoiceController = require('./invoice.controller');

const router = express.Router();

router.get('/', invoiceController.getAllInvoices);
router.get('/:invoiceId', invoiceController.getInvoiceById);
router.get('/:invoiceId/download', invoiceController.downloadInvoice);
router.get('/:invoiceId/pdf', invoiceController.downloadInvoicePdf);

module.exports = router;
