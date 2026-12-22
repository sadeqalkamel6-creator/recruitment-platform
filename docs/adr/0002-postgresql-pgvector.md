# ADR-0002: PostgreSQL with pgvector

Status: Accepted

## Context
Semantic matching needs vector similarity. A separate vector database adds a second system to keep consistent.

## Decision
Use PostgreSQL with pgvector (HNSW index, cosine distance) and pg_trgm for fuzzy skill-alias search.

## Consequences
- One database for transactional and vector data.
- Tests must run on PostgreSQL, not SQLite, to match production behavior.
