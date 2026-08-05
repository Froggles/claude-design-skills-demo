# Worked example: an accepted output

This walks one task through the full loop so a future run has a calibration
reference for what "Pass" actually looks like, at each artifact this skill
produces.

**Task:** rewrite the seven captions of an infographic about LLM loops so
each claim is either cut or backed by a cited source.

## 1. acceptance.md, filled in

```
END_STATE: Every one of the 7 rewritten captions either (a) makes no
           empirical claim, or (b) is backed by a source listed in a
           References section.
CHECK: scripts/check.sh — a project check in scripts/checks.d/citations.sh
       parses the 7 captions, flags any sentence matching an empirical-claim
       pattern (contains a comparative, a percentage, or a named finding)
       that has no adjacent citation marker, and exits non-zero if any
       flagged sentence remains.
CONSTRAINTS:
- Keep exactly 7 captions, one per original panel.
- Do not remove the References section format (numbered, one per line).
BUDGET: Stop after 5 iterations or 2 consecutive iterations with the same
        flagged-sentence count.
```

## 2. Draft 1 (excerpt, iteration 1)

> **02 — Build loops, not prompts.** Loops reliably outperform single
> prompts on every task.

Tier 1 check (`citations.sh`) flags this: "reliably outperform ... every
task" is an empirical claim with no citation. `check.sh` exits 1.

## 3. Grading pass (fresh context, Tier 3)

Critic receives `rubric.md`, the draft, and nothing about how it was
written. Finding, with evidence per `rubric.md`'s evidence requirement:

```
Location: caption 02, sentence 2 ("Loops reliably outperform ... every task").
Claim: unqualified universal claim ("every task") with no citation; the
       supporting literature (Madaan et al. 2023) reports gains across
       seven task types, not a universal result, and Stroebl et al. (2024)
       shows iteration has a finite optimum, not monotonic improvement.
Fix direction: scope the claim to what's cited, or cut it and let the
       revised text state the narrower, sourced version.
```

## 4. Revision (iteration 2)

> **02 — Build loops, not prompts.** Iteration usually beats a single shot
> on tasks with an explicit stopping criterion [Madaan et al. 2023]. It
> stops helping once the checker is weak enough to game [Stroebl et al.
> 2024].

## 5. Re-run check.sh

```
[PASS] acceptance.md / rubric.md unmodified since lock
[PASS] acceptance.md fields are filled in
[PASS] citations.sh

3 passed, 0 failed
```

Exit code 0 across all 7 captions on iteration 2. `END_STATE` holds,
demonstrated by the stated `CHECK`. Loop exits on **Pass**, not budget or
stall.

## 6. Best-so-far note

Iteration 1 was strictly worse (1 unresolved flag) than iteration 2 (0
flags), so iteration 2 is correctly kept as final. If iteration 3 had
introduced a new unflagged claim elsewhere, the loop would have kept
iteration 2, not iteration 3 — never accept a revision that regresses the
tracked best.

## What made this pass, not fail

- The end state was mechanical (a script counts flagged sentences), not "is
  this well-cited" judged by a model — Tier 1, not Tier 3.
- The grading finding had a location, a claim, and a fix direction, so the
  revise step didn't have to guess what "fix the citation problem" meant.
- The critic ran with no memory of drafting iteration 1, so it wasn't
  primed to see the draft as already-good.
