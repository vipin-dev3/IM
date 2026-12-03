const express = require('express');
const analyticsController = require('./analytics.controller');

const router = express.Router();

router.get('/audit-logs', analyticsController.getAuditLogs);
router.get('/gst-summary', analyticsController.getGstSummary);

module.exports = router;
