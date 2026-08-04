const config = {
    port: process.env.PORT || 3000,
    jwtSecret: process.env.JWT_SECRET || 'CHANGE_THIS_SECRET_IN_PRODUCTION',
    database: {
        user: process.env.PGUSER || 'postgres',
        host: process.env.PGHOST || 'localhost',
        database: process.env.PGDATABASE || 'catalog_db',
        password: process.env.PGPASSWORD || 'CHANGE_THIS_PASSWORD',
        port: Number(process.env.PGPORT || 5432),
    },
};

module.exports = config;
