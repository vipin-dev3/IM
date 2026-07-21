const jwt = require('jsonwebtoken');
const config = require('../config');
const pool = require('../db/pool');

const authenticateToken = async (req, res, next) => {
    const authHeader = req.headers.authorization;
    const token = authHeader && authHeader.split(' ')[1];

    if (!token) return res.status(401).json({ error: 'Access Denied. No token provided.' });

    try {
        const decoded = jwt.verify(token, config.jwtSecret);

        // Data is now carried directly in the token for performance
        req.user = { ...decoded, authProvider: 'jwt' };
        return next();
    } catch (error) {
        console.error('Auth middleware error:', error);
        return res.status(403).json({ error: 'Invalid or expired token.' });
    }
};

module.exports = {
    authenticateToken,
};
