# Art list for the new fights

Status: PROPOSED, 2027-01-02. Owner: the art thread "Global - Art for Echoes". This list belongs to the balance work (start places, shrine, Charge, relic, bosses). It is separate from `docs/stories/v2-bond-004/art-list.md`.
No picture is made yet, and no game file is changed. Jeff makes the pictures and approves each one before it goes into `assets/`.

## 1. What to make, and when

Only number 1 is needed for the first build. Until it is ready, the game shows a simple drawn shape.

| # | File | What it shows | When | Size in the game |
|---|---|---|---|---|
| 1 | `entry_waymarker_v01` | Waymarker post with the dark knot | NOW: first build | 256x256, anchor (128, 208) |
| 2 | `entry_empty_house_v01` | Empty house | When a Realm needs it | 256x256, anchor (128, 208) |
| 3 | `entry_broken_bridge_v01` | End of a broken bridge | When a Realm needs it | 256x256, anchor (128, 208) |
| 4 | `shrine_v01` | Shrine, as the fight starts | With the rite | 256x256, anchor (128, 208) |
| 5 | `shrine_weak_v01` | Shrine, weak | With the rite | 256x256, anchor (128, 208) |
| 6 | `shrine_restored_v01` | Shrine, restored | With the rite | 256x256, anchor (128, 208) |
| 7 | `charge_v01` | The Charge | With the fight for the Charge | 256x256, anchor (128, 208) |
| 8 | `charge_damaged_v01` | The Charge, damaged | With the fight for the Charge | 256x256, anchor (128, 208) |
| 9 | `relic_ground_v01` | Relic, lying on the ground | With the relic fight | 256x256, anchor (128, 208) |
| 10 | `relic_carried_v01` | Relic, on the front of a token | With the relic fight | 64x64, centred |
| 11 | `echo_kneel_rite_pose_v01` | Echo that kneels for the rite | When the Echoes get real art | Set with the character art |
| 12 | `echo_carry_relic_pose_v01` | Echo with the relic in both arms | When the Echoes get real art | Set with the character art |
| 13 | `boss_great_brute_idle_v01` | Great Brute, standing (Vale of Dust) | With the boss story | 384x384, anchor (192, 304) |
| 14 | `boss_great_brute_stomp_v01` | Great Brute, ready to stomp | With the boss story | 384x384, anchor (192, 304) |
| 15 | `boss_hollow_golem_idle_v01` | Hollow Golem, standing (Ashen Hollow) | With the boss story | 384x384, anchor (192, 304) |
| 16 | `boss_hollow_golem_strike_v01` | Hollow Golem, ready to strike a line | With the boss story | 384x384, anchor (192, 304) |
| 17 | `cue_root_line_v01` | Roots that break through one tile | With the boss story | 256x256, anchor (128, 208) |

The game draws these parts itself, so they need no picture: the light and dark start edges, worn ground, tracks, warm light, dust, the moving cloth strips on the waymarker, the cloth, thread and words of the rite, the knots on the shrine, the dark strike tiles and all tokens.

## 2. Style references

The approved game art comes first. Concept art is only used where the game has no art yet.

| Reference | File | Take this from it |
|---|---|---|
| Red clay tile | `docs/concept_art/hazards/base-tiles-gouache/base-tile-gouache.png` | Paint, light edges, broad planes, camera |
| Root tile | `docs/concept_art/hazards/aligned-tiles/palm-root-trap.png` | Roots and pale straw-gold on red clay |
| Cracked tile | `docs/concept_art/hazards/aligned-tiles/ground-that-gives-way-v2.png` | Cracks and broken edges |
| Wool ball, knotted | `assets/ui/thread/ball_loose_compromised.png` | Thick outline, strands, a hard knot |
| Wool ball, clean | `assets/ui/thread/ball_ready_clean.png` | Thick outline, neat winding |
| Wool ball, broken | `assets/ui/thread/ball_loose_broken.png` | Torn and cut fibre |
| Rope and tassel | `assets/ui/thread/rope.png`, `assets/ui/thread/tassel.png` | Rope and tassel build |
| Gate sign | `assets/ui/stage_stop_glyphs/stop_held_up.png` | Simple shape, ochre gold, dark brown |
| Fight board, concept | `docs/concept_art/combat/actors_objects_storybook_board_v02.png` | Shape of the shrine, Charge, relic and Vale Brute only |
| Echo bodies, concept | `docs/concept_art/character_bases/echo_body_bases_neutral_v01_approved.png`, `docs/concept_art/character_bases/starter_echo_unsettled_style_reference_v01_approved.png` | Echo bodies, because the game has no Echo art yet |

