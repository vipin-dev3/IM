const express = require('express');
const hsnController = require('./hsn.controller');
const hsnLookupController = require('./hsnLookup.controller');

const router = express.Router();

router.get('/', hsnController.getAllHsn);
router.post('/', hsnController.createOrUpdateHsn);
router.get('/lookup', hsnLookupController.lookupHsn);

module.exports = router;
