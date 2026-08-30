# FINOVA — Problem and Solution Statement

## Problem

Consumer-loan platforms on IBM i — written in RPG, SQLRPGLE, CL, and DDS — still process a large share of retail lending worldwide. These systems are mission-critical, decades old, and sparsely documented. The pool of engineers who understand both IBM i internals and financial-domain behavior is shrinking every year.

Three pain points cost institutions real money. First, onboarding a new IBM i developer to a live loan platform takes 6 to 12 months, because no structured documentation exists and tribal knowledge is the only transfer mechanism. Second, code reviews and modernization efforts stall because no one can produce a trustworthy, evidence-based explanation of what a program does, what data it touches, and what will break if it changes. Third, migration scoping under-counts effort because teams cannot systematically identify unparameterized SQL, `*DFTACTGRP` dependencies, or legacy `MOVE` and indicator patterns before committing to a fixed-price project.

## Solution: FINOVA

FINOVA is a workspace-level IBM Bob 2.0 configuration that turns Bob into a specialized IBM i financial-platform analyst. It combines three components: a custom mode (`IBM i Legacy Analyst`) that establishes the role and analysis discipline for every task in the workspace; 30 project rules covering IBM i engineering conventions and financial-domain guardrails; and three reusable skills — `explain-rpg`, `diagram-flow`, and `modernize-check` — each with a structured workflow and an output template.

Applied to this repository's synthetic loan platform, FINOVA produced: per-program documentation for all 7 primary programs, indexed at `docs/programs/INDEX.md`; three architecture artifacts — a codebase call graph, a DDS data model, and an end-to-end payment-application sequence diagram — in `docs/diagrams/`; and a consolidated modernization audit at `docs/modernization/FINOVA_MODERNIZATION.md` with prioritized findings (2 HIGH, 5 MEDIUM, 4 LOW), source citations, IBM i version requirements, and explicit classification of business-rule versus technical changes.

## Users and Interaction

Target users are IBM i developers joining or maintaining loan platforms, tech leads scoping modernization projects, and enterprise architects making migration decisions. They interact with FINOVA through Bob's chat interface, invoking skills with slash commands (`/explain-rpg`, `/diagram-flow`, `/modernize-check`) or by natural language, and pointing Bob at specific source files with `@` mentions.

## Why It Is Different

Most AI coding assistants target JavaScript, Python, or Java. RPG ILE, CL, and DDS are effectively invisible to them. FINOVA fills that gap with a role definition and domain rules that treat fixed-format specifications, activation groups, commitment control, and native record-level access as first-class concepts.

Financial-domain guardrails prevent hallucinated business rules. Payment waterfalls, day-count conventions, rounding points, reversal traceability, IFRS 9 concepts, ISO 20022 message families, and PCI DSS data-sensitivity rules are each addressed explicitly in the project rules. Behavior that cannot be determined from the source stays `UNKNOWN` rather than being invented.

Parallel subagents produce per-program documentation in isolated contexts, turning hours of sequential source reading into minutes.

## Impact

Onboarding time drops from months to days. Modernization scoping becomes evidence-based, with HIGH, MEDIUM, and LOW findings tied to specific source lines. Thirty explicit rules protect monetary precision, transaction boundaries, and audit history from well-intentioned but unsafe refactoring. All artifacts are versioned in git alongside the source they describe.

---

*Word count (body prose): 497 words.*
