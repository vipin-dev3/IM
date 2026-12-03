const express = require('express');
const customerController = require('./customer.controller');

const router = express.Router();

router.get('/', customerController.getAllCustomers);
router.post('/', customerController.createCustomer);
router.put('/:id', customerController.updateCustomer);
router.get('/:id/orders', customerController.getCustomerOrders);

module.exports = router;
