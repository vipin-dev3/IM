const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const crypto = require('crypto');

const config = require('../config');
const pool = require('../db/pool');
const emailService = require('../services/email.service');

const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const passwordRegex = /^(?=.*\d).{8,}$/;

function generateAccessToken(user) {
    return jwt.sign(
        { userId: user.id, email: user.email, store_id: user.store_id, role: user.role || 'owner' },
        config.jwtSecret,
        { expiresIn: '15m' }
    );
}

async function generateRefreshToken(user) {
    const token = crypto.randomBytes(64).toString('hex');
    const expiresAt = new Date();
    expiresAt.setDate(expiresAt.getDate() + 7); // 7 days

    await pool.query(
        'INSERT INTO refresh_tokens (user_id, token, expires_at) VALUES ($1, $2, $3)',
        [user.id, token, expiresAt]
    );
    return token;
}

exports.refreshToken = async (req, res) => {
    const { refreshToken } = req.body;
    if (!refreshToken) return res.status(401).json({ error: 'Refresh token is required' });

    try {
        const result = await pool.query(
            'SELECT r.*, u.email, u.store_id, u.role FROM refresh_tokens r JOIN users u ON r.user_id = u.id WHERE r.token = $1 AND r.expires_at > CURRENT_TIMESTAMP',
            [refreshToken]
        );

        if (result.rows.length === 0) {
            return res.status(403).json({ error: 'Invalid or expired refresh token' });
        }

        const row = result.rows[0];
        const user = { id: row.user_id, email: row.email, store_id: row.store_id, role: row.role };
        const accessToken = generateAccessToken(user);

        res.json({ accessToken });
    } catch (err) {
        console.error('Refresh token error:', err);
        res.status(500).json({ error: 'We encountered an unexpected error. Please try again later.' });
    }
};

exports.signUp = async (req, res) => {
    const email = String(req.body.email || '').trim().toLowerCase();
    const { password, fullName } = req.body;

    if (!emailRegex.test(email)) {
        return res.status(400).json({ error: 'Please enter a valid email address.' });
    }
    if (!passwordRegex.test(String(password || ''))) {
        return res.status(400).json({ error: 'Password must be at least 8 characters and include 1 number.' });
    }

    try {
        const hashedPassword = await bcrypt.hash(password, 10);

        const result = await pool.query(
            `INSERT INTO users (full_name, email, password_hash, email_verified)
             VALUES ($1, $2, $3, TRUE)
             RETURNING id, full_name, email, email_verified, store_id, role`,
            [fullName || '', email, hashedPassword]
        );

        const user = result.rows[0];
        const accessToken = generateAccessToken(user);
        const refreshToken = await generateRefreshToken(user);

        res.status(201).json({
            message: 'Registration successful.',
            token: accessToken,
            accessToken,
            refreshToken,
            user: {
                id: user.id,
                email: user.email,
                email_verified: true,
                store_id: user.store_id,
                role: user.role
            }
        });
    } catch (err) {
        if (err.code === '23505') return res.status(400).json({ error: 'An account with this email address is already registered.' });
        console.error('Signup error:', err);
        res.status(500).json({ error: 'We encountered an unexpected error. Please try again later.' });
    }
};

exports.verifyEmail = async (req, res) => {
    const { token } = req.params;

    if (!token) {
        return res.status(400).json({ error: 'Verification token is required.' });
    }

    try {
        const result = await pool.query(
            'UPDATE users SET email_verified = TRUE, verification_token = NULL WHERE verification_token = $1 RETURNING id, email',
            [token]
        );

        if (result.rows.length === 0) {
            return res.status(400).json({ error: 'Invalid or expired verification token.' });
        }

        res.json({ message: 'Email verified successfully. You can now log in.' });
    } catch (err) {
        console.error('Verification error:', err);
        res.status(500).json({ error: 'We encountered an unexpected error. Please try again later.' });
    }
};

exports.login = async (req, res) => {
    const email = String(req.body.email || '').trim().toLowerCase();
    const { password } = req.body;

    if (!email || !password) {
        return res.status(400).json({ error: 'Email and password are required.' });
    }

    try {
        const result = await pool.query('SELECT * FROM users WHERE email = $1', [email]);
        if (result.rows.length === 0) return res.status(401).json({ error: 'The email or password you entered is incorrect.' });

        const user = result.rows[0];
        const match = await bcrypt.compare(password, user.password_hash);

        if (!match) return res.status(401).json({ error: 'The email or password you entered is incorrect.' });

        // Direct login: Auto-verify if not already verified
        if (!user.email_verified) {
            await pool.query('UPDATE users SET email_verified = TRUE WHERE id = $1', [user.id]);
            user.email_verified = true;
        }

        const accessToken = generateAccessToken(user);
        const refreshToken = await generateRefreshToken(user);

        res.json({
            token: accessToken, // Kept for backward compatibility
            accessToken,
            refreshToken,
            user: {
                id: user.id,
                email: user.email,
                email_verified: user.email_verified,
                store_id: user.store_id
            },
            message: 'Login successful',
        });
    } catch (err) {
        console.error('Login error:', err);
        res.status(500).json({ error: 'We encountered an unexpected error. Please try again later.' });
    }
};
