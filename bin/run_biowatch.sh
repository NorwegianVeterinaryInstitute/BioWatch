#!/bin/bash
# =============================================================================
# BioWatch scout — scheduled run, with catch-up
#
# Default cadence: every 14 days. If the machine was off (vacation, outage),
# this catches up in proper 14-day windows — one report per missed cycle,
# each with correct period_from/period_to — rather than one oversized report
# spanning the whole gap.
#
# Override for an explicit one-off window (bypasses catch-up entirely):
#
#   BIOWATCH_FROM=2026-11-24 BIOWATCH_TO=2026-12-08 bash bin/run_biowatch.sh
#
# Reads the prompt from AGENT_INSTRUCTIONS.md so the prompt has one source of
# truth — editing that file changes what the next run does, nothing to keep in sync.
#
# For a one-off specialized run instead (not on this cadence), see
# bin/run_specialized.sh — always a manual, deliberate step, never scheduled.
# =============================================================================
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUTPUT_DIR="$REPO_DIR/automated_findings"
CHECKLIST="$REPO_DIR/REVIEW_CHECKLIST.md"
INSTRUCTIONS="$REPO_DIR/AGENT_INSTRUCTIONS.md"
VOCABULARY="$REPO_DIR/TAG_VOCABULARY.md"
LAST_RUN_FILE="$HOME/.local/share/biowatch_last_run"
LOG_DIR="$HOME/logs/biowatch"
CLAUDE="${CLAUDE:-$HOME/.local/bin/claude}"
CADENCE_DAYS="${BIOWATCH_CADENCE_DAYS:-14}"
MIN_DAYS="${BIOWATCH_MIN_DAYS:-13}"

mkdir -p "$LOG_DIR" "$OUTPUT_DIR"
LOG="$LOG_DIR/$(date '+%Y%m%d_%H%M%S').log"
source "$REPO_DIR/bin/lib.sh"

# Runs one cycle for the given window. Returns non-zero only on hard failure.
# Always notifies the calendar (success/fail) for an actual attempt — but not
# for the "already exists, skipping" case, since nothing happened there.
run_one_cycle() {
    local period_from="$1" period_to="$2"
    local filename output_file

    filename="$(echo "$period_to" | tr -d '-').md"
    output_file="$OUTPUT_DIR/$filename"

    if [[ -f "$output_file" ]]; then
        ts "Output file already exists: $output_file — skipping"
        return 0
    fi

    local result=0
    run_one_cycle_body "$period_from" "$period_to" "$filename" "$output_file" || result=1

    if [[ $result -eq 0 ]]; then
        notify_calendar "success" "$filename ($period_from -> $period_to)"
    else
        notify_calendar "fail" "$period_from -> $period_to — see $LOG"
    fi
    return $result
}

run_one_cycle_body() {
    local period_from="$1" period_to="$2" filename="$3" output_file="$4"
    local prompt claude_exit

    ts "Period: $period_from -> $period_to"
    ts "Output: $output_file"

    prompt="$(cat "$INSTRUCTIONS")

$(cat "$VOCABULARY")

## This run
- run_type: automated
- period_from: $period_from
- period_to: $period_to
- output_file: $output_file

The tag vocabulary above is pasted in full — pick entry tags from it directly,
there is no separate file to go read for this.

Search thoroughly, then write the file to the exact output_file path above."

    ts "Launching claude scout..."
    "$CLAUDE" --allowedTools "$BIOWATCH_ALLOWED_TOOLS" -p "$prompt" 2>&1 | tee -a "$LOG"
    claude_exit=${PIPESTATUS[0]}

    if [[ $claude_exit -ne 0 ]]; then
        ts "ERROR: claude exited with code $claude_exit"
        return 1
    fi
    if [[ ! -f "$output_file" ]]; then
        ts "ERROR: output file not created: $output_file"
        return 1
    fi

    ts "Scout complete: $output_file"

    # AGENT_INSTRUCTIONS.md tells the agent to append its own checklist row — this
    # is only a fallback in case it didn't, so a run is never silently dropped.
    if ! grep -qF "[[${filename%.md}]]" "$CHECKLIST"; then
        printf -- '- [ ] [[%s]] — %s -> %s\n' "${filename%.md}" "$period_from" "$period_to" >> "$CHECKLIST"
        ts "Agent didn't add a checklist row — added one (fallback)"
    else
        ts "Checklist row already present for $filename"
    fi

    commit_and_push "docs(findings): add automated report ending ${filename%.md}" \
        "$output_file" "$CHECKLIST"
}

ts "=== BioWatch scout starting ==="

if ! sync_before_run; then
    notify_calendar "fail" "could not sync with upstream before starting — see $LOG"
    exit 1
fi

if [[ -n "${BIOWATCH_FROM:-}" && -n "${BIOWATCH_TO:-}" ]]; then
    ts "Explicit window — single run, no catch-up"
    run_one_cycle "$BIOWATCH_FROM" "$BIOWATCH_TO"
    exit $?
fi

if [[ -f "$LAST_RUN_FILE" ]]; then
    CURSOR=$(cat "$LAST_RUN_FILE")
else
    CURSOR=$(date -d "$CADENCE_DAYS days ago" '+%Y-%m-%d')
    ts "No previous run found. Defaulting start to $CURSOR"
fi

TODAY=$(date '+%Y-%m-%d')
RAN_ANY=0

while true; do
    DAYS_SINCE_CURSOR=$(( ($(date -d "$TODAY" +%s) - $(date -d "$CURSOR" +%s)) / 86400 ))
    if (( DAYS_SINCE_CURSOR < MIN_DAYS )); then
        if (( RAN_ANY == 0 )); then
            ts "Skipping: last run was $DAYS_SINCE_CURSOR days ago ($CURSOR). Need $MIN_DAYS+."
        else
            ts "Caught up to $CURSOR — next cycle not due yet."
        fi
        break
    fi

    PERIOD_FROM="$CURSOR"
    PERIOD_TO=$(date -d "$CURSOR + $CADENCE_DAYS days" '+%Y-%m-%d')
    # Don't create a window reaching into the future.
    if [[ "$(date -d "$PERIOD_TO" +%s)" -gt "$(date -d "$TODAY" +%s)" ]]; then
        PERIOD_TO="$TODAY"
    fi

    run_one_cycle "$PERIOD_FROM" "$PERIOD_TO"
    RAN_ANY=1

    CURSOR="$PERIOD_TO"
    echo "$CURSOR" > "$LAST_RUN_FILE"
    ts "Updated last-run to $CURSOR"
done

ts "=== Done ==="
