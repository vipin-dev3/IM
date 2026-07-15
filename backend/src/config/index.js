const config = {
    port: process.env.PORT || 3000,
    jwtSecret: process.env.JWT_SECRET || 'your_super_secret_key_change_in_production',
    database: {
        user: process.env.PGUSER || 'postgres',
        host: process.env.PGHOST || 'localhost',
        database: process.env.PGDATABASE || 'catalog_db',
        password: process.env.PGPASSWORD || 'team@7',
        port: Number(process.env.PGPORT || 5432),
    },
<<<<<<< HEAD
    // Base URL used to build the verification link sent in the email.
    // On a phone/emulator this must be your machine's LAN IP, not localhost.
    appBaseUrl: process.env.APP_BASE_URL || `http://localhost:${process.env.PORT || 3000}`,
    email: {
        // Set these in a .env file - never commit real credentials.
        host: process.env.EMAIL_HOST || 'smtp.gmail.com',
        port: Number(process.env.EMAIL_PORT || 465),
        secure: process.env.EMAIL_SECURE ? process.env.EMAIL_SECURE === 'true' : true,
        user: process.env.EMAIL_USER || '',
        pass: process.env.EMAIL_PASS || '',
        from: process.env.EMAIL_FROM || process.env.EMAIL_USER || '',
    },
=======
>>>>>>> 93a117a63753b89fb90509ced88980623f3359e2
};

module.exports = config;
