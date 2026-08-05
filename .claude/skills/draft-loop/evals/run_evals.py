#!/usr/bin/env python3
"""Run evals.json's cases against the real scripts/check.sh.

Each case gets a fresh scratch copy of the skill directory, runs its
setup commands, runs its `run` command, and checks the result against
`expect`. Exits non-zero if any case fails, so this can gate CI.
"""

import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

SKILL_DIR = Path(__file__).resolve().parent.parent
EVALS_FILE = Path(__file__).resolve().parent / "evals.json"


def run_shell(command, skill_dir, scratch, cwd):
    expanded = command.replace("${SKILL_DIR}", str(skill_dir)).replace(
        "${SCRATCH}", str(scratch)
    )
    return subprocess.run(
        expanded, shell=True, cwd=cwd, capture_output=True, text=True
    )


def run_case(case, skill_dir):
    # `cp -r SKILL_DIR SCRATCH` creates SCRATCH as the copy target, so SCRATCH
    # itself must not exist yet -- only its parent temp dir, which is what we
    # use as cwd throughout so it's always valid regardless of scratch state.
    parent = Path(tempfile.mkdtemp(prefix=f"draft-loop-eval-{case['id']}-"))
    scratch = parent / "scratch"
    try:
        for step in case.get("setup", []):
            if step.strip().startswith("#"):
                continue
            result = run_shell(step, skill_dir, scratch, parent)
            if result.returncode != 0:
                return False, f"setup step failed ({step!r}): {result.stderr.strip()}"

        result = run_shell(case["run"], skill_dir, scratch, parent)
        expect = case["expect"]

        want_nonzero = expect.get("exit_code_nonzero", False)
        got_nonzero = result.returncode != 0
        if want_nonzero != got_nonzero:
            return False, (
                f"expected exit_code_nonzero={want_nonzero}, "
                f"got exit code {result.returncode}\nstdout:\n{result.stdout}"
            )

        for needle in expect.get("stdout_contains", []):
            if needle not in result.stdout:
                return False, f"expected stdout to contain {needle!r}\nstdout:\n{result.stdout}"

        return True, None
    finally:
        shutil.rmtree(parent, ignore_errors=True)


def main():
    data = json.loads(EVALS_FILE.read_text())
    cases = data["cases"]

    passed, failed = 0, 0
    for case in cases:
        ok, reason = run_case(case, SKILL_DIR)
        if ok:
            passed += 1
            print(f"[PASS] {case['id']}")
        else:
            failed += 1
            print(f"[FAIL] {case['id']}: {reason}")

    print(f"\n{passed} passed, {failed} failed (of {len(cases)} eval cases)")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
