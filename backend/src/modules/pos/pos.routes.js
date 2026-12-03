const express = require('express');
const posController = require('./pos.controller');

const router = express.Router();

router.get('/scan/:code', posController.scanProduct);
router.post('/checkout', posController.checkout);

module.exports = router;
