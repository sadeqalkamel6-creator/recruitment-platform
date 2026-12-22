# ADR-0004: Provider-agnostic AI layer

Status: Accepted

## Context
OpenAI is the first provider, but the platform must be able to switch providers without a rewrite.

## Decision
Define EmbeddingProvider and StructuredExtractor interfaces. OpenAiProvider is the first implementation. Prompts are versioned, outputs are validated against JSON schemas, and every call is logged with tokens and cost.

## Consequences
- Provider changes touch one adapter.
- Prompt and schema versions are stored with every result for auditability.