The wool balls are grey in the files, because the game gives them their colour. Take their line and fibre, not their grey.
The large clay tiles and the root and cracked tiles are only in Jeff's main checkout (`~/Sites/echoes-vnext`), not in git. The small versions that the game uses are in `assets/sanctum/tiles/`.

**Approved status of the references.** Wool balls, rope, tassel, gate sign and the board tiles are in the game. The other packed-clay tiles in `docs/concept_art/sanctum/tiles/approved/` belong to the Sanctum and are orange, so the fight pieces do not use them.

## 3. Rules for every picture

1. **Scale.** One tile is 128 px wide in the game and 512 px wide in the picture. Make the picture large, then scale it to 25 percent.
2. **Place.** The point where the object touches the ground is at (512, 832) in a 1024 picture and at (768, 1216) in a 1536 picture.
3. **Background.** Plain dark teal #1F3A44. Remove it afterwards and check the edge for a teal line.
4. **Contrast.** The ground is red. Objects are pale straw-gold, cream, grey or near-black, never red-brown.
5. **Shape first.** Each state must be clear in grey. Colour is only the second sign.
6. **Extra states.** Make the first state, get it approved, and then edit that picture for the other states.

Reject a picture when it has thin ink lines inside the shapes, a shiny or 3D look, a ground shadow, a tile under it, a glow or ring, an Adinkra or invented symbol, or any writing.

## 4. Prompts

For each picture: load the input images in this order, paste the prompt, make four versions and pick one. Save it as `<file name>.png` and save the prompt next to it as `<file name>.prompt.txt`.

### 1. Waymarker post with the dark knot

- **File:** `entry_waymarker_v01`
- **When:** NOW: first build
- **Size in the game:** 256x256, anchor (128, 208)
- **Input images:** `docs/concept_art/hazards/base-tiles-gouache/base-tile-gouache.png`, `docs/concept_art/hazards/aligned-tiles/palm-root-trap.png`, `assets/ui/thread/ball_loose_compromised.png`, `assets/ui/stage_stop_glyphs/stop_held_up.png`

```
Create ONE hand-painted isometric game OBJECT, 1024x1024, centred with generous margins on a plain flat dark teal background #1F3A44. Meaning: A CORRUPTED WAYMARKER THAT CALLS ENEMIES. Match the input images as STYLE REFERENCE ONLY. From the red clay tile take the paint: matte gouache, broad hand-brushed planes, soft dry-brush grain, light edges on the top planes, no thin ink lines inside. From the wool ball take the outline and the fibre: one thick, slightly uneven dark contour around the whole subject (near #2A1A14) and clearly visible strands in every cord, rope and cloth. From the gate sign take the simplicity: few large shapes, rounded joins, readable when it is small. Same three-quarter isometric camera as the clay tile. The object stands on an invisible 2:1 diamond that is 512 px wide, with its centre at x 512, y 832. It does not reach outside that diamond at the foot. Silhouette: ONE thick, squat, leaning trunk that splits into a low, uneven fork like a Y, slightly top-heavy. The wood is pale straw-gold like the roots in the root tile (body #D9A45C, shade #8A5A2E), so that it stands out on red clay. In the fork sits ONE heavy ball of tightly wound near-black cord (#2A2A3A, light strands #6B6A78) with one hard knot and two short loose ends, built like the knotted wool ball. A small heap of packed dust #C8A55A lies at the foot. No hanging cloth, because the game draws moving cloth strips on top. No doorway, arch, portal, second post, canopy, wrapped cap, face or skull. Readable at 64 px by silhouette alone. No tile, no ground shadow, no neighbouring objects, no people, no Adinkra, no invented symbols, no writing, no glow, no outline ring, no gradients.
```

Check:
- The fork and the dark ball are clear at 64 px.
- It cannot be mistaken for the Charge (slim, upright, wrapped cap).
- There is no hanging cloth.

### 2. Empty house

- **File:** `entry_empty_house_v01`
- **When:** When a Realm needs it
- **Size in the game:** 256x256, anchor (128, 208)
- **Input images:** `docs/concept_art/hazards/base-tiles-gouache/base-tile-gouache.png`, `docs/concept_art/hazards/aligned-tiles/palm-root-trap.png`, `assets/ui/thread/ball_ready_clean.png`, `assets/ui/stage_stop_glyphs/stop_held_up.png`

