# Echoes vNext — Dev Structure

- `core/`: deterministic simulation, services, flow and encounter state machines, save. No UI dependencies.
- `ui/`: renders snapshots and emits actions. It never reads sim state.
- `data/`: JSON configs. `balance.json` holds all tuning values.
- `tests/`, `tools/`: test suites and investigation probes.
- `docs/`: design canon, systems inventory (`MEMORY.md`), lessons, story records.

Rules for changes: `AGENTS.md`. Contracts (flow, snapshots, save, logging, economy): `CONVENTIONS.md`.

## Saves

One save slot forever, at `user://saves/slot_01.json`. Summoning (paid or starter) saves at once, so a summon cannot be rerolled.

## Debug Panel (F1)

Developer tool only. Its commands are logged as `debug.cmd.*`, outside simulation time. They must not advance the simulation tick or add non-deterministic behaviour. Seed commands exist only here. Read `core/runtime/controllers/DebugController.gd` and `ui/AppRoot.gd` for the command list.
