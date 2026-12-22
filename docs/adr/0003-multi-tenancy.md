# ADR-0003: Multi-tenancy by company_id

Status: Accepted

## Context
The platform is a SaaS where many companies share one system and must never see each other's data.

## Decision
Shared tables with a company_id column. Isolation is enforced in three layers: a global scope on tenant models, policies on every action, and mandatory cross-tenant tests for every company-scoped endpoint. Row Level Security is evaluated in Phase 11 as an extra layer.

## Consequences
- Lowest operational cost.
- A missing scope is a critical bug, so cross-tenant tests are mandatory.
