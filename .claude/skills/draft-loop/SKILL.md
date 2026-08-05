---
name: draft-loop
description: Run a Draft -> Grade -> Improve loop that closes on real signal (tests, external evidence, an independent fresh-context judge) instead of self-critique in the same context. Use when a task has an explicit, checkable acceptance condition and iterative refinement is worth the extra cost -- not for one-shot or purely subjective work.
disallowed-tools: AskUserQuestion
allowed-tools: Bash(${CLAUDE_SKILL_DIR}/scripts/check.sh *)
---

# draft-loop

Orchestration only. Supporting files carry the content:

- `acceptance.md` — the locked completion condition (Step 0). Fill this in
  before anything else in this skill runs.
- `rubric.md` — the tiered criteria and evidence requirement (Step 2, Step 3).
- `examples/passing.md` — one worked example of an accepted output.
- `scripts/check.sh` — Tier 1 executable checks. Project-specific commands
  go in `scripts/checks.d/*.sh`, one per file, each exiting 0 on success.
- `evals/evals.json` — test cases for measuring whether this skill helps.
- `benchmark.json` — with-skill vs. without-skill comparison config.

Do not inline the rubric or acceptance condition into this file. If you
find yourself pasting rubric content here instead of reading `rubric.md`,
stop — that's the coupling this split exists to avoid.

## When to use this skill

Only when the task has, or can be given, an explicit acceptance condition
that isn't purely subjective. See "When not to build a loop" below before
invoking this on a task where a single pass is enough.

## The loop

### Step 0 — Lock the acceptance condition

Read `acceptance.md`. If any of its four required fields (`END_STATE`,
`CHECK`, `CONSTRAINTS`, `BUDGET`) still contains `<fill in>`, fill them in
now, **before** drafting starts. Once filled, run:

```
${CLAUDE_SKILL_DIR}/scripts/check.sh --lock
```

This records a checksum of `acceptance.md` and `rubric.md`. Every later
check verifies neither file moved — the artifact must not be able to edit
what it's measured against. If the condition turns out to be wrong
mid-run, stop the loop entirely, edit `acceptance.md` deliberately, re-run
`--lock`, and restart. Never let a running loop renegotiate its own exit
criteria.

### Step 1 — Parallel first, sequential after

Generate **3 independent drafts** from the same brief, each in its own
context (fresh subagent per draft, no shared history between them).
Sequential refinement anchors hard on the first draft's structure and
rarely escapes it — parallel sampling is what buys structural exploration.

Select the strongest draft, or merge across drafts, before any sequential
refinement begins. All refinement after this point is sequential, against
the selected candidate only.

### Step 2 — Grade in a fresh context

Dispatch grading to an isolated subagent:

- Spawn it with `context: fork` (or the equivalent isolated-context
  mechanism available) so it has **no visibility into the drafting
  conversation** — it receives only the artifact and `rubric.md`.
- Use a read-only agent profile for the critic (e.g. `Explore`-style) so
  it structurally **cannot edit** the artifact it is grading. A critic
  that can edit the artifact is not a critic.
- Do not tell the critic which iteration number this is — that invites
  leniency/verbosity drift across a long run (see `rubric.md`'s judge
  independence checklist).
- Require every finding to carry the three evidence fields `rubric.md`
  demands: location, claim, fix direction. Discard findings missing any of
  the three before they reach Step 4.

### Step 3 — Run the hard checks first, and separately

Before any model grades anything, run:

```
${CLAUDE_SKILL_DIR}/scripts/check.sh
```

Gate order is fixed: **Tier 1 (executable) → Tier 2 (external evidence) →
Tier 3 (independent judge) → Tier 4 (self-check)**, per `rubric.md`. Fail
fast at the highest tier that fails. If `check.sh` exits non-zero, skip
the Tier 3 judging pass entirely for this iteration — a Tier 3 critique of
an artifact that doesn't even pass Tier 1 is wasted tokens. Go straight to
Step 4 with the check.sh failures as the located findings.

### Step 4 — Revise against located findings only

Feed the reviser exactly three things: the current artifact, the located
findings from Step 2/3 (with evidence), and the original brief. Do **not**
feed it the full prior conversation or earlier rejected drafts — that's
where error propagation and context drift live.

### Step 5 — Check the three stop conditions

After every revision, before starting another iteration, check in this
order:

1. **Pass** — `scripts/check.sh` exits 0 and all Tier 2/3 criteria in
   `rubric.md` are satisfied. Stop. Return the artifact.
2. **Budget** — the cap in `acceptance.md`'s `BUDGET` field is reached
   (turns, time, or tokens). Stop. Return the best-so-far candidate (Step
   6) plus an explicit list of unmet criteria.
3. **Stall** — two consecutive iterations produced no measurable
   improvement (same or worse `check.sh` failure count, no new findings
   resolved). Stop iterating. Escalate — do not spend a third pass hoping
   the next one manufactures information the loop doesn't have. Escalation
   target is whatever this project's standing escalation path is (e.g. an
   issue, a `For-Fable.md`-style handoff note, or surfacing to the user);
   if none exists, say so explicitly in the return.

If none of the three fire, go back to Step 2 for another iteration.

### Step 6 — Keep the best candidate

Track a `best-so-far` pointer by check/rubric score across iterations.
Never overwrite it with a revision that is strictly worse. This is what
stops the loop from handing back a regressed final iteration just because
it ran last — score every iteration against `best-so-far`, don't assume
monotonic improvement.

### Step 7 — Measure, don't assume

Before treating this skill as done for a given project, run the
comparison in `evals/evals.json` and `benchmark.json`: pass rate, time,
and tokens with-skill vs. without-skill, ideally in a fresh session so
context left over from authoring the skill doesn't mask gaps in these
instructions. A loop that doesn't measurably beat a single pass on its own
eval set is ceremony, not a system — see "When not to build a loop" below.

## When not to build a loop

Skip this skill and use a single pass instead when any of these hold:

- First-attempt quality already clears the bar.
- The criteria are subjective and cannot be made explicit in `rubric.md`.
- Latency matters more than the marginal quality gain.
- A deterministic solution exists — use it instead of a model.
- The evaluator has no real domain signal (nothing in Tier 1 or 2 applies),
  in which case looping just pays for circular self-confirmation.

## Failure modes this skill exists to avoid

- **Self-grading in the same context** (Tier 4) mistaken for real
  evaluation — see the judge independence checklist in `rubric.md`.
- **A weak verifier capping accuracy** regardless of iteration count —
  more passes against a weak `check.sh` converge on confidently wrong, not
  correct. If iterations pass but the artifact still seems off, the
  checks are too weak; strengthen `scripts/checks.d/*.sh`, don't add more
  loop iterations.
- **Criteria gaming** — the artifact editing `rubric.md`, `acceptance.md`,
  or the check scripts to make itself pass. The `--lock`/checksum guard in
  `check.sh` exists specifically to catch this.
- **Unbounded loops** — every run must hit Pass, Budget, or Stall. A loop
  with no budget clause in `acceptance.md` is not ready to run.
