const express = require('express');
const supplierController = require('./supplier.controller');

const router = express.Router();

router.get('/', supplierController.getAllSuppliers);
router.post('/', supplierController.createSupplier);
router.put('/:id', supplierController.updateSupplier);
router.delete('/:id', supplierController.deleteSupplier);

router.get('/purchase-orders', supplierController.getPurchaseOrders);
router.post('/purchase-orders', supplierController.createPurchaseOrder);
router.post('/purchase-orders/:poId/receive', supplierController.receivePurchaseOrder);

module.exports = router;
