---
type: users
updated: 2026-12-07
---

# BioWatch — registered users

The namespace each person's own tags use (see
`howto/personal-tags-and-specialized-requests.md`): `#<name>/<word>` for a personal
tag, `#<name>/TOSEARCH` for a specialized-search request. `<name>` here is exactly
that string — lowercase, no spaces — and also the name of their folder under
`specialized_findings/`.

A `#<name>/...` tag whose `<name>` is **not** listed below isn't a recognized
namespace — treat it as an ordinary stray/garbage tag, not something to protect.

| `<name>` | Full name | GitHub | `specialized_findings/` |
| :--- | :--- | :--- | :--- |
| `eve` | Eve Zeyl Fiskebeck | [@evezeyl](https://github.com/evezeyl) | `specialized_findings/eve/` |
| `thomas` | *(fill in surname)* | *(fill in GitHub handle)* | `specialized_findings/thomas/` |
| `hakon` | *(fill in surname)* | *(fill in GitHub handle)* | `specialized_findings/hakon/` |

## Adding a new colleague

One commit, both parts together:

1. Add a row above — short, lowercase, unambiguous; this exact string is what
   everyone types after `#` in their tags.
2. Create their folder: `specialized_findings/<name>/.gitkeep`.

That's the whole onboarding step — see
`howto/personal-tags-and-specialized-requests.md` for what the namespace is then
used for.
