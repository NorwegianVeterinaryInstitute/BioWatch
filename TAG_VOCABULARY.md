---
type: vocabulary
updated: 2026-11-09
---

# Tag vocabulary

The agent tags each tool/entry in a report with **2-3 tags, never more than 5**,
drawn only from this list — not invented freely. A fixed vocabulary keeps tags
mergeable in Obsidian's tag pane and in `in_vault_queries/` instead of fragmenting
(`AMR` vs `amr` vs `antimicrobial-resistance`).

Written as inline `#hashtags` directly under each entry (see `AGENT_INSTRUCTIONS.md`),
so they show up in Obsidian's tag pane/graph view and in Dataview queries against
`file.etags`.

## Topic (pick 1-2 — matches the focus areas in AGENT_INSTRUCTIONS.md)

`#disease-x` `#metagenomics` `#plm` `#assembly` `#annotation` `#evolution`
`#phylogenetics` `#comparative-genomics` `#variant-calling` `#amr` `#one-health`
`#emerging` `#cross-domain`

## Technical (pick 0-2)

`#nextflow` `#snakemake` `#python` `#r-lang` `#docker` `#webserver`

## Status (apply if it matches — doesn't need to displace a Topic/Technical tag,
but keep the total at 5 or under)

`#surveillance-ready` `#experimental`

## Adding a new tag

If nothing here fits a genuinely new topic, add it to this file first (in the right
section, lowercase, hyphenated) before using it — don't let the agent invent one
inline. Keeps this file the single source of truth for what a tag means.

## Personal tags — not part of this vocabulary

Besides the fixed tags above, each registered colleague (see `USERS.md`) has their
own tag namespace: `#<name>/<word>`. These are never invented, removed, or rewritten
by the scout agent, under any circumstances — see `AGENT_INSTRUCTIONS.md` →
"Personal tags" and `howto/personal-tags-and-specialized-requests.md` for the full
convention, including the reserved `TOSEARCH`/`SEARCH_DONE` status words that drive
a specialized-search request via `bin/run_specialized.sh`.

When the AI is the one choosing `<word>` for a personal tag (e.g. suggesting one for
a colleague), prefer reusing a word already in this vocabulary over inventing new
free text — keeps personal tags loosely aligned with the shared one. A colleague
typing their own tag by hand is free to use anything.

A personal-tag word that clearly recurs across several entries *and* several
colleagues is a candidate to promote into this vocabulary properly — open a GitHub
issue to propose it (see `.claude/RULES.md`). Nothing gets promoted automatically.
