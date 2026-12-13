# Execution & Verification Report — Automated Payment Ledger CI Pipeline

**Maintainer / Student ID:** `241008838`  
**GitHub Account:** `ziadelgahndor-cpu`  
**Repository:** https://github.com/ziadelgahndor-cpu/ledger-ci-241008838  
**High-Value Limit Formula:** `500 + (8 × 50) = 900`

---

## 1. Stage-by-Stage Execution Summary

### Stage 1: Bootstrap & Dummy CI (`main`)
- Initialized Git repository with default branch `main`, `.gitignore` (`REPORT.md`, `.~lock.*`, `*.tmp`), `.gitattributes` (enforcing LF endings), and dummy `.github/workflows/ci.yml` registering job `ledger-ci-gate`.
- Created Public GitHub repository `ziadelgahndor-cpu/ledger-ci-241008838` and pushed commit `c748d37` (`Bootstrap repository and register ledger-ci-gate`).
- Verified Dummy CI passed (**Green ✅**) in 8s: https://github.com/ziadelgahndor-cpu/ledger-ci-241008838/actions/runs/49121392952.

### Stage 2: Branch Ruleset (`Protect Main`)
- Created active Branch Ruleset `Protect Main` (https://github.com/ziadelgahndor-cpu/ledger-ci-241008838/settings/rules/29415378) targeting the default branch (`main`):
  - **Require a pull request before merging:** Enabled (`0` required approvals)
  - **Require status checks to pass:** Enabled
  - **Require branches to be up to date before merging:** Enabled
  - **Required status check:** `ledger-ci-gate` (`GitHub Actions`)

### Stage 3 & 4: Pipeline Implementation & Pull Request #1 (`feature/build-pipeline`)
- Created `feature/build-pipeline` from `main` (commit `3ea0db7`).
- Implemented:
  - `batches/batch1.csv` (5 rows) and `batches/batch2.csv` (5 rows)
  - `tests/sample_batches/sample.csv` (5 rows) and `tests/expected_output.txt` (customized for ID `241008838` and threshold `>900`, expected high-value count = `1`)
  - `scripts/generate_ledger.sh` (Bash report generator with `maintainer_id="241008838"` and `high_value_limit=900`)
  - `scripts/check_ledger.sh` (5-phase CI Quality Gate)
  - `tests/test_ledger_suite.sh` (16 automated boundary, invalid-row, and edge-case assertions)
  - `.github/workflows/ci.yml` (3-stage CI workflow publishing `REPORT.md` to `$GITHUB_STEP_SUMMARY` and uploading artifact `payment-ledger-report`)
- Opened **PR #1** (https://github.com/ziadelgahndor-cpu/ledger-ci-241008838/pull/1):
  - `ledger-ci-gate` passed (**Green ✅**): https://github.com/ziadelgahndor-cpu/ledger-ci-241008838/actions/runs/49122659595
  - Verified Job Summary (`Total Transactions: 10`, `Approved Volume: $3225`, `Flagged or Declined: 4`, `High-Value Transactions (>900): 3`) and artifact `payment-ledger-report` (`368 Bytes`).
  - Merged PR #1 into `main` (merge commit `a126220`).

### Stage 5: Red ❌ -> Fix -> Green ✅ Demonstration via Pull Request #2 (`feature/test-ci-gate`)
- Created `feature/test-ci-gate` from updated `main`.
- **Red Test Demonstration (Commit `78cd318`):**
  - Appended `CARD_NUMBER=4111-2222-3333-4444` to `scripts/generate_ledger.sh`.
  - Appended `TX9999,travel,INVALID_STATUS,NOT_A_NUM` to `batches/batch2.csv`.
  - Opened **PR #2** (https://github.com/ziadelgahndor-cpu/ledger-ci-241008838/pull/2).
  - Observed `ledger-ci-gate` **FAIL (Red ❌)** at https://github.com/ziadelgahndor-cpu/ledger-ci-241008838/actions/runs/49123365613 with exact log output:
    - `[FAIL] Potential secret detected in repository: scripts/generate_ledger.sh:87:CARD_NUMBER=4111-2222-3333-4444`
    - `[FAIL] batches/batch2.csv line 6: Invalid STATUS 'INVALID_STATUS' (must be APPROVED, DECLINED, or FLAGGED)`
    - `[FAIL] batches/batch2.csv line 6: Invalid AMOUNT 'NOT_A_NUM' (must be a positive integer)`
    - `RESULT: 3 CHECK(S) FAILED!` (exit code `1`)
  - Verified the **Merge pull request** button was **disabled/blocked** by `Protect Main`.
- **Green Fix Demonstration (Commit `19b2474`):**
  - Reverted `batches/batch2.csv` and `scripts/generate_ledger.sh` from `main` and appended valid row `TX2006,software,APPROVED,990` to `batches/batch2.csv`.
  - Observed `ledger-ci-gate` automatically re-run and pass (**Green ✅**) at https://github.com/ziadelgahndor-cpu/ledger-ci-241008838/actions/runs/49123715814.
  - Verified updated Job Summary (`Total Transactions: 11`, `Approved Volume: $4215`, `Flagged or Declined: 4`, `High-Value Transactions (>900): 4`) and artifact `payment-ledger-report` (`369 Bytes`).
  - Verified **Merge pull request** button unlocked and merged PR #2 into `main` (merge commit `16fd17d`).

---

## 2. Ubuntu WSL Local Test Results

Executed locally on Windows using Ubuntu (WSL) after the final fix:

### `./scripts/check_ledger.sh`
```text
=== Phase 1: Repository Structure ===
[PASS] Directory exists: batches
[PASS] Directory exists: scripts
[PASS] Directory exists: tests/sample_batches
[PASS] File exists: tests/expected_output.txt
=== Phase 2: Script Hygiene & Syntax ===
[PASS] Valid shebang in scripts/check_ledger.sh
[PASS] Executable permission set on scripts/check_ledger.sh
[PASS] Syntax check passed for scripts/check_ledger.sh
[PASS] Valid shebang in scripts/generate_ledger.sh
[PASS] Executable permission set on scripts/generate_ledger.sh
[PASS] Syntax check passed for scripts/generate_ledger.sh
=== Phase 3: Secret Scan ===
[PASS] No leaked secrets found in batches/ or scripts/
=== Phase 4: CSV Schema Validation ===
[PASS] Schema valid for batches/batch1.csv (5 rows)
[PASS] Schema valid for batches/batch2.csv (6 rows)
=== Phase 5: Automated Functional Test (diff -u) ===
[PASS] Functional diff test passed against tests/expected_output.txt

RESULT: ALL CHECKS PASSED!
```

### `./tests/test_ledger_suite.sh`
```text
Suite Summary: 16 passed, 0 failed
```
Covered `< 900` (`899`, `500`), `== 900` (`900` excluded from `>900`), `> 900` (`901`, `1500`), invalid status/amount/zero, missing/empty directories, and isolated secret + bad-CSV CI failure simulation.
