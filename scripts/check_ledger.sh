#!/usr/bin/env bash
set -uo pipefail

failures=0

check_structure() {
    echo "=== Phase 1: Repository Structure ==="
    local required_dirs=("batches" "scripts" "tests/sample_batches")
    local dir
    for dir in "${required_dirs[@]}"; do
        if [[ -d "$dir" ]]; then
            echo "[PASS] Directory exists: $dir"
        else
            echo "[FAIL] Missing required directory: $dir" >&2
            failures=$(( failures + 1 ))
        fi
    done

    if [[ -f "tests/expected_output.txt" ]]; then
        echo "[PASS] File exists: tests/expected_output.txt"
    else
        echo "[FAIL] Missing required file: tests/expected_output.txt" >&2
        failures=$(( failures + 1 ))
    fi
}

check_scripts() {
    echo "=== Phase 2: Script Hygiene & Syntax ==="
    shopt -s nullglob
    local scripts=(scripts/*.sh)
    shopt -u nullglob

    if (( ${#scripts[@]} == 0 )); then
        echo "[FAIL] No shell scripts found in scripts/" >&2
        failures=$(( failures + 1 ))
        return
    fi

    local script first_line
    for script in "${scripts[@]}"; do
        IFS= read -r first_line < "$script" || true
        first_line="${first_line//$'\r'/}"
        if [[ "$first_line" == "#!/usr/bin/env bash" || "$first_line" == "#!/bin/bash" ]]; then
            echo "[PASS] Valid shebang in $script"
        else
            echo "[FAIL] Invalid or missing bash shebang in $script (found: '$first_line')" >&2
            failures=$(( failures + 1 ))
        fi

        if [[ -x "$script" ]]; then
            echo "[PASS] Executable permission set on $script"
        else
            echo "[FAIL] Script is not executable: $script" >&2
            failures=$(( failures + 1 ))
        fi

        if bash -n "$script"; then
            echo "[PASS] Syntax check passed for $script"
        else
            echo "[FAIL] Syntax error detected in $script" >&2
            failures=$(( failures + 1 ))
        fi
    done
}

check_secrets() {
    echo "=== Phase 3: Secret Scan ==="
    local scan_output
    local scan_exit=0
    scan_output=$(grep -rnE --exclude="check_ledger.sh" 'CARD_NUMBER=|CVV=|SECRET_KEY=' batches/ scripts/ 2>&1) || scan_exit=$?

    if (( scan_exit == 0 )); then
        echo "[FAIL] Potential secret detected in repository:" >&2
        echo "$scan_output" >&2
        failures=$(( failures + 1 ))
    elif (( scan_exit == 1 )); then
        echo "[PASS] No leaked secrets found in batches/ or scripts/"
    else
        echo "[FAIL] Secret scan command error (exit $scan_exit): $scan_output" >&2
        failures=$(( failures + 1 ))
    fi
}

check_batches() {
    echo "=== Phase 4: CSV Schema Validation ==="
    shopt -s nullglob
    local csv_files=(batches/*.csv)
    shopt -u nullglob

    if (( ${#csv_files[@]} == 0 )); then
        echo "[FAIL] No CSV batch files found in batches/" >&2
        failures=$(( failures + 1 ))
        return
    fi

    local csv_file line_num tx_id category status amount extra file_errors
    for csv_file in "${csv_files[@]}"; do
        if [[ ! -s "$csv_file" ]]; then
            echo "[FAIL] Batch file is empty: $csv_file" >&2
            failures=$(( failures + 1 ))
            continue
        fi

        line_num=0
        file_errors=0
        while IFS=, read -r tx_id category status amount extra || [[ -n "${tx_id:-}" || -n "${category:-}" || -n "${status:-}" || -n "${amount:-}" ]]; do
            line_num=$(( line_num + 1 ))
            tx_id="${tx_id//$'\r'/}"
            category="${category//$'\r'/}"
            status="${status//$'\r'/}"
            amount="${amount//$'\r'/}"
            extra="${extra//$'\r'/}"

            if [[ -z "$tx_id" || -z "$category" || -n "$extra" ]]; then
                echo "[FAIL] $csv_file line $line_num: Expected exactly 4 non-empty columns (TX_ID,CATEGORY,STATUS,AMOUNT)" >&2
                file_errors=$(( file_errors + 1 ))
                failures=$(( failures + 1 ))
                continue
            fi

            if [[ ! "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ ]]; then
                echo "[FAIL] $csv_file line $line_num: Invalid STATUS '$status' (must be APPROVED, DECLINED, or FLAGGED)" >&2
                file_errors=$(( file_errors + 1 ))
                failures=$(( failures + 1 ))
            fi

            if [[ ! "$amount" =~ ^[0-9]+$ ]] || (( 10#$amount <= 0 )); then
                echo "[FAIL] $csv_file line $line_num: Invalid AMOUNT '$amount' (must be a positive integer)" >&2
                file_errors=$(( file_errors + 1 ))
                failures=$(( failures + 1 ))
            fi
        done < "$csv_file"

        if (( file_errors == 0 )); then
            echo "[PASS] Schema valid for $csv_file ($line_num rows)"
        fi
    done
}

check_functional_test() {
    echo "=== Phase 5: Automated Functional Test (diff -u) ==="
    if diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt; then
        echo "[PASS] Functional diff test passed against tests/expected_output.txt"
    else
        echo "[FAIL] Functional diff test failed: generated report does not match tests/expected_output.txt" >&2
        failures=$(( failures + 1 ))
    fi
}

check_structure
check_scripts
check_secrets
check_batches
check_functional_test

echo ""
if (( failures == 0 )); then
    echo "RESULT: ALL CHECKS PASSED!"
    exit 0
else
    echo "RESULT: $failures CHECK(S) FAILED!" >&2
    exit 1
fi
