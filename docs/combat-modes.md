# Combat Resolution Modes — Design Spec

> The seven combat resolution modes are one family under the `combat` parent. Constants + terse comments
> live in `core/state/encounter/EncounterResolutionModes.gd`; the **authored design mechanics** live here.
> All seven play on **irregular landscape boards** (reusing `StageTerrain`) sized/scaled by **realm
> completion order**. Killing all enemies is a win in every mode, except RECOVER and PROTECT
> (`all_enemies_defeated_wins` is false); ENDURE and the PURIFY_SHRINE rite count it only after the last arrival. Introduced/expanded by
> V2-STAGE-004 Phase 3 (sub-phases 3a → 3 → 3b → 3c).

| Mode (const = value) | Objective type | Sub-phase |
|---|---|---|
| `COMBAT` = "combat" | combat | 3a (already live) |
| `PURIFY_SHRINE` = "purify_shrine" | shrine | already live |
| `RECOVER` = "recover" | recover | 3 |
| `PROTECT` = "protect" | protect | 3 |
| `ENDURE` = "endure" | endure | 3 |
| `PURSUE` = "pursue" | pursue | 3b |
| `GUIDE_SPIRIT` = "guide_spirit" | guide/escort | 3c (live) |

## Mode mechanics (authored design canon)

- **COMBAT** — not wave-based; beat a set of enemies. **Win:** all enemies defeated.

- **ENDURE** (was `SURVIVAL`) — three attack phases, each followed by a survive phase; kill-all is **not** required. **Win:** at
  least one echo survives to the final round.

- **PURIFY_SHRINE** — a shrine sits at a random/hidden location; echoes must **first find** the hidden
  shrine, then protect it from enemy waves trying to destroy it. **Win:** shrine HP > 0 **and** ≥1 echo
  alive after all waves. Echoes with the right stats can **purify** (restore shrine health) as an action
  instead of attacking/defending — **only while the shrine is below 50% health**.
  The rules below are the live ones. The opening Realm (position 0), and a config without `rite_enabled`, keep
  the older live rule: a fixed drain each round, and a win only by the death of all enemies.
  - **Two wins:** the rite is complete (`rite_complete`), or all enemies are dead **after** the last wave has come.
    **Lose:** the shrine falls, checked before both wins, or all Echoes are dead. Both wins use the same reward rules.
  - **Rite:** a round adds 1 when a living party Echo is next to the shrine at its end. The length is
    `min(11, 6 + (position − 1 + roundi(t)) / 2)` rounds, t = the stage share. The count never goes back.
  - **Contested round:** enemies next to the shrine equal or outnumber the Echoes there. Two such rounds add 1
    (`contest_rounds_per_point`), and each Echo loses 2 morale. A **purify** action makes the round count in
    full, without the morale loss. The purifier gets the action only while the shrine is contested.
  - **Waves:** one at the end of every 4th round before the rite length, 1 enemy for each 2 Echoes (1 to 3, rounded
    up). The last wave comes 2 rounds after the rite length and is always the largest. Kills never move a wave.
  - **Strong enemies:** the start group has those of the Realm, as in the other modes. The last wave has its own.
    The Golem comes once, in the start group; the last wave of that fight is plain (`start_keeps_strong_units`).
  - **Movement:** the purifier starts next to the shrine and is the first anchor (`ProtectLineRules`). If it dies
    or refuses, the nearest Echo takes the place. The other Echoes go to the enemies. The enemies go to the shrine
    from round 1; a free enemy next to it stays on its cell and attacks it.
  - **Hold the line**, as in PROTECT below: the start enemies stand 5 cells from the shrine and the other Echoes start
    at most 5 cells from it. Each Echo holds one enemy next to it. The anchor attacks an enemy next to it or next to
    the shrine; a purify action that is ready comes first.
  - **Shrine health** at Realm positions 1 to 10: 200, 210, 220, 230, 240, 295, 350, 410, 465, 520
    (`shrine_hp_by_position`). No fixed drain and no fixed morale loss.

