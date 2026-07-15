const express = require('express');
const aiController = require('../controllers/aiController');
const { authenticateToken } = require('../middleware/auth');

const router = express.Router();

// Natural Language BI Query
router.post('/query', authenticateToken, aiController.handleNaturalLanguageQuery);

module.exports = router;
