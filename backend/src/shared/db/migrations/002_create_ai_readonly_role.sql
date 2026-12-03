-- Creates a dedicated Postgres role for the AI Business Intelligence
-- feature, granted SELECT-only on the tables it needs.

DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'ai_readonly_user') THEN
        CREATE ROLE ai_readonly_user LOGIN PASSWORD 'change_this_password';
    END IF;
END
$$;

GRANT CONNECT ON DATABASE catalog_db TO ai_readonly_user;
GRANT USAGE ON SCHEMA public TO ai_readonly_user;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO ai_readonly_user;

ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO ai_readonly_user;

REVOKE INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER ON ALL TABLES IN SCHEMA public FROM ai_readonly_user;