```
Create ONE hand-painted isometric game OBJECT, 1024x1024, centred with generous margins on a plain flat dark teal background #1F3A44. Meaning: AN EMPTY HOUSE THAT ENEMIES COME OUT OF. Match the input images as STYLE REFERENCE ONLY. From the red clay tile take the paint: matte gouache, broad hand-brushed planes, soft dry-brush grain, light edges on the top planes, no thin ink lines inside. From the wool ball take the outline and the fibre: one thick, slightly uneven dark contour around the whole subject (near #2A1A14) and clearly visible strands in every cord, rope and cloth. From the gate sign take the simplicity: few large shapes, rounded joins, readable when it is small. Same three-quarter isometric camera as the clay tile. The object stands on an invisible 2:1 diamond that is 512 px wide, with its centre at x 512, y 832. It does not reach outside that diamond at the foot. Silhouette: ONE small, squat, one-room clay house with thick rounded walls and a sagging, uneven thatched roof that is broken in on one side. Walls of sandy clay #C89A62 with shade #7A4E30, clearly lighter than the red ground. Thatch of thick straw bundles #D9B45C with dark gaps #3D2817. ONE wide, low, plain opening in the front-left wall, filled with flat dark #2A1E14. One loose woven mat of thick strands hangs crooked from the top edge of the opening. No light inside, no door, no window, no figure in the opening, no smoke, no fire. Readable at 64 px by silhouette alone. No tile, no ground shadow, no neighbouring objects, no people, no Adinkra, no invented symbols, no writing, no glow, no outline ring, no gradients.
```

Check:
- It looks left behind, not haunted and not burned.
- The opening is one dark shape at 64 px.
- The house fits on one tile.

### 3. End of a broken bridge

- **File:** `entry_broken_bridge_v01`
- **When:** When a Realm needs it
- **Size in the game:** 256x256, anchor (128, 208)
- **Input images:** `docs/concept_art/hazards/base-tiles-gouache/base-tile-gouache.png`, `docs/concept_art/hazards/aligned-tiles/ground-that-gives-way-v2.png`, `assets/ui/thread/rope.png`, `assets/ui/stage_stop_glyphs/stop_held_up.png`

```
Create ONE hand-painted isometric game OBJECT, 1024x1024, centred with generous margins on a plain flat dark teal background #1F3A44. Meaning: THE END OF A BROKEN BRIDGE WHERE ENEMIES CLIMB UP. Match the input images as STYLE REFERENCE ONLY. From the red clay tile take the paint: matte gouache, broad hand-brushed planes, soft dry-brush grain, light edges on the top planes, no thin ink lines inside. From the wool ball take the outline and the fibre: one thick, slightly uneven dark contour around the whole subject (near #2A1A14) and clearly visible strands in every cord, rope and cloth. From the gate sign take the simplicity: few large shapes, rounded joins, readable when it is small. Same three-quarter isometric camera as the clay tile. The object stands on an invisible 2:1 diamond that is 512 px wide, with its centre at x 512, y 832. It does not reach outside that diamond at the foot. Silhouette: two short, thick wooden posts, one clearly lower than the other, with a stub of three wide planks between them that ends in a ragged, snapped edge toward the upper right. Wood #D9A45C with shade #8A5A2E and pale broken ends #F0DDB0. Two thick ropes are wound round the posts and built like the rope reference, in straw #CDB66A with dark gaps. One rope hangs loose over the broken edge and ends in a frayed tuft. The planks start at the centre of the diamond and point to the upper right, away from the camera. No water, no chasm, no complete bridge. Readable at 64 px by silhouette alone. No tile, no ground shadow, no neighbouring objects, no people, no Adinkra, no invented symbols, no writing, no glow, no outline ring, no gradients.
```

Check:
- The broken edge is clear at 64 px.
- It reads as a bridge, not as a fence.
- It can sit at the edge of an island.

### 4. Shrine, as the fight starts

- **File:** `shrine_v01`
- **When:** With the rite
- **Size in the game:** 256x256, anchor (128, 208)
- **Input images:** `docs/concept_art/hazards/base-tiles-gouache/base-tile-gouache.png`, `assets/ui/thread/ball_ready_clean.png`, `assets/ui/stage_stop_glyphs/stop_held_up.png`, `docs/concept_art/combat/actors_objects_storybook_board_v02.png`

