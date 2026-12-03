const express = require('express');
const storeController = require('./store.controller');

const router = express.Router();

router.post('/', storeController.createStore);
router.get('/', storeController.getStore);
router.put('/', storeController.updateStore);

module.exports = router;
