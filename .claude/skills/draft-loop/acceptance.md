# Acceptance Condition

> Write this file **before** the first draft exists. Lock it once set. If the
> condition turns out to be wrong, stop the loop, edit this file deliberately,
> and restart — do not let a running loop renegotiate its own exit criteria.

A condition is not usable until all four fields below are filled in with
something concrete. "Make it good" is not a measurable end state.

## 1. End state (required)

The single, measurable state the artifact must reach. Point at something
that can be read off mechanically — a test result, an exit code, a count,
an empty queue — not an impression.

```
END_STATE: <fill in>
```

## 2. Check (required)

How the end state is demonstrated, not just asserted. Name the exact
command, script, or inspection procedure. If it's `scripts/check.sh`, say so.

```
CHECK: <fill in, e.g. "scripts/check.sh exits 0">
```

## 3. Constraints (required)

What must **not** change on the way to the end state. Files/dirs out of
scope, invariants that must hold, behavior that must not regress.

```
CONSTRAINTS:
- <fill in>
```

## 4. Budget (required)

A hard cap so the loop cannot run forever chasing a moving target.

```
BUDGET: <turn cap | time cap | token cap — pick at least one>
```

## Worked example

```
END_STATE: `npm test` exits 0 and `npm run lint` exits 0.
CHECK: scripts/check.sh runs both and exits non-zero if either fails.
CONSTRAINTS:
- Do not modify files outside src/ and test/.
- Public API signatures in src/index.ts must not change.
BUDGET: Stop after 8 iterations or if two consecutive iterations show no
        reduction in failing-check count.
```

## Notes

- This file is read by every drafting and grading pass. Treat edits to it as
  a deliberate restart of the loop, not a mid-run adjustment.
- Prefer Tier 1/2 signals (see `rubric.md`) for the end state whenever the
  task allows it. A condition only an LLM can judge is a weaker loop.