```
Create ONE hand-painted isometric game OBJECT, 1024x1024, centred with generous margins on a plain flat dark teal background #1F3A44. Meaning: AN ANCESTRAL SHRINE THAT NEEDS CARE. Match the input images as STYLE REFERENCE ONLY. From the red clay tile take the paint: matte gouache, broad hand-brushed planes, soft dry-brush grain, light edges on the top planes, no thin ink lines inside. From the wool ball take the outline and the fibre: one thick, slightly uneven dark contour around the whole subject (near #2A1A14) and clearly visible strands in every cord, rope and cloth. From the gate sign take the simplicity: few large shapes, rounded joins, readable when it is small. Same three-quarter isometric camera as the clay tile. The object stands on an invisible 2:1 diamond that is 512 px wide, with its centre at x 512, y 832. It does not reach outside that diamond at the foot. Silhouette: a low, wide cloth canopy on two short, thick wooden posts over ONE large round clay vessel. Posts of straw-gold wood #D9A45C, shade #8A5A2E. The vessel is warm clay #C97A45 with one plain pale band #F0DDB0. The construction is the same as the shrine in the fight board concept picture. STATE: STANDING. The canopy hangs in a soft curve, in undyed cloth #E8D5B0 with visible weave. The mouth of the vessel is plain dark #3D2817. The base is clean. The cord along the canopy is bare, because the game draws the knots that count the rite. Readable at 64 px by silhouette alone. No tile, no ground shadow, no neighbouring objects, no people, no Adinkra, no invented symbols, no writing, no glow, no outline ring, no gradients.
```

Check:
- The canopy and the vessel are two clear shapes at 64 px.
- The cord has no knots.
- All three states use the same size and place.

### 5. Shrine, weak

- **File:** `shrine_weak_v01`
- **When:** With the rite
- **Size in the game:** 256x256, anchor (128, 208)
- **Input images:** `the approved shrine_v01`, `assets/ui/thread/ball_loose_broken.png`, `docs/concept_art/hazards/aligned-tiles/ground-that-gives-way-v2.png`

```
Edit the approved shrine_v01. Keep the canvas, camera, colours, outline, size and position exactly. STATE: WEAK. One side of the canopy has dropped and hangs low, and the cloth is dull #A67848 with one long tear, torn like the broken wool ball. The vessel has one wide, dark crack (#2A1A14) like the cracks in the clay tiles. A ring of uneven dark dust lies round the base, inside the same diamond. No fire, smoke, glow, rubble, skull, symbols, writing, tile, ground shadow or gradients.
```

Check:
- The state is clear by shape, also in grey.
- It still reads as the same shrine.

### 6. Shrine, restored

- **File:** `shrine_restored_v01`
- **When:** With the rite
- **Size in the game:** 256x256, anchor (128, 208)
- **Input images:** `the approved shrine_v01`, `assets/ui/thread/ball_ready_clean.png`, `assets/ui/stage_stop_glyphs/stop_held_up.png`

```
Edit the approved shrine_v01. Keep the canvas, camera, colours, outline, size and position exactly. STATE: RESTORED. The canopy is pulled tight and sits higher, in warm bright cloth #F5E6C4. The mouth of the vessel is filled with one flat shape of ochre gold #D4AF37, like the gold in the gate sign. Two short, neat tassels hang from the front corners. The base is swept clean. No rays, halo, sparkle, glow around the object, symbols, writing, tile, ground shadow or gradients.
```

Check:
- The canopy is clearly higher than in the standing state.
- The gold stays inside the vessel.

### 7. The Charge

- **File:** `charge_v01`
- **When:** With the fight for the Charge
- **Size in the game:** 256x256, anchor (128, 208)
- **Input images:** `docs/concept_art/hazards/base-tiles-gouache/base-tile-gouache.png`, `assets/ui/thread/ball_ready_clean.png`, `assets/ui/thread/tassel.png`, `docs/concept_art/combat/actors_objects_storybook_board_v02.png`

```
Create ONE hand-painted isometric game OBJECT, 1024x1024, centred with generous margins on a plain flat dark teal background #1F3A44. Meaning: SOMETHING PRECIOUS THAT THE PARTY PROTECTS. Match the input images as STYLE REFERENCE ONLY. From the red clay tile take the paint: matte gouache, broad hand-brushed planes, soft dry-brush grain, light edges on the top planes, no thin ink lines inside. From the wool ball take the outline and the fibre: one thick, slightly uneven dark contour around the whole subject (near #2A1A14) and clearly visible strands in every cord, rope and cloth. From the gate sign take the simplicity: few large shapes, rounded joins, readable when it is small. Same three-quarter isometric camera as the clay tile. The object stands on an invisible 2:1 diamond that is 512 px wide, with its centre at x 512, y 832. It does not reach outside that diamond at the foot. Silhouette: ONE slim, straight, upright post with a thick wrapped cap of undyed cloth on top, like a closed bud. Straw-gold wood #D9A45C, shade #8A5A2E. Broad bands of thick indigo cord #3F6E8C are wound round the middle, with strands like the wool ball. ONE short tassel hangs on the front, built like the tassel reference. Three flat stones #B9A58C hold the foot. The post is narrow, neat and cared for, the opposite of the leaning forked waymarker. No fork, no dark ball, no face. Readable at 64 px by silhouette alone. No tile, no ground shadow, no neighbouring objects, no people, no Adinkra, no invented symbols, no writing, no glow, no outline ring, no gradients.
```

