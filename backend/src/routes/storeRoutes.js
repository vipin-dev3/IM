const express = require('express');
const storeController = require('../controllers/storeController');

const router = express.Router();

router.post('/', storeController.createStore);
router.get('/', storeController.getStore);
router.put('/', storeController.updateStore);

module.exports = router;
