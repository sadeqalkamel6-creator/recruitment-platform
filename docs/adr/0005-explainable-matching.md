# ADR-0005: Explainable, deterministic matching score

Status: Accepted

## Context
Employers and candidates must understand why a score was given. A language model must not produce the score directly.

## Decision
The score is a weighted sum of six components (skills 35, experience 20, specialization 10, education 10, languages 5, semantic similarity 20). The explanation is generated from templates using the stored component values. Initial weights are engineering assumptions and must be calibrated against a labeled golden dataset before being presented as validated.

## Consequences
- Scores are reproducible and auditable.
- Weights are not yet validated; the UI must label scores as assistive until calibration.
