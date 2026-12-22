# ADR-0001: Modular Monolith on Laravel

Status: Accepted

## Context
A MVP with 12 critical scenarios, a small team, and a need to ship fast. Microservices add operational cost without a measured need.

## Decision
Build one deployable Laravel application organized into bounded modules (Candidates, Companies, Jobs, Applications, Matching, AI, Messaging, Notifications, Admin, Audit, Privacy). Modules communicate through events and service interfaces only.

## Consequences
- Simple deployment and transactions.
- Module boundaries must be enforced by convention and tests.
- Services can be extracted later if a measured bottleneck appears (e.g., CV parsing).
