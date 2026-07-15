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
};

module.exports = config;