Check:
- It cannot be mistaken for the waymarker at 64 px.
- The wrapped cap is the clearest shape.

### 8. The Charge, damaged

- **File:** `charge_damaged_v01`
- **When:** With the fight for the Charge
- **Size in the game:** 256x256, anchor (128, 208)
- **Input images:** `the approved charge_v01`, `assets/ui/thread/ball_loose_broken.png`

```
Edit the approved charge_v01. Keep the canvas, camera, colours, outline, size and position of the foot exactly. STATE: DAMAGED. The post leans a little to the right. The cloth cap is half open and torn. One indigo cord is cut, like the broken wool ball, and its loose end hangs down to the stones. One long pale split #F0DDB0 runs down the wood. No fire, smoke, glow, rubble, symbols, writing, tile, ground shadow or gradients.
```

Check:
- The damage is clear by shape, also in grey.
- It still reads as the same object.

### 9. Relic, lying on the ground

- **File:** `relic_ground_v01`
- **When:** With the relic fight
- **Size in the game:** 256x256, anchor (128, 208)
- **Input images:** `docs/concept_art/hazards/base-tiles-gouache/base-tile-gouache.png`, `docs/concept_art/hazards/aligned-tiles/ground-that-gives-way-v2.png`, `assets/ui/thread/ball_ready_clean.png`, `docs/concept_art/combat/actors_objects_storybook_board_v02.png`

```
Create ONE hand-painted isometric game OBJECT, 1024x1024, centred with generous margins on a plain flat dark teal background #1F3A44. Meaning: A BROKEN PIECE OF SOMETHING OLD THAT CAN BE CARRIED. Match the input images as STYLE REFERENCE ONLY. From the red clay tile take the paint: matte gouache, broad hand-brushed planes, soft dry-brush grain, light edges on the top planes, no thin ink lines inside. From the wool ball take the outline and the fibre: one thick, slightly uneven dark contour around the whole subject (near #2A1A14) and clearly visible strands in every cord, rope and cloth. From the gate sign take the simplicity: few large shapes, rounded joins, readable when it is small. Same three-quarter isometric camera as the clay tile. The object stands on an invisible 2:1 diamond that is 512 px wide, with its centre at x 512, y 832. It does not reach outside that diamond at the foot. Silhouette: ONE chunky, chipped piece of pale stone, higher on the left, with one clean, flat broken face to the right. Light planes #F0E0C0, middle #D9C4A0, shade #8F7A62. One plain curved groove crosses the front. It lies on a small square of folded woven cloth in muted indigo #3F6E8C with thick visible strands and two loose ties. The whole subject is about half a tile wide. No gem, pedestal, carved figure, pattern or metal. Readable at 64 px by silhouette alone. No tile, no ground shadow, no neighbouring objects, no people, no Adinkra, no invented symbols, no writing, no glow, no outline ring, no gradients.
```

Check:
- The stone is the lightest thing on the red ground.
- It looks light enough to carry in two arms.

### 10. Relic, on the front of a token

- **File:** `relic_carried_v01`
- **When:** With the relic fight
- **Size in the game:** 64x64, centred
- **Input images:** `the approved relic_ground_v01`, `assets/ui/thread/ball_loose_compromised.png`

```
Create ONE small game PIECE, 1024x1024, centred on a plain flat dark teal background #1F3A44. It is the same pale stone as in the approved relic_ground_v01, seen from the same side, without the cloth on the ground. The stone fills about 80 percent of the canvas. ONE thick indigo cord #3F6E8C is tied round it once, with one plain knot at the front, built like the knotted wool ball. The dark contour (#2A1A14) is twice as thick as in the ground picture, because the game shows this piece at 20 to 30 px on top of a token. Only three planes of stone: light #F0E0C0, middle #D9C4A0, shade #8F7A62. No hands, figure, sling, gem, pattern, symbols, writing, glow, outline ring, shadow or gradients.
```

Check:
- It is clear at 24 px on a blue token.
- It looks like the same stone as number 9.

### 11. Echo that kneels for the rite

