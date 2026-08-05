#!/usr/bin/env bash
# Tier 1 (executable) checks for the draft-loop skill.
# Exits 0 only if every check passes. Exits non-zero on the first failure
# so the loop fails fast at the highest tier that fails (see rubric.md).
#
# Usage:
#   scripts/check.sh --lock          # record checksums of acceptance.md/rubric.md
#   scripts/check.sh                 # run all checks against the locked files
#   CHECK_CMDS_FILE=path check.sh    # override the project-specific command list

set -uo pipefail

SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHECKSUM_FILE="$SKILL_DIR/.checksums"
CHECK_CMDS_FILE="${CHECK_CMDS_FILE:-$SKILL_DIR/scripts/checks.d}"

fail=0
pass_count=0
fail_count=0

report() {
  local status="$1" name="$2"
  if [ "$status" = "pass" ]; then
    pass_count=$((pass_count + 1))
    printf '[PASS] %s\n' "$name"
  else
    fail_count=$((fail_count + 1))
    fail=1
    printf '[FAIL] %s\n' "$name"
  fi
}

# --- integrity guard -------------------------------------------------------
# The artifact being drafted/graded must not be able to edit the files it is
# measured against. --lock records the current checksums; every other run
# verifies they haven't moved.

lock_targets() {
  ( cd "$SKILL_DIR" && sha256sum acceptance.md rubric.md ) > "$CHECKSUM_FILE"
}

if [ "${1:-}" = "--lock" ]; then
  lock_targets
  echo "Locked checksums for acceptance.md and rubric.md -> $CHECKSUM_FILE"
  exit 0
fi

if [ -f "$CHECKSUM_FILE" ]; then
  if ( cd "$SKILL_DIR" && sha256sum -c "$CHECKSUM_FILE" ) >/tmp/draft-loop-checksum.$$ 2>&1; then
    report pass "acceptance.md / rubric.md unmodified since lock"
  else
    report fail "acceptance.md / rubric.md changed since lock (run --lock deliberately if this was intentional)"
    cat /tmp/draft-loop-checksum.$$
  fi
  rm -f /tmp/draft-loop-checksum.$$
else
  printf '[SKIP] no checksum lock found — run "check.sh --lock" once acceptance.md/rubric.md are finalized\n'
fi

# --- required-field guard ---------------------------------------------------
# acceptance.md must not still contain the unfilled "<fill in>" placeholders
# for its four required fields once the loop is running for real.

if grep -q '<fill in>' "$SKILL_DIR/acceptance.md" 2>/dev/null; then
  report fail "acceptance.md still has unfilled <fill in> placeholders"
else
  report pass "acceptance.md fields are filled in"
fi

# --- project-specific checks ------------------------------------------------
# Real Tier 1 checks live in scripts/checks.d/*.sh, one command per file,
# each expected to exit 0 on success. This keeps check.sh itself generic
# and lets each use of the skill drop in its own tests/lint/build commands
# without editing this file.

if [ -d "$CHECK_CMDS_FILE" ]; then
  shopt -s nullglob
  scripts=("$CHECK_CMDS_FILE"/*.sh)
  shopt -u nullglob
  if [ ${#scripts[@]} -eq 0 ]; then
    printf '[SKIP] no project checks registered in %s\n' "$CHECK_CMDS_FILE"
  fi
  for script in "${scripts[@]}"; do
    name="$(basename "$script")"
    if bash "$script"; then
      report pass "$name"
    else
      report fail "$name"
    fi
  done
else
  printf '[SKIP] no scripts/checks.d directory — nothing project-specific to run\n'
fi

# --- summary -----------------------------------------------------------------

printf '\n%d passed, %d failed\n' "$pass_count" "$fail_count"

exit "$fail"
