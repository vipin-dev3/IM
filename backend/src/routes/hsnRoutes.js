const express = require('express');
const hsnController = require('../controllers/hsnController');
const hsnLookupController = require('../controllers/hsnLookupController');

const router = express.Router();

router.get('/', hsnController.getAllHsn);
router.post('/', hsnController.createOrUpdateHsn);
router.get('/lookup', hsnLookupController.lookupHsn);

module.exports = router;
