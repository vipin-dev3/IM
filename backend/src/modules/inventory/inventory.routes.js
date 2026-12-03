const express = require('express');
const inventoryController = require('./inventory.controller');

const router = express.Router();

router.post('/', inventoryController.allocateInventory);

module.exports = router;
