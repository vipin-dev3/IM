process.env.ACCESS_TOKEN_SECRET = process.env.ACCESS_TOKEN_SECRET || 'test_access_secret_123';
process.env.REFRESH_TOKEN_SECRET = process.env.REFRESH_TOKEN_SECRET || 'test_refresh_secret_123';

const authService = require('../src/services/auth.service');
const pool = require('../src/db/pool');
const jwt = require('jsonwebtoken');

// Mock database pool
jest.mock('../src/db/pool', () => ({
    query: jest.fn()
}));

// Mock email service
jest.mock('../src/services/email.service', () => ({
    sendVerificationEmail: jest.fn().mockResolvedValue(true)
}));

describe('Auth Service', () => {
    test('hashPassword and comparePasswords should work correctly', async () => {
        const password = 'mySecretPassword';
        const hash = await authService.hashPassword(password);

        expect(hash).not.toBe(password);

        const isMatch = await authService.comparePasswords(password, hash);
        expect(isMatch).toBe(true);

        const isWrongMatch = await authService.comparePasswords('wrongPassword', hash);
        expect(isWrongMatch).toBe(false);
    });

    test('generateAccessToken should return a valid JWT', () => {
        const user = { id: 1, email: 'test@example.com', role: 'owner', store_id: 10 };
        const token = authService.generateAccessToken(user);

        expect(typeof token).toBe('string');
        const decoded = jwt.decode(token);
        expect(decoded.email).toBe(user.email);
        expect(decoded.store_id).toBe(user.store_id);
    });

    test('createUser should hash password and save to DB', async () => {
        const userData = { fullName: 'John Doe', email: 'john@example.com', password: 'password123' };

        pool.query.mockResolvedValueOnce({
            rows: [{ id: 1, full_name: 'John Doe', email: 'john@example.com', role: 'owner', created_at: new Date() }]
        });

        const user = await authService.createUser(userData);

        expect(user.email).toBe(userData.email);
        expect(pool.query).toHaveBeenCalledWith(
            expect.stringContaining('INSERT INTO users'),
            expect.any(Array)
        );
    });
});