- **File:** `echo_kneel_rite_pose_v01`
- **When:** When the Echoes get real art
- **Size in the game:** Set with the character art
- **Input images:** `docs/concept_art/character_bases/echo_body_bases_neutral_v01_approved.png`, `docs/concept_art/character_bases/starter_echo_unsettled_style_reference_v01_approved.png`, `docs/concept_art/hazards/base-tiles-gouache/base-tile-gouache.png`, `assets/ui/thread/ball_ready_clean.png`

```
Create ONE full-body game CHARACTER pose, 1024x1024, on a plain flat dark teal background #1F3A44. Meaning: AN ECHO DOES THE RITE AND CANNOT DEFEND ITSELF. Match the first input image for the body: warm dark skin, natural hair, the same proportions and the same face language. Match the clay tile for the paint: matte gouache, broad planes, no gloss. Match the wool ball for the outline and the cloth: one thick dark contour (near #2A1A14) and visible strands. Three-quarter isometric camera. Pose: both knees on a small woven cloth in undyed #E8D5B0, back straight but soft, head bowed, both open hands held forward at chest height toward the upper right, palms up. The hands are empty. The silhouette is low and closed, clearly half as high as a standing Echo. Plain wrapped cloth in undyed and muted indigo. Story-colour: flat patches of ONE solid blue (#4A7FB5) replace about one third of the skin, with loose threads coming undone at the patch edges, as on the starter Echo reference. The patches are skin, not paint or a wound. Clothing and hair never take this colour. Calm and concentrated, not begging and not in pain. No thread between the hands, because the game draws the thread to the shrine. The figure stands on an invisible 2:1 diamond that is 512 px wide, with its centre at x 512, y 832, and is at most 620 px high. Readable at 96 px by silhouette. No tile, ground shadow, weapon, armour, halo, Adinkra, invented symbols, writing, glow ring or gradients.
```

Check:
- The pose is clearly low and open to attack at 96 px.
- The hands point to the shrine.
- Nothing looks like begging or punishment.

### 12. Echo with the relic in both arms

- **File:** `echo_carry_relic_pose_v01`
- **When:** When the Echoes get real art
- **Size in the game:** Set with the character art
- **Input images:** `docs/concept_art/character_bases/echo_body_bases_neutral_v01_approved.png`, `docs/concept_art/character_bases/starter_echo_unsettled_style_reference_v01_approved.png`, `the approved relic_ground_v01`, `docs/concept_art/hazards/base-tiles-gouache/base-tile-gouache.png`

```
Create ONE full-body game CHARACTER pose, 1024x1024, on a plain flat dark teal background #1F3A44. Meaning: AN ECHO CARRIES THE RELIC AND CANNOT FIGHT. Match the first input image for the body: warm dark skin, natural hair, the same proportions and the same face language. Match the clay tile for the paint: matte gouache, broad planes, no gloss. Use one thick dark contour (near #2A1A14) and visible strands in the cloth. Three-quarter isometric camera, the figure walks to the lower left. Pose: both arms hold the pale stone from the approved relic_ground_v01 close against the chest, shoulders forward round it, one careful step, eyes on the way ahead. The stone is large enough to fill both arms and is the lightest shape in the picture. Both hands are busy, so the Echo clearly cannot strike. Plain wrapped cloth in undyed and muted indigo. Story-colour: flat patches of ONE solid blue (#4A7FB5) replace about one third of the skin, with loose threads coming undone at the patch edges, as on the starter Echo reference. The patches are skin, not paint or a wound. Clothing and hair never take this colour. The figure stands on an invisible 2:1 diamond that is 512 px wide, with its centre at x 512, y 832, and is at most 620 px high. Readable at 96 px by silhouette. No tile, ground shadow, weapon, armour, halo, Adinkra, invented symbols, writing, glow ring or gradients.
```

Check:
- The stone and both arms are clear at 96 px.
- It is clear that the Echo cannot strike.

### 13. Great Brute, standing (Vale of Dust)

- **File:** `boss_great_brute_idle_v01`
- **When:** With the boss story
- **Size in the game:** 384x384, anchor (192, 304)
- **Input images:** `docs/concept_art/hazards/base-tiles-gouache/base-tile-gouache.png`, `docs/concept_art/hazards/aligned-tiles/ground-that-gives-way-v2.png`, `assets/ui/thread/ball_loose_compromised.png`, `docs/concept_art/combat/actors_objects_storybook_board_v02.png`