- **PROTECT** (was `PROTECT_TOTEM`) — like purify-shrine, but a **totem** that **can be carried (60% chance
  it is carryable)**. The carried totem **debuffs its holder**; specific classes/states **reduce the
  debuff**. Enemy waves try to destroy the totem, and **enemies can steal it — then deal double damage**.
  Reinforcements arrive at an interval (`reinforce_interval`, up to `reinforce_max_total`).
  A game of placement and defence. **Win:** totem has health **and** ≥1 echo alive after it was guarded
  for `duration_turns` consecutive rounds; killing all enemies does **not** win. After the stage there
  is a **chance the totem is rewarded to the player as an item** (V2-ITEM-002 seam).
  - **Hold the line** (`core/combat/ProtectLineRules.gd`): the start enemies stand `start_distance` (5) cells from
    the object. One Echo, the **anchor**, stays next to the object. While an enemy is within `engage_radius` (6)
    of the object, the other Echoes go to the enemies. With no enemy there, they stay near the object.
  - **Start cells:** the Echo nearest to the object is the anchor and starts next to it
    (`anchor_starts_at_object`). Every other Echo starts at most `line_start_distance` (5) cells from the object.
    An Echo takes the nearest legal free cell. A Temporary Ally keeps its place.
  - **Anchor:** the living party Echo nearest to the object, tie by id. It keeps the role until it dies or refuses.
    It attacks an enemy next to it or next to the object (`anchor_guards_object`). It ends each move next to the object.
    A stolen object has no anchor. A Temporary Ally or a spirit is never the anchor.
  - **Contact rule:** an enemy that starts its turn next to a living Echo must attack that Echo and does not move.
    Each Echo holds `enemies_held_per_echo` (1) enemy; the others are free. The carrier of the object is never held.
  - **Enemy at the object** (`enemy_strikes_object`): a free enemy next to the object stays on its cell. It attacks
    and does not fall back when it is hurt. The object is its most urgent target.
  - **Stolen object** (`chase_carrier`): the Echoes attack the carrier. They do not guard a cut-off place.
  - Object health: 100 at Realm position 1, plus 16 for each position.

- **PURSUE** (new, 3b) — a fleeing quarry (`FleeBehaviorModule`) runs from the party across a **4× long-dimension board** (randomised wide or tall per encounter seed; same `StageTerrain` organic rules). **No regular enemy group** spawns — the quarry is the only adversarial actor. The quarry wears a **gold diamond badge** overlay so it is immediately identifiable from regular echo/enemy tokens. The camera does not auto-follow the quarry. The quarry is a selection target: tap it to lock the camera on it. A drag or pinch pauses the lock for 3 s. The default camera is `FREE`. The quarry runs toward one gold **2×2 extraction area** near the edge farthest from its starting tile. Setup leaves one or two tiles of ground between the area and that edge. If terrain cuts off the route, setup adds a narrow bridge. The quarry chooses the cheapest reachable extraction tile and waits if actors block every route. PURSUE can end in a loss when the quarry finishes its activation in the extraction area or when the round limit expires.
  **Win:** contain it (hold an echo adjacent) for `contain_rounds` consecutive rounds before the escape window closes.
  **Lose:** window hits 0, quarry escapes off the far-end edge, or all echoes dead.

- **GUIDE_SPIRIT** / escort (new, 3c — **live as shipped**) — find a **NameBank-named spirit**
  (`is_spirit: true`), then either **protect it in place** or **escort it to a destination**. The mode
  (protect|escort) and whether the spirit **joins the battle** are each a **seeded 50/50** roll per
  encounter. When it joins, the spirit is a **fully-active ally** (driven by `BehaviorArbiter`) with a
  **75% outgoing-damage debuff** (`spirit_damage_mul` 0.75); a joined spirit is excluded from the
  `all_echoes_dead` check and its HP bar is not suppressed.
  - **Protect (guard-to-count):** a **skittish** spirit flees 1 deterministic step away when an enemy is
    within `skittish_radius` (3) and no echo is adjacent. **Win:** `guide_protect_counter ≥ duration_turns`,
    where the counter advances **only** on rounds a living echo is within `escort_radius` (2) of the living
    spirit and **never resets** — a bare round timer no longer wins, so the party must actually **reach and
    stay by** the spirit. On this win the final snapshot sets `guide_spirit_protected: true` — the **free-summon
    reward seam** (V2-ITEM-002; flag only, reward wiring deferred).
  - **Escort:** the spirit steps 1 cell/round via `StageTerrain.next_step` toward a **seeded random walkable
    edge destination** — but **only** once `escort_started` (a first-adjacency latch) AND a living echo is
    within `escort_radius`; it waits if the next cell is occupied by an enemy (a party Echo trades places
    with it). A spirit that **joined** the fight walks on its own turn to the destination, under the same
    two conditions; if a party Echo stands on the destination, it walks next to it and they trade places
    at the round end. **Win:** `destination_reached`
    (`spirit_escorted`), taking priority over `all_enemies_defeated`.
  - **Both:** spirit death → **immediate defeat** (`spirit_killed`, priority over the kill-win). The board is
    long/winding — `data.combat.board.guide_spirit_override.long_multiplier` (5.0), randomised wide or tall
    per encounter seed, scaled to realm completion order.

