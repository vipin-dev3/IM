const express = require('express');
const inventoryController = require('../controllers/inventoryController');

const router = express.Router();

router.post('/', inventoryController.allocateInventory);

module.exports = router;