```
Create ONE hand-painted isometric game CREATURE, 1536x1536, centred on a plain flat dark teal background #1F3A44. Meaning: THE GUARD OF THE OLD WAYMARKERS, SLOW AND VERY HEAVY. Match the input images as STYLE REFERENCE ONLY. From the red clay tile take the paint: matte gouache, broad hand-brushed planes, soft dry-brush grain, light edges on the top planes, no thin ink lines inside. From the wool ball take the outline and the fibre: one thick, slightly uneven dark contour around the whole subject (near #2A1A14) and clearly visible strands in every cord, rope and cloth. From the gate sign take the simplicity: few large shapes, rounded joins, readable when it is small. Use the low stone Vale Brute in the fight board concept picture only for the body plan. Silhouette: a huge, low, wide body of thick dark stone slabs, one high shoulder and one low shoulder, two massive blunt front legs and two short back legs. Stone #2F2E38 and #5A5560 with light top planes #85828D, clearly darker than the red ground. One branched crack in ember red #D9604A runs across the chest, flat and matte. Two broken, forked waymarker posts in straw-gold wood #D9A45C stick out of the high shoulder, tied together with near-black cord that has strands like the wool ball. A small dark hollow with one amber slit sits where a head would be. STATE: STANDING, all four legs on the ground. Same three-quarter isometric camera as the clay tile. The creature stands on an invisible 2:1 diamond of FOUR tiles (two by two) that is 1024 px wide and 512 px high, with its centre at x 768, y 1216. All feet stay inside that diamond. It faces the lower left. Readable at 128 px by silhouette. No tile, ground shadow, people, weapon, human face, fingers, clothing, demon horns, flames, halo, Adinkra, invented symbols, writing, outline ring or gradients.
```

Check:
- It is clearly more than a larger Vale Brute: dark stone and posts on its back.
- It fills four tiles and no more.
- The posts match number 1.

### 14. Great Brute, ready to stomp

- **File:** `boss_great_brute_stomp_v01`
- **When:** With the boss story
- **Size in the game:** 384x384, anchor (192, 304)
- **Input images:** `the approved boss_great_brute_idle_v01`, `docs/concept_art/hazards/aligned-tiles/ground-that-gives-way-v2.png`

```
Edit the approved boss_great_brute_idle_v01. Keep the canvas, camera, colours, outline, size and the position of the two back legs exactly. STATE: READY TO STOMP. Both front legs are raised high and close together, the body leans back, and the two posts on the shoulder tip backward. The crack across the chest is wider and brighter #F08A5A, still flat and matte. The empty space under the raised legs is large and clear. No dust, impact marks, motion lines, glow, tile, ground shadow, symbols, writing or gradients, because the game draws the strike.
```

Check:
- Standing and ready are different at 128 px by shape alone.
- The back legs do not move between the two pictures.

### 15. Hollow Golem, standing (Ashen Hollow)

- **File:** `boss_hollow_golem_idle_v01`
- **When:** With the boss story
- **Size in the game:** 384x384, anchor (192, 304)
- **Input images:** `docs/concept_art/hazards/base-tiles-gouache/base-tile-gouache.png`, `docs/concept_art/hazards/aligned-tiles/palm-root-trap.png`, `assets/ui/thread/ball_loose_broken.png`, `assets/ui/stage_stop_glyphs/stop_held_up.png`

```
Create ONE hand-painted isometric game CREATURE, 1536x1536, centred on a plain flat dark teal background #1F3A44. Meaning: A BODY BUILT FROM PRESSED ASH AND OLD GRIEF, ALMOST IMPOSSIBLE TO MOVE. Match the input images as STYLE REFERENCE ONLY. From the red clay tile take the paint: matte gouache, broad hand-brushed planes, soft dry-brush grain, light edges on the top planes, no thin ink lines inside. From the wool ball take the outline and the fibre: one thick, slightly uneven dark contour around the whole subject (near #2A1A14) and clearly visible strands in every cord, rope and cloth. From the gate sign take the simplicity: few large shapes, rounded joins, readable when it is small. Use the paint of the clay tile, but not its red colour. Silhouette: a tall, upright, top-heavy body of large pale grey stone blocks with very long arms that reach the ground and two short, thick legs. Stone #B0B8B0 with light planes #E8EDE8 and shade #5F6F66. In the middle of the chest is ONE large, uneven hole with a flat near-black inside (#1B2428), and in it ONE small, flat, pale blue core (#A0B8C0). Thick old roots, painted like the roots in the root tile but in grey-brown #8D7B5C, grow round the chest, one arm and the top of the head. The head is one small, tilted block with no eyes and no mouth. STATE: STANDING, both fists on the ground. Same three-quarter isometric camera as the clay tile. The creature stands on an invisible 2:1 diamond of FOUR tiles (two by two) that is 1024 px wide and 512 px high, with its centre at x 768, y 1216. All feet stay inside that diamond. It faces the lower left. Readable at 128 px by silhouette. No tile, ground shadow, people, weapon, human face, fingers, clothing, demon horns, flames, halo, Adinkra, invented symbols, writing, outline ring or gradients.
```

