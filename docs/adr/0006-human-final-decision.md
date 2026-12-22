# ADR-0006: Humans make final hiring decisions

Status: Accepted

## Context
Automated screening in hiring carries legal and fairness risk.

## Decision
The AI ranks and explains but never rejects a candidate automatically or changes an application status. Status changes are recorded with the actor's identity and a reason code. Protected attributes are excluded from inputs, and graduation year is excluded from scoring.

## Consequences
- Slightly slower workflow for employers, accepted in exchange for accountability.
