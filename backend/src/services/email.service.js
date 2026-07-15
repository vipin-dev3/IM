<<<<<<< HEAD
const nodemailer = require('nodemailer');
const config = require('../config');

class EmailService {
    constructor() {
        const { host, port, secure, user, pass } = config.email;

        // If no credentials are configured, fall back to console logging
        // so the app still runs during initial setup / testing.
        this.isConfigured = Boolean(user && pass);

        if (this.isConfigured) {
            this.transporter = nodemailer.createTransport({
                host,
                port,
                secure, // true for port 465, false for 587
                auth: { user, pass },
                tls: {
                    // Some networks/antivirus software intercept TLS with a
                    // self-signed cert. This allows the connection through.
                    rejectUnauthorized: false,
                },
            });
            console.log(`Email Service initialized (SMTP: ${host}:${port}) — sending real emails.`);
        } else {
            console.log('Email Service running in LOCAL CONSOLE MODE (no EMAIL_USER/EMAIL_PASS set in .env).');
        }
    }

    async sendVerificationEmail(email, token) {
        const verificationLink = `${config.appBaseUrl}/api/auth/verify/${token}`;

        if (!this.isConfigured) {
            console.log('\n' + '='.repeat(60));
            console.log('EMAIL (LOCAL CONSOLE MODE - set EMAIL_USER/EMAIL_PASS to send real emails)');
            console.log(`TO: ${email}`);
            console.log(`SUBJECT: Verify Your Email - IMA ERP`);
            console.log(`LINK: ${verificationLink}`);
            console.log('='.repeat(60) + '\n');
            return true;
        }

        try {
            await this.transporter.sendMail({
                from: `"IMA ERP" <${config.email.from}>`,
                to: email,
                subject: 'Verify Your Email - IMA ERP',
                html: `
                    <div style="font-family: Arial, sans-serif; max-width: 480px; margin: auto;">
                        <h2>Welcome to IMA ERP</h2>
                        <p>Thanks for signing up. Please verify your email address to activate your account.</p>
                        <p style="margin: 24px 0;">
                            <a href="${verificationLink}"
                               style="background:#1a56db;color:#fff;padding:12px 20px;border-radius:6px;text-decoration:none;">
                                Verify Email
                            </a>
                        </p>
                        <p>Or copy and paste this link into your browser:</p>
                        <p style="word-break: break-all;">${verificationLink}</p>
                        <p style="color:#888;font-size:12px;">If you didn't request this, you can ignore this email.</p>
                    </div>
                `,
            });
            console.log(`Verification email sent to ${email}`);
            return true;
        } catch (err) {
            console.error('Failed to send verification email:', err.message);
            throw err;
        }
    }
}

module.exports = new EmailService();
=======
class EmailService {
    constructor() {
        console.log('🚀 Email Service initialized in Local Console Mode.');
    }

    async sendVerificationEmail(email, token) {
        // In local development, we point to localhost.
        const verificationLink = `http://localhost:3000/api/v1/auth/verify-email?token=${token}`;

        console.log('\n' + '='.repeat(60));
        console.log('📧 VERIFICATION EMAIL (LOCAL CONSOLE MODE)');
        console.log(`TO: ${email}`);
        console.log(`SUBJECT: Verify Your Email - IMA ERP`);
        console.log(`LINK: ${verificationLink}`);
        console.log('='.repeat(60) + '\n');

        // No external API calls are made here.
        return true;
    }
}

module.exports = new EmailService();
>>>>>>> 93a117a63753b89fb90509ced88980623f3359e2
