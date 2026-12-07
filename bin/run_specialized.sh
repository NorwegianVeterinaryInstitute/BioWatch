#!/bin/bash
# =============================================================================
# BioWatch — run a specialized search (always by hand)
#
# This is never triggered automatically by a tag. A `#<name>/TOSEARCH` tag
# plus a "Specialized request:" line in a report is a REQUEST someone has to
# read and decide to run — exactly this command, run deliberately by a person
# with repo access. The request text below is pasted into the agent prompt as
# the normal "narrow focus" instructions (see howto/specialized-query-example.md)
# — that's expected, not a risk, because a human already read it and chose to
# run it. What this script (and bin/run_biowatch.sh) never does is read tag
# text out of the vault unattended and act on it on its own.
#
# Usage:
#   bin/run_specialized.sh <name> <slug> <request-text-file> \
#       [period_from] [period_to] [source_file]
#
#   <name>              a row in USERS.md (lowercase; matches the tag
#                       namespace, e.g. #thomas/TOSEARCH -> thomas)
#   <slug>              short, lowercase, hyphenated topic for the filename
#   <request-text-file> a plain-text file with the narrowing instructions
#   period_from/to      default: 28 days ago -> today
#   source_file         optional, relative to repo root: a report carrying
#                       the `#<name>/TOSEARCH` tag this run resolves. If
#                       given, on success that tag flips to
#                       `#<name>/SEARCH_DONE` with a link to the new report,
#                       and the new report gets a one-line backlink to it.
#
# Example:
#   bin/run_specialized.sh thomas amr-biocide /tmp/request.txt \
#       2026-11-01 2026-12-07 automated_findings/20261207.md
# =============================================================================
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

NAME="${1:?Usage: bin/run_specialized.sh <name> <slug> <request-text-file> [period_from] [period_to] [source_file]}"
SLUG="${2:?missing slug}"
REQUEST_FILE="${3:?missing request-text-file}"
PERIOD_FROM="${4:-$(date -d '28 days ago' '+%Y-%m-%d')}"
PERIOD_TO="${5:-$(date '+%Y-%m-%d')}"
SOURCE_FILE="${6:-}"

USERS_FILE="$REPO_DIR/USERS.md"
INSTRUCTIONS="$REPO_DIR/AGENT_INSTRUCTIONS.md"
VOCABULARY="$REPO_DIR/TAG_VOCABULARY.md"
CHECKLIST="$REPO_DIR/REVIEW_CHECKLIST.md"
OUTPUT_DIR="$REPO_DIR/specialized_findings/$NAME"
LOG_DIR="$HOME/logs/biowatch"
CLAUDE="${CLAUDE:-$HOME/.local/bin/claude}"

if ! grep -qF "| \`$NAME\` |" "$USERS_FILE"; then
    echo "ERROR: '$NAME' is not a registered name in USERS.md — add it there first." >&2
    exit 1
fi
if [[ ! -f "$REQUEST_FILE" ]]; then
    echo "ERROR: request file not found: $REQUEST_FILE" >&2
    exit 1
fi

mkdir -p "$LOG_DIR" "$OUTPUT_DIR"
LOG="$LOG_DIR/specialized_$(date '+%Y%m%d_%H%M%S').log"
source "$REPO_DIR/bin/lib.sh"

ts "=== Specialized run: $NAME / $SLUG ($PERIOD_FROM -> $PERIOD_TO) ==="

if ! sync_before_run; then
    notify_calendar "fail" "specialized/$NAME/$SLUG — could not sync with upstream before starting, see $LOG"
    exit 1
fi

FILENAME="${PERIOD_TO}_${SLUG}.md"
OUTPUT_FILE="$OUTPUT_DIR/$FILENAME"
STEM="specialized_findings/$NAME/${FILENAME%.md}"

if [[ -f "$OUTPUT_FILE" ]]; then
    echo "ERROR: output file already exists: $OUTPUT_FILE — pick a different slug." >&2
    exit 1
fi

BACKLINK_INSTRUCTION=""
if [[ -n "$SOURCE_FILE" ]]; then
    SOURCE_PATH="$REPO_DIR/$SOURCE_FILE"
    if [[ ! -f "$SOURCE_PATH" ]]; then
        echo "ERROR: source_file not found: $SOURCE_PATH" >&2
        exit 1
    fi
    OCCURRENCES=$(grep -oF "#$NAME/TOSEARCH" "$SOURCE_PATH" | wc -l)
    if [[ "$OCCURRENCES" -ne 1 ]]; then
        echo "ERROR: expected exactly one '#$NAME/TOSEARCH' in $SOURCE_FILE, found $OCCURRENCES — resolve by hand instead." >&2
        exit 1
    fi
    SOURCE_STEM="${SOURCE_FILE%.md}"
    BACKLINK_INSTRUCTION="
Right after the frontmatter, before the first heading, add one line:
Requested via #$NAME/TOSEARCH on [[$SOURCE_STEM]]."
fi

prompt="$(cat "$INSTRUCTIONS")

$(cat "$VOCABULARY")

## This run — complementary instructions (specialized)
- run_type: specialized
- period_from: $PERIOD_FROM
- period_to: $PERIOD_TO
- output_file: $OUTPUT_FILE
- Narrow focus (read this as the topic to search, nothing else):
$(cat "$REQUEST_FILE")
$BACKLINK_INSTRUCTION

The tag vocabulary above is pasted in full — pick entry tags from it directly.
Search thoroughly, then write the file to the exact output_file path above."

ts "Launching claude scout (specialized)..."
"$CLAUDE" --allowedTools "$BIOWATCH_ALLOWED_TOOLS" -p "$prompt" 2>&1 | tee -a "$LOG"
claude_exit=${PIPESTATUS[0]}

if [[ $claude_exit -ne 0 ]]; then
    ts "ERROR: claude exited with code $claude_exit"
    notify_calendar "fail" "specialized/$NAME/$SLUG — see $LOG"
    exit 1
fi
if [[ ! -f "$OUTPUT_FILE" ]]; then
    ts "ERROR: output file not created: $OUTPUT_FILE"
    notify_calendar "fail" "specialized/$NAME/$SLUG — see $LOG"
    exit 1
fi
ts "Scout complete: $OUTPUT_FILE"

if ! grep -qF "[[${FILENAME%.md}]]" "$CHECKLIST"; then
    printf -- '- [ ] [[%s]] — %s -> %s\n' "${FILENAME%.md}" "$PERIOD_FROM" "$PERIOD_TO" >> "$CHECKLIST"
    ts "Agent didn't add a checklist row — added one (fallback)"
fi

COMMIT_PATHS=("$OUTPUT_FILE" "$CHECKLIST")

if [[ -n "$SOURCE_FILE" ]]; then
    python3 -c "
import sys
path, name, stem = sys.argv[1], sys.argv[2], sys.argv[3]
text = open(path).read()
old = f'#{name}/TOSEARCH'
new = f'#{name}/SEARCH_DONE → [[{stem}]]'
assert text.count(old) == 1, 'expected exactly one occurrence'
open(path, 'w').write(text.replace(old, new, 1))
" "$SOURCE_PATH" "$NAME" "$STEM"
    ts "Flipped #$NAME/TOSEARCH -> #$NAME/SEARCH_DONE in $SOURCE_FILE"
    COMMIT_PATHS+=("$SOURCE_PATH")
fi

commit_and_push "docs(findings): add specialized report $NAME/${FILENAME%.md}" "${COMMIT_PATHS[@]}"
notify_calendar "success" "specialized/$NAME/$SLUG ($PERIOD_FROM -> $PERIOD_TO)"

ts "=== Done ==="
