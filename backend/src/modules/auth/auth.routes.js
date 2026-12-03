const express = require('express');
const authController = require('./auth.controller');
const { authLimiter } = require('../../shared/middleware/rateLimiters');

const router = express.Router();

router.post('/signup', authLimiter, authController.signUp);
router.get('/verify/:token', authController.verifyEmail);
router.post('/login', authLimiter, authController.login);
router.post('/refresh', authController.refreshToken);

module.exports = router;
