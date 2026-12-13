# Automated Payment Ledger CI Pipeline (`ledger-ci-241008838`)

## Project Overview

This repository implements an **Automated Payment Ledger CI Pipeline** using **Bash**, **Git**, **GitHub Branch Rulesets**, and **GitHub Actions**. It automates CSV transaction validation, script syntax & hygiene verification, secret scanning, functional diff testing (`diff -u`), high-value transaction detection (`> 900`), and Markdown audit report publishing for a simulated FinTech Payment Transaction Ledger.

The `main` branch is protected by an active GitHub Branch Ruleset (`Protect Main`) requiring Pull Requests and a passing `ledger-ci-gate` status check before any code can be merged.

---

## Student Information

| Field | Value |
|---|---|
| **Student ID** | `241008838` |
| **Maintainer ID** | `241008838` |
| **Last Digit of ID** | `8` |
| **High-Value Transaction Limit** | `500 + (8 * 50) = 900` |
| **GitHub Username** | `ziadelgahndor-cpu` |

---

## Repository Information

- **Repository Name:** `ledger-ci-241008838`
- **Repository URL:** https://github.com/ziadelgahndor-cpu/ledger-ci-241008838
- **Visibility:** Public
- **Default Branch:** `main` (protected by `Protect Main` ruleset)
- **Required CI Status Check:** `ledger-ci-gate`

---

## Project Architecture

### Repository Structure

```text
ledger-ci-241008838/
├── .gitattributes                    # Enforces LF line endings across Windows & Ubuntu
├── .gitignore                        # Ignores generated REPORT.md, lock, and tmp files
├── .github/
│   └── workflows/
│       └── ci.yml                    # GitHub Actions CI workflow (job: ledger-ci-gate)
├── batches/
│   ├── batch1.csv                    # Production transaction batch 1 (5 rows)
│   └── batch2.csv                    # Production transaction batch 2 (6 rows after TX2006)
├── scripts/
│   ├── generate_ledger.sh            # Reusable Markdown report generator (accepts $1 dir)
│   └── check_ledger.sh               # 5-phase CI Quality Gate
├── tests/
│   ├── sample_batches/
│   │   └── sample.csv                # Known 5-row test fixture
│   ├── expected_output.txt           # Expected report for ID 241008838 & threshold 900
│   └── test_ledger_suite.sh          # Automated boundary & edge-case test suite (16 cases)
├── README.md                         # Project documentation & Ubuntu setup guide
└── PROJECT_REPORT.md                 # Full execution report, test log, and CI evidence
```

### 5-Phase CI Quality Gate (`scripts/check_ledger.sh`)

1. **Phase 1 — Structure (`check_structure`):** Verifies `batches/`, `scripts/`, `tests/sample_batches/`, and `tests/expected_output.txt` exist.
2. **Phase 2 — Script Hygiene & Syntax (`check_scripts`):** Ensures every `scripts/*.sh` file starts with `#!/usr/bin/env bash` or `#!/bin/bash`, is executable (`-x`), and passes `bash -n`.
3. **Phase 3 — Secret Scan (`check_secrets`):** Scans `batches/` and `scripts/` (excluding `check_ledger.sh`) with `grep -rnE` for leaked patterns (`CARD_NUMBER=`, `CVV=`, `SECRET_KEY=`).
4. **Phase 4 — CSV Schema Validation (`check_batches`):** Ensures every `batches/*.csv` is non-empty and every row has 4 valid columns (`TX_ID,CATEGORY,STATUS,AMOUNT`) where `STATUS` is `APPROVED|DECLINED|FLAGGED` and `AMOUNT` is a positive integer.
5. **Phase 5 — Automated Functional Test (`check_functional_test`):** Runs `diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt`.

---

## Installation Instructions

### Prerequisites

- **Ubuntu (20.04 / 22.04 / 24.04) or WSL Ubuntu:**
  - `bash` (4.0+, required for associative arrays `declare -A`)
  - `git`
  - `diffutils` (`diff`)
  - `grep`
  - `coreutils` (`sort`, `chmod`, `mktemp`)
- **Windows:** Developed with Antigravity on Windows using Git with LF line-ending preservation (`.gitattributes`), and tested on Ubuntu via WSL (`ubuntu-latest` compatible).

### Clone the Repository

```bash
git clone https://github.com/ziadelgahndor-cpu/ledger-ci-241008838.git
cd ledger-ci-241008838
chmod +x scripts/generate_ledger.sh scripts/check_ledger.sh tests/test_ledger_suite.sh
```

---

## Running Instructions

Generate the audit report for the production `batches/` directory:

```bash
./scripts/generate_ledger.sh batches
```

Generate the audit report for the test fixture directory:

```bash
./scripts/generate_ledger.sh tests/sample_batches
```

Expected output for `batches` (with `TX2006,software,APPROVED,990` included):

