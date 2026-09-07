---
name: testing-patterns
description: >-
  Testing discipline for any stack: what to test, red-green loop for fixes and features,
  test structure, and what makes a test good or bad. Model-invoked by implement and
  review-followup, or directly when writing tests. Triggers on: write tests, test this,
  testing strategy, red-green, test coverage for change, E2E vs unit.
---

# Testing Patterns

Stack-agnostic testing discipline. The project's own test framework, commands, and
conventions win (see `verify.*` in the project config and neighboring test files) — this
skill covers what to test and how to structure it.

## The loop

For bug fixes, always red-green:

1. Write a test that reproduces the bug — run it, watch it **fail** for the right reason
2. Fix the code — watch it pass
3. Run the surrounding suite — nothing else broke

For features, test each vertical slice as you build it: behavior in, assertion out. Don't
write 30 tests after the fact.

## What to cover

Per changed behavior:

- **Happy path** — the documented, intended use
- **Error path** — invalid input, dependency failure; assert the error contract, not just
  "it raises"
- **Edges** — empty/nil, boundaries (0, 1, max), duplicates, ordering, timezone/encoding
  where relevant

Skip: framework behavior, third-party internals, trivial delegation.

## What makes a test good

- **Asserts behavior, not implementation** — outcome and observable side effects, not which
  private methods were called. Refactoring shouldn't break it.
- **One reason to fail** — a failure tells you what broke without reading the test body
- **Arrange-Act-Assert** visible at a glance; setup noise extracted, but not so DRY the
  test is unreadable
- **Deterministic** — no sleeps, no real network, no time/order dependence; freeze time and
  stub the boundary instead
- **Fast enough to run on every change**

Test names state the scenario and expectation: "returns error when the account is archived",
not "test error handling".

## Test doubles

- Stub at **system boundaries** (HTTP, queues, clock, randomness) — never stub the class
  under test
- Prefer fakes/verified stubs over loose mocks; over-mocked tests pass while production burns
- If a test needs five mocks, the design has a seam problem — flag it, don't mock harder

## Levels

- **Unit** — default; most logic lives here
- **Integration** — where units meet real collaborators (DB, serialization, queries)
- **E2E** — few, critical user journeys only; slow and flaky by nature, so every E2E test
  must earn its place. Follow the project's E2E conventions where they exist.
