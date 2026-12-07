#!/bin/bash
# =============================================================================
# BioWatch — shared helpers for bin/run_biowatch.sh and bin/run_specialized.sh
#
# Expects these already set by the caller before sourcing: REPO_DIR, LOG, CLAUDE
# =============================================================================

BIOWATCH_ALLOWED_TOOLS="WebSearch,WebFetch,Write,Read,Glob,mcp__plugin_bio-research_biorxiv__search_preprints,mcp__plugin_bio-research_biorxiv__get_preprint,mcp__plugin_bio-research_biorxiv__search_published_preprints,mcp__plugin_bio-research_pubmed__search_articles,mcp__plugin_bio-research_pubmed__get_article_metadata,mcp__plugin_bio-research_pubmed__find_related_articles,mcp__plugin_bio-research_pubmed__lookup_article_by_citation,mcp__plugin_bio-research_consensus__search"

ts() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" | tee -a "$LOG"; }

# Commits the given paths and pushes to both remotes, so the vault stays
# current without a manual commit step. $1 = Conventional Commits subject
# line, remaining args = paths to stage. The commit happens even if a later
# push fails, so nothing generated is lost — a failed push just gets retried
# (ordinary `git push`) on the next run.
commit_and_push() {
    local subject="$1"; shift
    cd "$REPO_DIR"

    git add "$@"
    if git diff --cached --quiet; then
        ts "Nothing to commit"
        return 0
    fi

    if ! git commit -m "$subject

Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>" >> "$LOG" 2>&1; then
        ts "ERROR: git commit failed"
        return 1
    fi
    ts "Committed: $subject"

    if ! git push origin main >> "$LOG" 2>&1; then
        ts "ERROR: push to origin failed"
        return 1
    fi
    if ! git push upstream main >> "$LOG" 2>&1; then
        ts "ERROR: push to upstream failed"
        return 1
    fi
    ts "Pushed to origin and upstream"
}

# Creates a Google Calendar event reporting a run's outcome, so a glance at
# the calendar says whether it worked without opening logs or Obsidian.
# Best-effort: a failed notification is only logged, never allowed to fail
# the run it's reporting on.
notify_calendar() {
    local status="$1" detail="$2" title
    if [[ "$status" == "success" ]]; then
        title="BioWatch: success"
    else
        title="BioWatch: fail"
    fi
    local prompt="Create one event on my primary Google Calendar: title '$title', starting 1 minute from now, lasting 5 minutes, description '$detail'. Show it as free, no email reminder, just a popup reminder at 0 minutes. Create it directly, don't ask anything first."
    if ! "$CLAUDE" --allowedTools "mcp__claude_ai_Google_Calendar__create_event" -p "$prompt" >> "$LOG" 2>&1; then
        ts "WARNING: calendar notification failed (status=$status)"
    fi
}