```markdown
# Payment Ledger Audit Report
-Maintainer ID: 241008838
-Total Transactions: 11
-Approved Volume: $4215
-Flagged or Declined: 4
-High-Value Transactions (>900): 4

## Breakdown by Category
-electronics: 3 transactions ($1500 approved, 1 issues) [REVIEW]
-food: 3 transactions ($205 approved, 1 issues) [REVIEW]
-software: 3 transactions ($1670 approved, 1 issues) [REVIEW]
-travel: 2 transactions ($840 approved, 1 issues) [REVIEW]
```

---

## Testing Instructions

### 1. Run the 5-Phase CI Quality Gate

```bash
./scripts/check_ledger.sh
echo "Exit code: $?"
```

### 2. Run the Functional `diff -u` Check Directly

```bash
diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt && echo "DIFF PASSED!"
```

### 3. Run the Boundary & Edge-Case Test Suite (`16` Assertions)

```bash
./tests/test_ledger_suite.sh
```

The test suite verifies:
- Transactions **below 900** (e.g., `899`, `500`) are NOT flagged as high-value.
- Transactions **equal to 900** (`900`) are NOT flagged as high-value (threshold rule is strictly `> 900`).
- Transactions **above 900** (e.g., `901`, `1500`) ARE counted as high-value.
- **Invalid transactions** (invalid status `INVALID_STATUS`, non-numeric amount `NOT_A_NUM`, zero amount `0`).
- **Edge cases** (missing target directory, directory with zero `.csv` files, category `[CLEAR]` vs `[REVIEW]` badges).
- **CI failure simulation** (detecting leaked `CARD_NUMBER=` + corrupted CSV row with exit code `1`).

---

## CI/CD Workflow

The GitHub Actions workflow in `.github/workflows/ci.yml` triggers on every `push` and `pull_request` targeting `main`, executing job `ledger-ci-gate` on `ubuntu-latest`:

1. **Checkout repository** (`actions/checkout@v7`)
2. **Stage 1 - Run CI Quality Gate:** Runs `./scripts/check_ledger.sh` and `./tests/test_ledger_suite.sh`
3. **Stage 2 - Generate Payment Ledger Audit Report:** Writes `./scripts/generate_ledger.sh batches > REPORT.md`, prints `REPORT.md`, and appends it to `"$GITHUB_STEP_SUMMARY"`
4. **Stage 3 - Upload Report Artifact:** Uploads `REPORT.md` as artifact `payment-ledger-report` via `actions/upload-artifact@v7`

---

## Git Branching Strategy

| Branch | Purpose | Status |
|---|---|---|
| `main` | Protected production branch (`Protect Main` ruleset) | Active / Protected |
| `feature/build-pipeline` | PR #1 — Implements scripts, CSV batches, tests, and full CI workflow | Merged via PR #1 |
| `feature/test-ci-gate` | PR #2 — Demonstrates Red ❌ block on bugs, then Green ✅ fix + `TX2006` | Merged via PR #2 |
| `docs/readme-and-report` | PR #3 — Adds `README.md` and `PROJECT_REPORT.md` through protected PR flow | Merged via PR #3 |

---

## Screenshots / Evidence

All stages are live and verifiable directly on GitHub:

- **Public Repository:** https://github.com/ziadelgahndor-cpu/ledger-ci-241008838
- **Branch Ruleset (`Protect Main`):** https://github.com/ziadelgahndor-cpu/ledger-ci-241008838/settings/rules/29415378
- **Dummy CI Run (Green ✅):** https://github.com/ziadelgahndor-cpu/ledger-ci-241008838/actions/runs/49121392952
- **Pull Request #1 (`feature/build-pipeline` — Green ✅ Merged):** https://github.com/ziadelgahndor-cpu/ledger-ci-241008838/pull/1
  - Actions Run: https://github.com/ziadelgahndor-cpu/ledger-ci-241008838/actions/runs/49122659595
- **Pull Request #2 (`feature/test-ci-gate` — Red ❌ -> Fix -> Green ✅ Merged):** https://github.com/ziadelgahndor-cpu/ledger-ci-241008838/pull/2
  - Red Failing Run (Blocked Merge): https://github.com/ziadelgahndor-cpu/ledger-ci-241008838/actions/runs/49123365613
  - Green Passing Run (Unlocked & Merged): https://github.com/ziadelgahndor-cpu/ledger-ci-241008838/actions/runs/49123715814

---

## Ubuntu Setup Guide

Follow these exact commands on any Ubuntu machine (or WSL Ubuntu) to install, run, and verify the project from scratch:

```bash
# 1. Install required base utilities (Ubuntu)
sudo apt update && sudo apt install -y bash git diffutils grep coreutils

# 2. Verify Bash version (must be 4.0+)
bash --version

# 3. Clone the repository
git clone https://github.com/ziadelgahndor-cpu/ledger-ci-241008838.git
cd ledger-ci-241008838

# 4. Ensure executable permissions on shell scripts
chmod +x scripts/generate_ledger.sh scripts/check_ledger.sh tests/test_ledger_suite.sh

# 5. Run the 5-phase CI Quality Gate
./scripts/check_ledger.sh

# 6. Run the 16-case boundary & edge-case test suite
./tests/test_ledger_suite.sh

# 7. Generate the production Payment Ledger Audit Report
./scripts/generate_ledger.sh batches
```
