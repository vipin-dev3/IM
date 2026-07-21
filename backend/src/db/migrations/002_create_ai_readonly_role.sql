-- Creates a dedicated Postgres role for the AI Business Intelligence
-- feature, granted SELECT-only on the tables it needs. Even if the
-- app-level SQL validator or the LLM itself were somehow bypassed,
-- this role physically cannot INSERT, UPDATE, DELETE, or run DDL.
--
-- Run this once, connected as a superuser (e.g. postgres), against
-- your catalog_db database.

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

-- Ensure any tables created later are also readable (but never writable)
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO ai_readonly_user;

-- Explicitly confirm no write privileges exist (this is the default,
-- but stated here for clarity/audit purposes)
REVOKE INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER ON ALL TABLES IN SCHEMA public FROM ai_readonly_user;
