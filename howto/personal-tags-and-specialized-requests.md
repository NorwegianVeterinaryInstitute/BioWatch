# Personal tags and specialized-search requests

The scout's own tags (`TAG_VOCABULARY.md`) are shared and fixed — good for finding
things by topic, but they're the agent's view, not yours. This is how you make a
report yours: your own curation markers, and a way to ask for a deeper look at
something, without either getting overwritten or silently lost on the next
regeneration.

## Registering yourself

One-time, in `USERS.md`: add a row with your `<name>` (lowercase, no spaces — this
exact string is what you type after `#`), and create your own folder,
`specialized_findings/<name>/.gitkeep`. Both in the same commit. That's the whole
setup.

## Personal tags — `#<name>/<word>`

Tag any entry with `#<your-name>/<word>` on the same bullet line as the vocabulary
tags, e.g.:

```
- **SomeTool** (Release Date: 2026-11-20) #amr #one-health #thomas/biocide-followup
```

This is permanently yours. Nobody — not me, not the scout agent, not a future
regeneration — removes or rewrites it. Use whatever word you want; it doesn't need
to be in `TAG_VOCABULARY.md`. Obsidian's Tag pane shows it nested under your name
(`thomas > biocide-followup`), so you can browse your own flags at a glance, and so
can everyone else — this is about individual curation on shared reports, not a
private note.

If the same word keeps turning up across several entries *and* several colleagues
independently, that's a sign it might deserve to become a real vocabulary tag —
open a GitHub issue proposing it (see `.claude/RULES.md`). Nothing is promoted
automatically; a tag audit (manual for now) just surfaces the candidates.

## Specialized-search requests — `#<name>/TOSEARCH`

When something deserves a dedicated, narrower search rather than just a personal
flag, tag it `#<your-name>/TOSEARCH` and add a child bullet describing what you
actually want searched:

```
- **SomeTool** (Release Date: 2026-11-20) #amr #one-health #thomas/TOSEARCH
    - Links: ...
    - Function: ...
    - Specialized request: dig into biocide-resistance crossover for this gene
      family specifically, long-read assemblies only, last 6 months.
```

**This never runs by itself.** No scheduled job scans for `TOSEARCH` tags — on
purpose. The request text sits in a shared, git-tracked file; if something
automatically read it and fed it to an agent unattended, anyone who can write to the
repo could embed harmful instructions in a tag and have them executed with real
push/calendar/web-access permissions. So running a request is always a deliberate,
manual step, by whoever has repo access and has actually read the request first —
you, a colleague, or asking me to do it. The text is data to read and judge, never
something to blindly execute.

### Running a request

```bash
bin/run_specialized.sh <name> <slug> <request-text-file> [period_from] [period_to] [source_file]
```

- `<name>` — must already be a row in `USERS.md`.
- `<slug>` — short, lowercase, hyphenated (becomes part of the filename).
- `<request-text-file>` — a plain-text file with the narrowing instructions (can
  just be the "Specialized request:" line copied out).
- `source_file` (optional) — the report carrying the `#<name>/TOSEARCH` tag. If
  given, once the run succeeds that tag flips to `#<name>/SEARCH_DONE` with a link
  to the new report, and the new report gets a one-line backlink to where it was
  requested — both directions stay connected.

It reuses `AGENT_INSTRUCTIONS.md` and `TAG_VOCABULARY.md` as-is (same quality
filters, same output format, same tool list) — only the focus narrows, same as any
other specialized run (see `howto/specialized-query-example.md`). Output lands in
`specialized_findings/<name>/`, committed and pushed to both remotes, same as the
biweekly run.

**Anyone can run this with their own `claude` and their own bio-research/Google
Calendar connectors** — Thomas running it on his own machine behaves identically to
Eve running it on hers; nothing here is specific to one person's setup.

### When it's done

The tag itself tells you: `#thomas/TOSEARCH` on an entry means still open;
`#thomas/SEARCH_DONE → [[specialized_findings/thomas/...]]` means handled, with a
direct link to the write-up. Nobody needs to remember to go check — the Tag pane or
a quick grep for `TOSEARCH` across the vault shows exactly what's still outstanding.
