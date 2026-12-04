# V2-WEAVE-003 — snapshot contract (step 5)

Status: built and tested (`tests/ReserveSnapshotTests.gd`). Additive only: no old key is removed or renamed.
`snapshot.actions` is unchanged (slot-keyed Dictionary, no new action). Builders are pure: no save write, no RNG, no time.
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

## Not changed

- Weaving Rite snapshot (`FlowWeavingRiteState`): `thread_reserve` still lists HELD Threads only, with `id` (read by `WeavingRiteScreen.gd:132`). Each entry is `{id, virtue, quality_tier, arrived_seq}`; `arrived_seq` (int) is the same stable UI key as in the other Thread entries (D-36).
- Echo Party snapshot: `thread_count` is the HELD count (read by `EchoPartyScreen.gd:130`).
- Pending result card (`PendingResultService`, `thread_outcome.threads_earned`): unchanged. Realm completion lands on Realm Select, which carries the result facts.

## Not available (needs a decision or a save field)

- "Announced yet" for the forgiven fact: no save field exists. UI step 7 needs one, or may announce from the advance result when SANCTUM-004 wires the clock.
- Per-Thread `loose_ticks` is not exposed. Only the derived `step` is.
- Loss entries (`forgiven: false` in the ledger) are not projected. Only the forgiven fact is.
