# Rubric

A loop improves output in proportion to the **independence** and **hardness**
of the signal it closes on. Push every criterion as far up this table as it
will go before accepting it as a rubric item.

## Signal tiers

| Tier | Signal | Examples | Reliability |
|---|---|---|---|
| 1 | **Executable** | Tests, type check, build exit code, schema validation, linter, link checker, word/token count, regex assertion | Binary. Not arguable. Coverage-limited. |
| 2 | **External evidence** | Running the actual app, retrieved source documents, real data, a published spec, a live API response | Strong. Introduces facts the model did not invent. |
| 3 | **Independent judge** | Different model, or same model in a fresh context that never saw the drafting conversation, scoring this rubric | Moderate. Biased but useful on well-specified rubrics. |
| 4 | **Self-critique, same context** | The drafting model grading its own output in the same conversation | Weak. Fine for checklist adherence. Near-useless for correctness. |

Gate order for every iteration: **Tier 1 → Tier 2 → Tier 3 → Tier 4.** Fail
fast at the highest tier that fails; do not spend a Tier 3 judge's pass on an
artifact that hasn't cleared `scripts/check.sh` yet.

## Criteria for this artifact

List each criterion with the tier it actually belongs to. Do not label a
subjective criterion Tier 1 because you wish it were mechanical — convert it
upward by writing a script, or leave it at its true tier.

| # | Criterion | Tier | How it's checked |
|---|---|---|---|
| 1 | <fill in> | <1-4> | <command / judge prompt / rubric question> |
| 2 | <fill in> | <1-4> | |
| 3 | <fill in> | <1-4> | |

## Evidence requirement (Tier 3 and 4 findings only)

A critique with no locatable evidence is discarded, not acted on. Every
Tier 3/4 finding the critic returns must include:

- **Location** — a line reference, section heading, or quoted fragment.
- **Claim** — what's wrong, stated as a fact about the artifact, not a
  vibe ("paragraph 3 asserts X but section 2 says Y" beats "feels off").
- **Fix direction** — what changing it would look like, not just that it's
  wrong. (Models fix errors well once the location is supplied; they are
  bad at finding errors with no pointer at all.)

Findings without all three fields are dropped before the revise step.

## Judge independence checklist

Before trusting a Tier 3 verdict, confirm:

- [ ] The critic runs in a fresh context (`context: fork`) that never saw the
      drafting conversation.
- [ ] The critic cannot edit the artifact it is grading (read-only /
      Explore-style agent).
- [ ] The critic was given this rubric as a file, not paraphrased in-prompt.
- [ ] The critic was **not** told which iteration number this is, to reduce
      verbosity/leniency drift across a long run.

## What NOT to do

- Do not let the same context that drafted the artifact also score it —
  that's Tier 4, the weakest signal, and it's what fails in practice.
- Do not accept a Tier 3/4 finding with no evidence.
- Do not let the artifact touch the rubric or the check script it's being
  measured against — a target the artifact can edit is not a measurement.
