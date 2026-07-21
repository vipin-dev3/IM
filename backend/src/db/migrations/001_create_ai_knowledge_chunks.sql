-- RAG knowledge base for the AI Business Intelligence feature.
-- Stores schema descriptions, business glossary terms, and example
-- NL -> SQL pairs as embedded text chunks, tagged by which user role
-- is allowed to retrieve them (this is the actual access-control
-- guardrail: a Store Manager's queries never even retrieve chunks
-- describing restricted data).
--
-- Embeddings are stored as JSONB float arrays rather than a pgvector
-- column, so this works on any standard Postgres install with no
-- extra extensions to install.

CREATE TABLE IF NOT EXISTS ai_knowledge_chunks (
    id SERIAL PRIMARY KEY,
    content TEXT NOT NULL,
    embedding JSONB NOT NULL,
    role_scope VARCHAR(50) NOT NULL DEFAULT 'owner',
    category VARCHAR(50),
    created_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_ai_knowledge_role_scope ON ai_knowledge_chunks(role_scope);
