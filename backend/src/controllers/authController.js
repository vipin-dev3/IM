const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const crypto = require('crypto');

const config = require('../config');
const pool = require('../db/pool');

const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const passwordRegex = /^(?=.*\d).{8,}$/;

function createToken(user) {
    return jwt.sign(
        { userId: user.id, email: user.email, store_id: user.store_id },
        config.jwtSecret,
        { expiresIn: '7d' }
    );
}

exports.signUp = async (req, res) => {
    const email = String(req.body.email || '').trim().toLowerCase();
    const { password } = req.body;

    if (!emailRegex.test(email)) {
        return res.status(400).json({ error: 'Please enter a valid email address.' });
    }
    if (!passwordRegex.test(String(password || ''))) {
        return res.status(400).json({ error: 'Password must be at least 8 characters and include 1 number.' });
    }

    try {
        const hashedPassword = await bcrypt.hash(password, 10);
        const verificationToken = crypto.randomBytes(32).toString('hex');

        const result = await pool.query(
            `INSERT INTO users (email, password_hash, is_verified, verification_token, verification_sent_at)
             VALUES ($1, $2, FALSE, $3, CURRENT_TIMESTAMP)
             RETURNING id, email, is_verified`,
            [email, hashedPassword, verificationToken]
        );

        const user = result.rows[0];

        // LOG TOKEN FOR DEMO
        console.log(`\n=================================================`);
        console.log(`[VERIFICATION EMAIL SENT]`);
        console.log(`To: ${email}`);
        console.log(`Verify Link: http://10.117.101.218:3000/api/auth/verify/${verificationToken}`);
        console.log(`=================================================\n`);

        res.status(201).json({
            message: 'Registration successful. Please check your email to verify your account.',
            user: { id: user.id, email: user.email, is_verified: user.is_verified }
        });
    } catch (err) {
        if (err.code === '23505') return res.status(400).json({ error: 'Email already exists' });
        console.error('Signup error:', err);
        res.status(500).json({ error: 'Database error' });
    }
};

exports.verifyEmail = async (req, res) => {
    const { token } = req.params;

    if (!token) {
        return res.status(400).json({ error: 'Verification token is required.' });
    }

    try {
        const result = await pool.query(
            'UPDATE users SET is_verified = TRUE, verification_token = NULL WHERE verification_token = $1 RETURNING id, email',
            [token]
        );

        if (result.rows.length === 0) {
            return res.status(400).json({ error: 'Invalid or expired verification token.' });
        }

        res.json({ message: 'Email verified successfully. You can now log in.' });
    } catch (err) {
        console.error('Verification error:', err);
        res.status(500).json({ error: 'Server error' });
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
        if (result.rows.length === 0) return res.status(401).json({ error: 'Invalid credentials' });

        const user = result.rows[0];
        const match = await bcrypt.compare(password, user.password_hash);

        if (!match) return res.status(401).json({ error: 'Invalid credentials' });

        if (!user.is_verified) {
            return res.status(403).json({ error: 'Please verify your email before logging in.' });
        }

        const token = createToken(user);
        res.json({
            token,
            user: {
                id: user.id,
                email: user.email,
                is_verified: user.is_verified,
                store_id: user.store_id
            },
            message: 'Login successful',
        });
    } catch (err) {
        console.error('Login error:', err);
        res.status(500).json({ error: 'Server error' });
    }
};
