const pool = require('./pool');

async function addColumnIfMissing(tableName, columnName, columnDefinition) {
    try {
        await pool.query(`ALTER TABLE ${tableName} ADD COLUMN IF NOT EXISTS ${columnName} ${columnDefinition};`);
    } catch (err) {
        console.warn(`Could not ensure ${tableName}.${columnName}:`, err.message);
    }
}

async function dropNotNullIfColumnExists(tableName, columnName) {
    try {
        // Check if column exists before trying to alter it
        const checkSql = `
            SELECT column_name
            FROM information_schema.columns
            WHERE table_name = $1 AND column_name = $2
        `;
        const { rows } = await pool.query(checkSql, [tableName, columnName]);

        if (rows.length > 0) {
            await pool.query(`ALTER TABLE ${tableName} ALTER COLUMN ${columnName} DROP NOT NULL;`);
        }
    } catch (err) {
        // Ignore errors for migration cleanup
    }
}

const initDB = async () => {
    try {
        await pool.query(`
            CREATE TABLE IF NOT EXISTS users (
                id SERIAL PRIMARY KEY,
                full_name VARCHAR(255) NOT NULL DEFAULT '',
                email VARCHAR(255) UNIQUE NOT NULL,
                password_hash VARCHAR(255) NOT NULL,
                email_verified BOOLEAN DEFAULT FALSE,
                verification_token VARCHAR(255),
                verification_sent_at TIMESTAMP,
                role VARCHAR(50) DEFAULT 'owner',
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                store_id INTEGER
            )
        `);
        // Rename is_verified to email_verified if it exists from older versions
        try {
            await pool.query(`ALTER TABLE users RENAME COLUMN is_verified TO email_verified;`);
        } catch (e) { /* column might already be renamed or doesn't exist */ }

        await addColumnIfMissing('users', 'email_verified', 'BOOLEAN DEFAULT FALSE');
        await addColumnIfMissing('users', 'full_name', "VARCHAR(255) NOT NULL DEFAULT ''");
        await addColumnIfMissing('users', 'role', "VARCHAR(50) DEFAULT 'owner'");
        await addColumnIfMissing('users', 'updated_at', 'TIMESTAMP DEFAULT CURRENT_TIMESTAMP');
        await addColumnIfMissing('users', 'verification_token', 'VARCHAR(255)');
        await addColumnIfMissing('users', 'verification_sent_at', 'TIMESTAMP');
        await addColumnIfMissing('users', 'store_id', 'INTEGER');
        try {
            await pool.query('UPDATE users SET email_verified = TRUE WHERE email_verified = FALSE;');
        } catch (e) { /* ignore */ }

        await pool.query(`
            CREATE TABLE IF NOT EXISTS refresh_tokens (
                id SERIAL PRIMARY KEY,
                user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
                token TEXT UNIQUE NOT NULL,
                expires_at TIMESTAMP NOT NULL,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        `);

        await pool.query(`
            CREATE TABLE IF NOT EXISTS stores (
                id SERIAL PRIMARY KEY,
                store_name VARCHAR(255) NOT NULL,
                store_address TEXT NOT NULL,
                gstin VARCHAR(50),
                email VARCHAR(255) NOT NULL,
                contact_number VARCHAR(20) NOT NULL,
                owner_id INTEGER REFERENCES users(id),
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        `);

        await pool.query(`
            CREATE TABLE IF NOT EXISTS products (
                product_code VARCHAR(50) PRIMARY KEY,
                gtin VARCHAR(50),
                product_name VARCHAR(255) NOT NULL,
                brand VARCHAR(100) NOT NULL,
                category_id VARCHAR(100) NOT NULL,
                sub_category_id VARCHAR(100) NOT NULL,
                hsn_code VARCHAR(50) NOT NULL,
                uom VARCHAR(20) NOT NULL,
                material VARCHAR(100),
                color VARCHAR(50) NOT NULL,
                size VARCHAR(50),
                power VARCHAR(50),
                sku VARCHAR(100) NOT NULL,
                cost NUMERIC(10, 2) DEFAULT 0.0,
                mrp NUMERIC(10, 2) DEFAULT 0.0,
                user_id VARCHAR(50) DEFAULT 'ADMIN',
                store_id INTEGER REFERENCES stores(id),
                timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                UNIQUE (store_id, sku)
            )
        `);
        await addColumnIfMissing('products', 'store_id', 'INTEGER REFERENCES stores(id)');

        // FIX: Update existing unique constraint to be multi-tenant
        try {
            await pool.query(`ALTER TABLE products DROP CONSTRAINT IF EXISTS products_sku_key;`);
            await pool.query(`ALTER TABLE products ADD CONSTRAINT products_store_sku_unique UNIQUE (store_id, sku);`);
        } catch (e) {
            // Constraint might already exist or table might be empty
        }

        await pool.query(`
            CREATE TABLE IF NOT EXISTS inventory (
                inventory_id VARCHAR(50) PRIMARY KEY,
                product_code VARCHAR(50) REFERENCES products(product_code) ON DELETE CASCADE,
                quantity INTEGER NOT NULL,
                tray_id VARCHAR(100) NOT NULL,
                location_id VARCHAR(100) NOT NULL,
                user_id VARCHAR(50) DEFAULT 'ADMIN',
                store_id INTEGER REFERENCES stores(id),
                timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        `);
        await addColumnIfMissing('inventory', 'store_id', 'INTEGER REFERENCES stores(id)');

        await pool.query(`
            CREATE TABLE IF NOT EXISTS hsn_master (
                hsnid VARCHAR(50) PRIMARY KEY,
                category VARCHAR(100) NOT NULL,
                product_sub_type VARCHAR(100),
                hsn_code VARCHAR(50) NOT NULL,
                uqc VARCHAR(20) NOT NULL,
                description TEXT,
                gst_rate NUMERIC(5, 2) NOT NULL,
                status VARCHAR(20) DEFAULT 'ACTIVE',
                store_id INTEGER REFERENCES stores(id),
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        `);
        await addColumnIfMissing('hsn_master', 'store_id', 'INTEGER REFERENCES stores(id)');

        await pool.query(`
            CREATE TABLE IF NOT EXISTS sales_header (
                invoice_id VARCHAR(50) PRIMARY KEY,
                store_id INTEGER REFERENCES stores(id),
                customer_id VARCHAR(100),
                customer_address TEXT,
                total_amount NUMERIC(10, 2) NOT NULL,
                payment_method VARCHAR(50) NOT NULL,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        `);
        await addColumnIfMissing('sales_header', 'store_id', 'INTEGER REFERENCES stores(id)');
        await addColumnIfMissing('sales_header', 'customer_id', 'VARCHAR(100)');
        await addColumnIfMissing('sales_header', 'customer_address', 'TEXT');
        await addColumnIfMissing('sales_header', 'total_amount', 'NUMERIC(10, 2) DEFAULT 0.0');
        await addColumnIfMissing('sales_header', 'payment_method', `VARCHAR(50) DEFAULT 'CASH'`);
        await addColumnIfMissing('sales_header', 'created_at', 'TIMESTAMP DEFAULT CURRENT_TIMESTAMP');

        await pool.query(`
            CREATE TABLE IF NOT EXISTS sales_line_items (
                line_id SERIAL PRIMARY KEY,
                invoice_id VARCHAR(50) REFERENCES sales_header(invoice_id) ON DELETE CASCADE,
                sku VARCHAR(100) NOT NULL,
                product_code VARCHAR(50) NOT NULL,
                category VARCHAR(100),
                sub_category VARCHAR(100),
                power VARCHAR(50),
                qty INTEGER NOT NULL,
                mrp NUMERIC(10, 2) NOT NULL,
                discount NUMERIC(10, 2) DEFAULT 0.0,
                applied_vat_rate NUMERIC(5, 2) NOT NULL,
                tax_value NUMERIC(10, 2) NOT NULL,
                sales_value NUMERIC(10, 2) NOT NULL
            )
        `);

        await addColumnIfMissing('sales_line_items', 'line_id', 'INTEGER');
        await addColumnIfMissing('sales_line_items', 'line_item_id', 'INTEGER');
        await addColumnIfMissing('sales_line_items', 'sku', 'VARCHAR(100)');
        await addColumnIfMissing('sales_line_items', 'product_code', 'VARCHAR(50)');
        await addColumnIfMissing('sales_line_items', 'category', 'VARCHAR(100)');
        await addColumnIfMissing('sales_line_items', 'sub_category', 'VARCHAR(100)');
        await addColumnIfMissing('sales_line_items', 'power', 'VARCHAR(50)');
        await addColumnIfMissing('sales_line_items', 'qty', 'INTEGER');
        await addColumnIfMissing('sales_line_items', 'mrp', 'NUMERIC(10, 2)');
        await addColumnIfMissing('sales_line_items', 'discount', 'NUMERIC(10, 2) DEFAULT 0.0');
        await addColumnIfMissing('sales_line_items', 'applied_vat_rate', 'NUMERIC(5, 2)');
        await addColumnIfMissing('sales_line_items', 'tax_value', 'NUMERIC(10, 2)');
        await addColumnIfMissing('sales_line_items', 'sales_value', 'NUMERIC(10, 2)');
        await dropNotNullIfColumnExists('sales_line_items', 'product_id');
        await dropNotNullIfColumnExists('sales_line_items', 'price');
        await dropNotNullIfColumnExists('sales_line_items', 'discount_percent');
        await dropNotNullIfColumnExists('sales_line_items', 'tax_amount');

        console.log('PostgreSQL Connected and Tables Verified.');
    } catch (err) {
        console.error('Database Initialization Error:', err);
        throw err;
    }
};

module.exports = {
    initDB,
};
