# Story Backlog — Echoes vNext V2

**Source:** the backlog CSV in `docs/` (`Echoes vNext V2 Story Backlog d3dc9cb421e944fc9229238474907ed6_all.csv`). Notion is the live copy. The CSV is a lookup table: one line per story, no page text. It can lag Notion. Check Notion when status matters, and for exit criteria, definition of done, repo evidence and summary. Notion IDs: see `docs/MEMORY.md`.

**Claude Code:** the skill `echoes-backlog` points here. **Codex / any agent:** read the CSV with the steps below.

## When to read this file
- Look up a story, its wave, its order, or its dependencies. Exit criteria are in Notion, not in the CSV.

## How to read the CSV
- Read the row count from the CSV. Do not quote a fixed count.
- Columns: `Order`, `Code`, `Status`, `Priority`, `Wave`, `Horizon`, `Prefix`, `Type`, `Spec State`, `Area`, `Epic`, `Dependencies`, `Legacy Source`, `Story`. Rows are sorted by `Code`, then `Order`. `Story` is the one-sentence description.
- `Status` is Done, Ready, Draft or Superseded. Superseded rows keep older information. For the current story, filter `Status != Superseded`. One `Code` can appear on several rows.
- `Order` rises within a wave. Waves: Foundation, Alignment, Expansion, Full Game.
- `Code` is `V2-<AREA>-nnn`. `MIG` in a code is `MIGRATION` in `Prefix`. List the other prefixes from the CSV: read the distinct `Prefix` values.
- Exit criteria, definition of done, repo evidence, source GDD and summary are not in the CSV. Read them from the Notion row.

## Related files
- `docs/v2-migration-map.md` — read before any Alignment story
- `docs/CONTEXT.md` — migration state summary
