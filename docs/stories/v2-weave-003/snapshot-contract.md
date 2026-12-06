# V2-WEAVE-003 — snapshot contract (step 5)

Status: built and tested (`tests/ReserveSnapshotTests.gd`). Additive only: no old key is removed or renamed.
`snapshot.actions` is unchanged (slot-keyed Dictionary). Step 7 adds one dispatched action, `sanctum.thread.events_seen` (see below); it is not in `snapshot.actions`. Builders are pure: no save write, no RNG, no time.
Source of every Thread entry: `ThreadService.reserve_view` (`core/progression/ThreadService.gd`). The last-step rule exists once: `ThreadService.loose_step`; `advance_reserve_loose` uses the same helper for `coming_undone`.

Thread entry (shown in the lists below): `{ id, virtue, quality_tier, arrived_seq }`. `arrived_seq` (int) is the stable key for UI state: the UI keys rows by `arrived_seq`, not by `id`, because an `id` can be reused after a weave (D-36). The UI must not show either to the player. Loose entries add `step`. Lists are oldest first (by `arrived_seq`).

## Sanctum snapshot (`data`) — `SanctumSnapshotBuilder.build`

| Key | Type | Meaning | Source | Read by (today) |
|---|---|---|---|---|
| `thread_held` | Array[{id, virtue, quality_tier, arrived_seq}] | Held Threads, oldest first | `ThreadService.reserve_view` | none yet (UI step 7) |
| `thread_loose` | Array[{id, virtue, quality_tier, arrived_seq, step}] | Loose Threads, oldest first. `step` is `"loose"` or `"last_step"` | `reserve_view`, `loose_step` | none yet (UI step 7) |
| `a_thread_is_loose` | bool | True while any Thread is loose. Derived, read-only. Seam for SANCTUM-004/005 | `reserve_view` | none yet |
| `thread_forgiven_used` | bool | The one forgiveness (D-35) has happened | `sanctum.first_loose_used` | none yet (UI step 7) |
| `thread_last_forgiven` | Dictionary | Last ledger entry with `forgiven: true` (`thread_id, virtue, quality_tier, arrived_seq, trigger_id, t, echo_ids, forgiven`), or `{}` | `ThreadService.last_forgiven` (ledger) | none yet (UI step 7) |
| `thread_unseen_events` | Array[{thread_id, arrived_seq, virtue, quality_tier, forgiven, t}] | Ledger entries after `sanctum.thread_events_seen`, oldest first. Real losses (`forgiven: false`) and forgiven entries both appear. Copies (no alias of the save). `arrived_seq` is the ledger value (int; -1 if the ledger entry has none). Empty when all are seen (D-37) | `ThreadService.unseen_events` | none yet (UI step 7) |
| `thread_reserve_cap` (existing) | int | Real cap. Already the cap value (not a new key) | `ThreadService.cap_for` | `SanctumScreen.gd:348` |
| `thread_reserve` (existing, unchanged) | Array[{virtue, quality_tier}] | ALL Threads, held and loose, oldest first. No `id` | builder | `SanctumScreen.gd:346`, `_rebuild_thread_reserve` (516-535) |
| `actions["nav.weaving_rite"].disabled` (existing) | bool | True when HELD count is 0 | `reserve_view.held_count` | `SanctumScreen` nav |

## Realm Select snapshot (`data`) — `FlowRealmSelectState.enter`

| Key | Type | Meaning | Source | Read by (today) |
|---|---|---|---|---|
| `thread_count` (existing) | int | FULL count: all Threads, held and loose (D-33d) | `reserve_view.all_count` equals store size | Realm Select screen (not read in `ui/` today) |
| `thread_held_count` | int | Held Threads | `reserve_view` | none yet |
| `thread_loose_count` | int | Loose Threads | `reserve_view` | none yet |
| `thread_cap` | int | Real cap | `ThreadService.cap_for` | none yet |
| `a_thread_is_loose` | bool | Same fact as in the Sanctum | `reserve_view` | none yet |
| `last_threads_result` | Dictionary | Facts about the most recent Realm payout, read from the CURRENT reserve (see below) | builder | none yet |
| `last_threads_earned` (existing, unchanged) | Array[Thread dict] | Raw Threads of the latest payout | `flow_ctx.last_realm_threads_earned` | none (no `ui/` reader found) |

`last_threads_result` keys:

| Key | Type | Meaning |
|---|---|---|
| `earned_count` | int | Number of Threads in the latest payout |
| `entered_held` | Array[{id, virtue, quality_tier, arrived_seq}] | Earned Threads that are held now |
| `entered_loose` | Array[{id, virtue, quality_tier, arrived_seq, step}] | Earned Threads that are loose now |
| `reserve_full` | bool | Held count is at or above the cap |
| `decision` | String | `"weave_one"` when `earned_count > 0`, `reserve_full` and a Thread is loose; else `"none"`. An enum token, not player text |

