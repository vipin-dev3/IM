const express = require('express');
const aiController = require('./ai.controller');
const { authenticateToken } = require('../../shared/middleware/auth');

const router = express.Router();

router.post('/query', authenticateToken, aiController.handleNaturalLanguageQuery);
router.post('/suggest-product', authenticateToken, aiController.handleProductSuggestion);

module.exports = router;
