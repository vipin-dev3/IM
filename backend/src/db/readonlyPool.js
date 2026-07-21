const { Pool } = require('pg');
const config = require('../config');

// Dedicated connection for executing AI-generated SQL. Uses a
// separate Postgres role (see migrations/002_create_ai_readonly_role.sql)
// that only has SELECT privileges -- this is the database-level
// enforcement layer, on top of (not instead of) the app-level
// validateSQL() check in middleware/sqlValidator.js.
//
// Falls back to the main pool with a loud warning if the read-only
// credentials aren't configured yet, so the feature still works
// during initial setup -- but you should configure AI_DB_USER /
// AI_DB_PASSWORD before a real demo.
const hasReadonlyCreds = process.env.AI_DB_USER && process.env.AI_DB_PASSWORD;

let readonlyPool;

if (hasReadonlyCreds) {
    readonlyPool = new Pool({
        ...config.database,
        user: process.env.AI_DB_USER,
        password: process.env.AI_DB_PASSWORD,
    });
    console.log('🔒 AI query engine connected via dedicated read-only database role.');
} else {
    readonlyPool = require('./pool');
    console.warn(
        '⚠️  AI_DB_USER/AI_DB_PASSWORD not set -- AI queries are running through the main database connection, ' +
        'not a SELECT-only role. Run migrations/002_create_ai_readonly_role.sql and set those env vars before a real demo.'
    );
}

module.exports = readonlyPool;
