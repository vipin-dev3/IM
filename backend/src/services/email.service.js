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