Check:
- The hole in the chest, with its blue core, is the first thing you see.
- It does not look like a robot: the blocks are uneven and grown over.
- It is clearly different from the Great Brute by outline.

### 16. Hollow Golem, ready to strike a line

- **File:** `boss_hollow_golem_strike_v01`
- **When:** With the boss story
- **Size in the game:** 384x384, anchor (192, 304)
- **Input images:** `the approved boss_hollow_golem_idle_v01`, `docs/concept_art/hazards/aligned-tiles/palm-root-trap.png`

```
Edit the approved boss_hollow_golem_idle_v01. Keep the canvas, camera, colours, outline, size and the position of both legs exactly. STATE: READY TO STRIKE. The golem has pushed its left arm into the ground up to the elbow, toward the lower left. The body leans over that arm, and the other arm is lifted behind it. The roots on the buried arm are thicker and point down along it. The hole in the chest and its pale blue core stay clearly visible. No roots on the ground away from the body, dust, motion lines, glow, tile, ground shadow, symbols, writing or gradients, because the game draws the line of roots with number 17.
```

Check:
- The buried arm shows the direction of the strike.
- Standing and ready are different at 128 px by shape alone.

### 17. Roots that break through one tile

- **File:** `cue_root_line_v01`
- **When:** With the boss story
- **Size in the game:** 256x256, anchor (128, 208)
- **Input images:** `docs/concept_art/hazards/aligned-tiles/palm-root-trap.png`, `docs/concept_art/hazards/aligned-tiles/ground-that-gives-way-v2.png`, `assets/ui/thread/ball_loose_compromised.png`

```
Create ONE hand-painted isometric game OBJECT, 1024x1024, centred with generous margins on a plain flat dark teal background #1F3A44. Meaning: ROOTS BREAK OUT OF THE GROUND AND STRIKE. Match the input images as STYLE REFERENCE ONLY. From the red clay tile take the paint: matte gouache, broad hand-brushed planes, soft dry-brush grain, light edges on the top planes, no thin ink lines inside. From the wool ball take the outline and the fibre: one thick, slightly uneven dark contour around the whole subject (near #2A1A14) and clearly visible strands in every cord, rope and cloth. From the gate sign take the simplicity: few large shapes, rounded joins, readable when it is small. Same three-quarter isometric camera as the clay tile. The object stands on an invisible 2:1 diamond that is 512 px wide, with its centre at x 512, y 832. It does not reach outside that diamond at the foot. Silhouette: THREE thick, bent roots that shoot up from one point and curl over at the top, like the roots in the root tile but upright. The middle root is the highest, about one tile high. Root colour #C4B48C, shade #8D7B5C. At the foot lie four large, uneven blocks of pushed-up grey stone #B0B8B0 and #5F6F66, inside the diamond. No leaves, thorns, hands, faces or dust cloud. The left side and the right side end neatly, because the game repeats this picture on every tile of a row. Readable at 64 px by silhouette alone. No tile, no ground shadow, no neighbouring objects, no people, no Adinkra, no invented symbols, no writing, no glow, no outline ring, no gradients.
```

Check:
- Four of them next to each other read as one line.
- The top is clear at 64 px.

## 5. Open points for Jeff

Each point has the assumption that this list uses now.

| # | Point | Assumption |
|---|---|---|
| 1 | Wood colour of the waymarker | Pale straw-gold, so that it stands out on red clay. The first prompt in the design thread used weathered brown. |
| 2 | Three shrine states (4, 5, 6) | Standing, weak and restored. The design thread proposed the three states. |
| 3 | The Charge, whole and damaged (7, 8) | Added by the design thread. You did not ask for them. |
| 4 | Small relic for a token (10) | Added by the design thread. |
| 5 | Root strike picture (17) | Added by the design thread. The game can also draw it. |
| 6 | Size of the Hollow Golem | 4 tiles, as for the Great Brute. |
| 7 | Echo poses (11, 12) | One base body. Other body types and hairstyles come with the character art. |

## 6. Later

- **Ashen Hollow ground.** The game has only red clay tiles. Check the colours of 15 to 17 again when that Realm gets its own ground.
- **Destroyed states.** A destroyed waymarker or house is only needed if the party can destroy them. That is not decided.
- **Other Realms.** Their bosses and entry places get their own pictures when those Realms are made.