`decision` describes the latest payout only; the persistent state is `a_thread_is_loose`.

An earned Thread that no longer exists (unravelled) is in neither list. A Thread promoted after the payout moves from `entered_loose` to `entered_held`, because the facts follow the current reserve.

## Seen events (D-37)

- Save field `sanctum.thread_events_seen` (int, default 0): how many ledger entries the player has seen. Repair: a wrong type becomes 0; a value above the ledger length (or below 0) is clamped to the ledger. An old save without the field gets 0, so its existing ledger entries show once as unseen.
- Action `sanctum.thread.events_seen` (owner `SanctumController.handle_thread_events_seen`; dispatched by the UI; no payload; not in `snapshot.actions`). It sets the seen count to the current ledger length. Idempotent. It requests one save only when the value changed. It runs no loss logic and changes no Thread. On the Sanctum it rebuilds the snapshot, so `thread_unseen_events` becomes `[]`.

## Weaving Rite snapshot additions (D-38, F-1)

| Key | Type | Meaning |
|---|---|---|
| `thread_loose` | Array[{id, virtue, quality_tier, arrived_seq, step}] | Same list and entry shape as the Sanctum `thread_loose`, oldest first |
| `thread_reserve_cap` | int | The real cap (`ThreadService.cap_for`) |

`thread_reserve` (held only) and `selected_thread_id` are unchanged. The server still refuses a loose Thread (D-04): `weave.select_thread`, `weave.begin_rite`, `get_candidates` and `apply_outcome`. A refused `weave.select_thread` returns the unchanged snapshot (clean denial, no save, `selected_thread_id` unchanged). The reason token is `thread_loose` (the id exists but is not held) or `thread_not_held` (no such id). It is carried in `FlowActionOutcome.error_code` and in the log line `weave.select_thread.denied` (`data.reason`). `dispatch` returns only the snapshot, so a UI that wants a "why not" message derives it from `thread_loose` and sends no action (D-38).

## Weaving Rite, order-free picks (D-52)

The Echo and the Thread are picked in any order. Both must be picked before Begin is enabled. No snapshot key is added or removed. Three values change.

| Key | Before | Now |
|---|---|---|
| `phase` | `echo_missing`, `thread_select`, `invitation`, `aftermath` | `select` (Echo or Thread missing), `invitation` (both picked), `aftermath` (`weave_resolution` not empty). Check order: aftermath, select, invitation. |
| `echo_candidates` | Filled only in `echo_missing` | Filled in every phase except `aftermath` (empty in `aftermath`) |
| `selected_thread_id` | Blank when no Echo was picked | Kept when the Thread is held, even with no Echo. Still blank when the Thread is not held. |

- `selected_echo` stays `{}` until an Echo in the roster is picked. An Echo not in the roster is blanked and does not blank the Thread.
- `cta.begin_rite.disabled` is true unless `phase` is `invitation`. It is also true while the rite is locked. `invitation_lines` is filled only in `invitation`.
- `weave.pick_echo`: an unknown Echo gives a denied outcome (`error_code` `echo_not_found`, log `weave.pick_echo.denied`). It changes no state and asks for no save. A valid pick keeps a held Thread.
- `weave.enter_rite`: ignored when the active snapshot is already the Weaving Rite. Entry from `weave.start_for_echo` seeds the Echo and clears the Thread.
- The rite opens in `select` with no held Threads (Begin disabled) and with only loose Threads.
- The UI rename is done: the UI reads `select`, `invitation` and `aftermath` only (D-52). The old names `echo_missing` and `thread_select` are gone.

## Not changed

- Weaving Rite snapshot (`FlowWeavingRiteState`): `thread_reserve` still lists HELD Threads only, with `id` (read by `WeavingRiteScreen.gd:132`). Each entry is `{id, virtue, quality_tier, arrived_seq}`; `arrived_seq` (int) is the same stable UI key as in the other Thread entries (D-36).
- Echo Party snapshot: `thread_count` is the HELD count (read by `EchoPartyScreen.gd:130`).
- Pending result card (`PendingResultService`, `thread_outcome.threads_earned`): unchanged. Realm completion lands on Realm Select, which carries the result facts.

## Not available (needs a decision or a save field)

- "Announced yet": now `sanctum.thread_events_seen` (D-37, above).
- Per-Thread `loose_ticks` is not exposed. Only the derived `step` is.
- Loss entries are projected only through `thread_unseen_events` (those not yet seen).
