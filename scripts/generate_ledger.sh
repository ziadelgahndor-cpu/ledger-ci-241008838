#!/usr/bin/env bash
set -uo pipefail

target_dir="${1:-batches}"
target_dir="${target_dir%/}"
maintainer_id="241008838"
high_value_limit=900

if [[ ! -d "$target_dir" ]]; then
    echo "Error: Target directory '$target_dir' does not exist." >&2
    exit 1
fi

shopt -s nullglob
csv_files=("$target_dir"/*.csv)
shopt -u nullglob

if (( ${#csv_files[@]} == 0 )); then
    echo "Error: No .csv files found in '$target_dir'." >&2
    exit 1
fi

total_tx=0
approved_volume=0
total_issues=0
high_value_tx=0

declare -A cat_tx
declare -A cat_approved
declare -A cat_issues

for filepath in "${csv_files[@]}"; do
    while IFS=, read -r tx_id category status amount extra || [[ -n "${tx_id:-}" ]]; do
        tx_id="${tx_id//$'\r'/}"
        category="${category//$'\r'/}"
        status="${status//$'\r'/}"
        amount="${amount//$'\r'/}"
        extra="${extra//$'\r'/}"

        if [[ -z "$tx_id" && -z "$category" && -z "$status" && -z "$amount" ]]; then
            continue
        fi

        if [[ -z "$tx_id" || -z "$category" || -n "$extra" ]] || [[ ! "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ ]] || [[ ! "$amount" =~ ^[0-9]+$ ]] || (( 10#$amount <= 0 )); then
            echo "Error: Invalid transaction row in '$filepath': ${tx_id},${category},${status},${amount}" >&2
            exit 1
        fi

        total_tx=$(( total_tx + 1 ))
        cat_tx["$category"]=$(( ${cat_tx["$category"]:-0} + 1 ))

        if [[ "$status" == "APPROVED" ]]; then
            approved_volume=$(( approved_volume + 10#$amount ))
            cat_approved["$category"]=$(( ${cat_approved["$category"]:-0} + 10#$amount ))
        elif [[ "$status" == "FLAGGED" || "$status" == "DECLINED" ]]; then
            total_issues=$(( total_issues + 1 ))
            cat_issues["$category"]=$(( ${cat_issues["$category"]:-0} + 1 ))
        fi

        if (( 10#$amount > high_value_limit )); then
            high_value_tx=$(( high_value_tx + 1 ))
        fi
    done < "$filepath"
done

echo "# Payment Ledger Audit Report"
echo "-Maintainer ID: ${maintainer_id}"
echo "-Total Transactions: ${total_tx}"
echo "-Approved Volume: \$${approved_volume}"
echo "-Flagged or Declined: ${total_issues}"
echo "-High-Value Transactions (>${high_value_limit}): ${high_value_tx}"
echo ""
echo "## Breakdown by Category"

if (( ${#cat_tx[@]} > 0 )); then
    for category in "${!cat_tx[@]}"; do
        tx_count="${cat_tx["$category"]}"
        approved="${cat_approved["$category"]:-0}"
        issues="${cat_issues["$category"]:-0}"
        badge="[CLEAR]"
        if (( issues > 0 )); then
            badge="[REVIEW]"
        fi
        echo "-${category}: ${tx_count} transactions (\$${approved} approved, ${issues} issues) ${badge}"
    done | LC_ALL=C sort
fi
CARD_NUMBER=4111-2222-3333-4444
