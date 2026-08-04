const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const pool = require('../db/pool');
const AppError = require('../utils/errors');
const emailService = require('./email.service');

const ACCESS_TOKEN_SECRET = process.env.ACCESS_TOKEN_SECRET;
const REFRESH_TOKEN_SECRET = process.env.REFRESH_TOKEN_SECRET;

if (!ACCESS_TOKEN_SECRET || !REFRESH_TOKEN_SECRET) {
    console.error('CRITICAL: JWT secrets not set in environment variables!');
}

const ACCESS_TOKEN_EXPIRY = '15m';
const REFRESH_TOKEN_EXPIRY = '7d';

class AuthService {
    async hashPassword(password) {
        const salt = await bcrypt.genSalt(10);
        return await bcrypt.hash(password, salt);
    }

    async comparePasswords(password, hash) {
        return await bcrypt.compare(password, hash);
    }

    generateAccessToken(user) {
        return jwt.sign(
            { id: user.id, email: user.email, role: user.role, store_id: user.store_id },
            ACCESS_TOKEN_SECRET,
            { expiresIn: ACCESS_TOKEN_EXPIRY }
        );
    }

    generateRefreshToken(user) {
        return jwt.sign(
            { id: user.id },
            REFRESH_TOKEN_SECRET,
            { expiresIn: REFRESH_TOKEN_EXPIRY }
        );
    }

    async saveRefreshToken(userId, token) {
        const expiresAt = new Date();
        expiresAt.setDate(expiresAt.getDate() + 7); // 7 days

        await pool.query(
            'INSERT INTO refresh_tokens (user_id, token, expires_at) VALUES ($1, $2, $3)',
            [userId, token, expiresAt]
        );
    }

    async verifyRefreshToken(token) {
        try {
            const decoded = jwt.verify(token, REFRESH_TOKEN_SECRET);
            const { rows } = await pool.query(
                'SELECT * FROM refresh_tokens WHERE token = $1 AND user_id = $2 AND expires_at > NOW()',
                [token, decoded.id]
            );

            if (rows.length === 0) return null;
            return decoded;
        } catch (err) {
            return null;
        }
    }

    async deleteRefreshToken(token) {
        await pool.query('DELETE FROM refresh_tokens WHERE token = $1', [token]);
    }

    async findUserByEmail(email) {
        const { rows } = await pool.query('SELECT * FROM users WHERE email = $1', [email]);
        return rows[0];
    }

    async createUser({ fullName, email, password }) {
        const passwordHash = await this.hashPassword(password);
        const verificationToken = jwt.sign({ email }, ACCESS_TOKEN_SECRET, { expiresIn: '24h' });

        const { rows } = await pool.query(
            'INSERT INTO users (full_name, email, password_hash, verification_token, verification_sent_at) VALUES ($1, $2, $3, $4, NOW()) RETURNING id, full_name, email, role, created_at',
            [fullName, email, passwordHash, verificationToken]
        );

        // Send Real Email
        await emailService.sendVerificationEmail(email, verificationToken);

        return rows[0];
    }

    async verifyEmail(token) {
        try {
            const decoded = jwt.verify(token, ACCESS_TOKEN_SECRET);
            const { rows } = await pool.query(
                'UPDATE users SET email_verified = TRUE, verification_token = NULL WHERE email = $1 AND verification_token = $2 RETURNING id',
                [decoded.email, token]
            );
            return rows.length > 0;
        } catch (err) {
            return false;
        }
    }
}

module.exports = new AuthService();
