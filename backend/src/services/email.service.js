const nodemailer = require('nodemailer');

class EmailService {
    constructor() {
        const hasSmtpConfig = process.env.BREVO_SMTP_LOGIN && process.env.BREVO_SMTP_KEY;

        if (hasSmtpConfig) {
            this.transporter = nodemailer.createTransport({
                host: 'smtp-relay.brevo.com',
                port: 587,
                secure: false, // STARTTLS on port 587
                auth: {
                    user: process.env.BREVO_SMTP_LOGIN,
                    pass: process.env.BREVO_SMTP_KEY,
                },
                tls: {
                    // Some networks (college/office wifi, antivirus, VPNs) intercept
                    // TLS with their own certificate, which Node doesn't trust by
                    // default. This only relaxes verification for this one mail
                    // connection -- acceptable for a demo/student project.
                    rejectUnauthorized: false,
                },
            });
            console.log('📧 Email Service initialized with Brevo SMTP relay (real emails will be sent).');
        } else {
            this.transporter = null;
            console.log('🚀 Email Service initialized in Local Console Mode (BREVO_SMTP_LOGIN/BREVO_SMTP_KEY missing).');
        }
    }

    async sendVerificationEmail(email, token) {
        const baseUrl = process.env.APP_BASE_URL || 'http://localhost:3000';
        const verificationLink = `${baseUrl}/api/auth/verify/${token}`;

        if (!this.transporter) {
            console.log('\n' + '='.repeat(60));
            console.log('📧 VERIFICATION EMAIL (LOCAL CONSOLE MODE)');
            console.log(`TO: ${email}`);
            console.log(`SUBJECT: Verify Your Email - IMA ERP`);
            console.log(`LINK: ${verificationLink}`);
            console.log('='.repeat(60) + '\n');
            return true;
        }

        try {
            await this.transporter.sendMail({
                from: process.env.EMAIL_FROM || process.env.BREVO_SMTP_LOGIN,
                to: email,
                subject: 'Verify Your Email - IMA ERP',
                html: `
                    <p>Hi,</p>
                    <p>Please verify your email by clicking the link below:</p>
                    <p><a href="${verificationLink}">${verificationLink}</a></p>
                    <p>If you didn't request this, you can ignore this email.</p>
                `,
            });
            console.log(`📧 Verification email sent to ${email} via Brevo SMTP`);
            return true;
        } catch (err) {
            console.error('❌ Failed to send verification email:', err.message);
            console.log(`LINK (fallback): ${verificationLink}`);
            return false;
        }
    }
}

module.exports = new EmailService();