# Project-specific Tier 1 checks

Drop one executable script per check here (e.g. `tests.sh`, `lint.sh`,
`citations.sh`). Each script:

- Runs one project-specific Tier 1 check (see `../../rubric.md`).
- Exits `0` on success, non-zero on failure.
- Is picked up automatically by `../check.sh` — no registration step needed.

`../check.sh` runs every `*.sh` file here and reports each as its own
`[PASS]`/`[FAIL]` line. If this directory has no scripts in it, `check.sh`
skips this section rather than failing — an empty `checks.d/` means "no
project-specific checks defined yet," not "checks failed."
