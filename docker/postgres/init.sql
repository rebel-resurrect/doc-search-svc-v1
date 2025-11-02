-- Initialize PostgreSQL databases for Document Search Service
-- This script runs on first container startup

-- Create test database
CREATE DATABASE doc_search_svc_v1_test;

-- Grant privileges
GRANT ALL PRIVILEGES ON DATABASE doc_search_svc_v1_development TO postgres;
GRANT ALL PRIVILEGES ON DATABASE doc_search_svc_v1_test TO postgres;

-- Extensions that might be useful for full-text search
-- These will be added to databases when needed
-- \c doc_search_svc_v1_development;
-- CREATE EXTENSION IF NOT EXISTS pg_trgm;
-- CREATE EXTENSION IF NOT EXISTS btree_gin;