- **RECOVER** (new, 3) — a relic (`StructureActor`) is placed deep with enemies between. **Win:** hold an
  echo adjacent to the relic for `hold_rounds`. The count goes back to 0 when no Echo is next to the relic.
  While enemies next to the relic equal or outnumber the Echoes there, the count runs at half speed
  (`contest_rounds_per_point` 2: two such rounds add 1; 0 = no count). **Lose:** all echoes dead.
  Movement: the holder, or the only living Echo next to the relic, stays next to it. A holder away
  from the relic with no open way to it is not held to it. In RECOVER, PROTECT and GUIDE_SPIRIT a
  party Echo gets no engage goal toward an enemy with no open way, if another enemy has one
  (`CombatPressureService`).

## Surprise (unscouted approach)
On an **unrevealed** approach (`stage_context.encounter_approach.situation_was_revealed == false`), apply a
small **party-fear bump at combat start** (`data.combat.encounter_approach.surprise_fear`). It degrades
readiness/intent through existing fear mechanics — **no initiative re-sort** (readiness is computed once,
V2-COMBAT-001).

## Standoff and last stand
A fight with no damage and no new board state for `data.combat.stalemate.no_progress_round_limit` rounds ends as a
standoff. In COMBAT, a badly hurt fighter can step back or wait. After
`stalemate.last_stand_streak` (3) such rounds, both sides must go forward and fight until damage occurs
("last stand"). Fear, refusal and the retreat button do not change. Thus a fight in which fear makes the
Echoes refuse can still end as a standoff. The last stand cannot start in ENDURE: the countdown makes each
board state new. That is correct, because an ENDURE fight ends by its own clock. Contract: `CONVENTIONS.md`,
"CombatState".

## Who a fighter goes to
These rules are for both sides in every mode (`CombatPressureService`, `LiveMovementContextService`).
1. A fighter that can attack an enemy in this activation, from its cell or after its move, does not go to an enemy
   that it cannot attack yet.
   Exception: its duty. An Echo leaves for an enemy next to the relic, object or spirit, if no enemy that it can
   attack is next to it.
2. If a fighter has no way toward its first enemy, it goes to the nearest enemy (by walking distance) that it can
   reach.
3. If it can reach no enemy, it moves up behind the fighter in its way. It never takes a detour for this.
4. A fighter that can attack and closes the only way of a friend behind it takes one step to another cell from
   which it can attack the same enemy, if there is one.
Rules 2 to 4 are not for an Echo that must stay at the relic or object, for an escort inside its radius, or for a
spirit. A place without a free cell next to an enemy still has waiting fighters.

## Tuning
Per-mode tuning lives in `balance.json → data.combat.objective_modes.<mode>` (read by resolution mode at
encounter start; a populated `ObjectiveModel.params` overrides it), with values scaling by realm completion
order. From the player's first Realm after the opening Realm, `data.combat.realm_growth` replaces
some of these values and sets the enemy level, count and types by Realm position (1 to 10, in any
Realm order). `realm_growth.guide_spirit_growth` false keeps the old enemy count and level 1 in GUIDE_SPIRIT, until the
new Escort rules are built. PROTECT without its `reinforce_*` keys has no arrivals. Two changes have no old path and no switch:
progress by walking distance (`MovementOptionService._route_field`) and the ENDURE attacks and survive phases. See "Realm growth" in `CONVENTIONS.md`. Board size/shape comes from `StageTerrain` + `data.stages.map_shape.by_virtue` + `data.combat.board`
(side by Realm position, 13 to 28, shaped by the Realm design; see "Irregular combat boards" in `CONVENTIONS.md`).
