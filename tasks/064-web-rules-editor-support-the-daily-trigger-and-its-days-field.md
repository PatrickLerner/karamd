---
id: '064'
title: 'Web rules editor: support the daily trigger and its days field'
status: pending
created_at: 2026-12-07
priority: low
type: feature
phase: next
tags:
- web
dependencies:
- '035'
---

# Objective

The web rules editor (web/src/types.ts, web/src/views/Rules.tsx, web/mock.ts) does not know the new `daily` trigger or its `days` list (weekday list, `mon`..`sun`, omitted means every day).

# Tasks

- Add `daily` to the trigger type list and `days` to the rule type.
- Add a weekday multi-select in Rules.tsx and a summary line.
- Mirror the Rust validation in mock.ts: non-empty, canonical forms, no duplicates, no foreign fields.

# Acceptance Criteria

- A daily rule can be created, edited and saved in the web UI without losing `days`.
- Web tests and the bun build pass.
