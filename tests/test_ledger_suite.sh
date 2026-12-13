#!/usr/bin/env bash
set -uo pipefail

# Comprehensive unit & edge-case test suite for High Value Limit = 900 (Maintainer 241008838)
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
gen_script="$repo_root/scripts/generate_ledger.sh"
check_script="$repo_root/scripts/check_ledger.sh"

tmp_root="$(mktemp -d)"
trap 'rm -rf "$tmp_root"' EXIT

passed=0
failed=0

assert_eq() {
    local name="$1"
    local expected="$2"
    local actual="$3"
    if [[ "$expected" == "$actual" ]]; then
        echo "[PASS] $name"
        passed=$(( passed + 1 ))
    else
        echo "[FAIL] $name" >&2
        echo "  Expected: $expected" >&2
        echo "  Actual:   $actual" >&2
        failed=$(( failed + 1 ))
    fi
}

assert_contains() {
    local name="$1"
    local haystack="$2"
    local needle="$3"
    if [[ "$haystack" == *"$needle"* ]]; then
        echo "[PASS] $name"
        passed=$(( passed + 1 ))
    else
        echo "[FAIL] $name (missing '$needle')" >&2
        failed=$(( failed + 1 ))
    fi
}

# 1. Threshold Boundary Test: < 900, == 900, > 900
mkdir -p "$tmp_root/boundary"
cat << 'EOF' > "$tmp_root/boundary/boundary.csv"
TX1,travel,APPROVED,899
TX2,travel,APPROVED,900
TX3,travel,APPROVED,901
TX4,food,FLAGGED,900
TX5,food,DECLINED,1500
EOF

boundary_out="$("$gen_script" "$tmp_root/boundary")"
assert_contains "Boundary: Maintainer ID 241008838" "$boundary_out" "-Maintainer ID: 241008838"
assert_contains "Boundary: Total Transactions = 5" "$boundary_out" "-Total Transactions: 5"
assert_contains "Boundary: Approved Volume = \$2700" "$boundary_out" "-Approved Volume: \$2700"
assert_contains "Boundary: Flagged or Declined = 2" "$boundary_out" "-Flagged or Declined: 2"
# Only TX3 (901) and TX5 (1500) are strictly > 900; 899 and both 900s must NOT be counted
assert_contains "Boundary: High-Value (>900) counts strictly >900 only (2)" "$boundary_out" "-High-Value Transactions (>900): 2"
assert_contains "Boundary: food category [REVIEW]" "$boundary_out" "-food: 2 transactions (\$0 approved, 2 issues) [REVIEW]"
assert_contains "Boundary: travel category [CLEAR]" "$boundary_out" "-travel: 3 transactions (\$2700 approved, 0 issues) [CLEAR]"

# 2. Strictly < 900 and == 900 only -> 0 high-value transactions
mkdir -p "$tmp_root/exact900"
cat << 'EOF' > "$tmp_root/exact900/exact.csv"
TX10,software,APPROVED,500
TX11,software,APPROVED,900
EOF
exact_out="$("$gen_script" "$tmp_root/exact900")"
assert_contains "Exact 900 boundary gives 0 High-Value (>900)" "$exact_out" "-High-Value Transactions (>900): 0"
assert_contains "Exact 900 approved volume is \$1400" "$exact_out" "-Approved Volume: \$1400"

# 3. Edge Cases: Non-existent directory & empty directory must fail (exit 1)
rc=0
"$gen_script" "$tmp_root/does_not_exist" >/dev/null 2>&1 || rc=$?
assert_eq "Edge case: missing directory exits 1" "1" "$rc"

mkdir -p "$tmp_root/empty_dir"
rc=0
"$gen_script" "$tmp_root/empty_dir" >/dev/null 2>&1 || rc=$?
assert_eq "Edge case: directory with no CSV exits 1" "1" "$rc"

# 4. Invalid transaction rows rejected by generator & CI gate
mkdir -p "$tmp_root/invalid_status"
echo "TX99,travel,INVALID_STATUS,500" > "$tmp_root/invalid_status/bad.csv"
rc=0
"$gen_script" "$tmp_root/invalid_status" >/dev/null 2>&1 || rc=$?
assert_eq "Invalid status rejected by generate_ledger.sh" "1" "$rc"

mkdir -p "$tmp_root/invalid_amount"
echo "TX99,travel,APPROVED,NOT_A_NUM" > "$tmp_root/invalid_amount/bad.csv"
rc=0
"$gen_script" "$tmp_root/invalid_amount" >/dev/null 2>&1 || rc=$?
assert_eq "Non-numeric amount rejected by generate_ledger.sh" "1" "$rc"

mkdir -p "$tmp_root/zero_amount"
echo "TX99,travel,APPROVED,0" > "$tmp_root/zero_amount/bad.csv"
rc=0
"$gen_script" "$tmp_root/zero_amount" >/dev/null 2>&1 || rc=$?
assert_eq "Zero amount rejected by generate_ledger.sh" "1" "$rc"

# 5. Isolated CI Gate Negative Tests (Secret Leak & Bad Batch CSV)
mkdir -p "$tmp_root/mock_repo/batches" "$tmp_root/mock_repo/scripts" "$tmp_root/mock_repo/tests/sample_batches"
cp "$repo_root/scripts/generate_ledger.sh" "$tmp_root/mock_repo/scripts/"
cp "$repo_root/scripts/check_ledger.sh" "$tmp_root/mock_repo/scripts/"
cp "$repo_root/tests/sample_batches/sample.csv" "$tmp_root/mock_repo/tests/sample_batches/"
cp "$repo_root/tests/expected_output.txt" "$tmp_root/mock_repo/tests/"
chmod +x "$tmp_root/mock_repo/scripts/"*.sh

echo "TX1,food,APPROVED,100" > "$tmp_root/mock_repo/batches/ok.csv"
echo "TX2,travel,INVALID_STATUS,NOT_A_NUM" >> "$tmp_root/mock_repo/batches/ok.csv"
echo "# CARD_NUMBER=4111-2222-3333-4444" >> "$tmp_root/mock_repo/scripts/generate_ledger.sh"

rc=0
(cd "$tmp_root/mock_repo" && ./scripts/check_ledger.sh >/dev/null 2>&1) || rc=$?
assert_eq "CI Gate fails on leaked secret + invalid CSV row" "1" "$rc"

# 6. Production batches run cleanly
prod_out="$("$gen_script" "$repo_root/batches")"
assert_contains "Production batches run succeeds with Maintainer ID" "$prod_out" "-Maintainer ID: 241008838"

echo ""
echo "Suite Summary: $passed passed, $failed failed"
if (( failed > 0 )); then
    exit 1
fi
exit 0
