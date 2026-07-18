# Art Asset Sheet — The Last Abbasid, Chapter One

Production list for replacing every placeholder, derived from the GDD (§19 art direction,
§20 animation, §14 level design, §11/§13 enemies, §17 UI) and the placeholders actually
shipping in the game today. The engine-side swap seam is already built: real characters
replace the internals of `scenes/characters/shared/humanoid_rig.tscn` and the
`RigAnimations` clip library — **no gameplay code changes** (§22.9).

**Priorities:** P0 = makes the game read as itself (M7 first pass) · P1 = full kit ·
P2 = polish.

---

## 0. Hard rules before generating anything (GDD content policy)

- **No AI-generated Arabic text or calligraphy, anywhere, ever.** AI tools produce garbled
  script; §5.2/§14.3 require human language review, and §5.3 forbids sacred text in casual or
  damaged contexts. Until reviewed text exists, use **geometric patterns only** on all surfaces.
- Prayer-space architecture: **exteriors only**, treated respectfully, never an arena (§5.3).
- No generic fantasy armor, no excessive gold, no bright magical effects, no pristine surfaces
  in a burning city (§19.1). Subtle blood only; no glorified massacre (§5.3, §19.5).
- **Keep a provenance log per asset** (tool, plan/tier, date, license terms) — the M8 release
  audit requires it. Verify each tool's commercial-use terms on the plan you actually pay for.
- Palette (§19.4): sand, clay, parchment, dark wood, charcoal, muted red, oxidized metal,
  smoke-gray; orange fire accents; restrained teal/blue only where justified. Player silhouette
  must stay readable against every environment (§19.4) — test each character against the
  market and the burned approach.

---

## 1. Characters (§19.2 — shared skeleton, differentiation by silhouette/color/coverage)

All humanoids: **one shared skeleton** (standard humanoid, Mixamo-compatible), ~1.8 m tall,
forward = −Z, exported GLB. Suggested budget 15–30k tris, 2K textures (PBR: albedo /
normal / ORM). Each needs a **tint/flash-capable material setup** (the combat feedback API
recolors the whole body: telegraphs, damage flashes, identity grouping).

| # | Asset | Description | Identity color group | Pri |
|---|---|---|---|---|
| C1 | **Player — the Defender** | Adult male, medium-muscular, short beard, dark charcoal/black Abbasid clothing, medium armor (mail/lamellar over tunic), grounded medieval Islamic helmet, worn practical gear (§19.2 baseline) | Charcoal/black | P0 |
| C2 | **Light soldier** (invader) | Light infantry: cloth + leather, light helmet, no shield, saber. Grounded military look — no caricature (§5.3) | Olive | P0 |
| C3 | **Armored soldier** | Heavier lamellar coverage, closed helmet silhouette, broader posture | Steel blue | P0 |
| C4 | **Elite guard** | Refined armor, distinctive helmet plume/wrap, faster silhouette | Crimson | P0 |
| C5 | **The Captain** (boss) | Disciplined commander: full lamellar, cloak or officer's sash, strong readable silhouette, worn veteran gear — human, never monstrous (§13.1) | Dark steel + crimson accents | P0 |
| C6 | **Wounded soldier** (NPC) | C1-variant: damaged Abbasid gear, bandaging, seated/leaning-capable | Dull olive | P1 |
| C7 | **Scholar** (NPC) | Layered robes, no armor, turban, ink-stained hands detail | Blue-gray | P1 |
| C8 | Civilian survivor set (2–3) | For the ending beat / background storytelling — modest dress, bundles | Muted mixed | P2 |

### Weapons & shields (socketed to the rig's existing Blade/Shield mounts)

| # | Asset | Notes | Pri |
|---|---|---|---|
| W1 | Player sword | Historically plausible straight/lightly curved blade, worn | P0 |
| W2 | Player round shield | §19.2; painted geometric pattern (no text) | P0 |
| W3 | Soldier saber | Shared by C2/C3/C4 with material variants | P0 |
| W4 | Captain's sword | Slightly longer, officer's fittings | P0 |
| W5 | Healing waterskin/flask | Visible during the heal drink | P1 |

---

## 2. Animation set (§20.2 canonical list + enemy/boss extensions)

Target the shared skeleton once — every character reuses it (§20.1.5). Combat clips must
either match current `AttackData` timings or ship with **animation events** for hitbox
on/off, combo window, parry window, movement impulse, heal application (§20.4 — events
become the timing source of truth when real clips land). Root motion: code-driven
locomotion; committed attacks may use exported motion curves (§20.3).

| # | Clip(s) | Replaces placeholder | Pri |
|---|---|---|---|
| A1 | Idle | `idle` | P0 |
| A2 | Walk + run blend (8-dir or blendspace) | `walk` | P0 |
| A3 | Sprint | `run` (optional clip, wired) | P0 |
| A4 | Combat strafe blend (lock-on) | — new | P0 |
| A5 | Light attack chain (2 swings) | `swing` + `swing_2` (optional, wired via `AttackData.animation_clip`) | P0 |
| A6 | Heavy attack (two-handed overhead; visual variant alternates) | `heavy_swing` + `heavy_swing_2` (optional, wired) | P0 |
| A7 | Block enter / hold / blocked-hit reaction; guard strafe | `block_pose` + `block_walk` (optional, wired) | P0 |
| A8 | Parry (distinct, §17.4 unmistakable) | — new | P0 |
| A9 | Dodge roll, 4 directions + backstep | `dodge_roll` + `dodge_back`/`dodge_left`/`dodge_right` (optional, wired for locked-on + backstep) | P0 |
| A10 | Heal drink | `heal_drink` | P0 |
| A11 | Hit reactions: light flinch + heavy stumble | `flinch` | P0 |
| A12 | Guard-break stagger (long, punishable) | (flinch, stretched) | P0 |
| A13 | Death fall + hold | `death_fall` | P0 |
| A14 | Interact / checkpoint rest (kneel at brazier) | — new | P1 |
| A15 | Enemy telegraphed swings (readable windups; timing per variant) | `swing`/`heavy_swing` | P0 |
| A16 | Boss set: slash chain ×2, cleave, breaker (slow overhead), lunge gap-closer, phase-2 overhead finisher | shared clips, time-scaled | P0 |
| A17 | NPC set: seated/wounded idle, standing talk gestures | `idle` | P1 |
| A18 | Turn-in-place | — if needed (§20.2) | P2 |

---

## 3. Environment — modular kit (§19.3 materials, §14.1 areas)

Materials: sun-baked plaster, brick, stone, carved wood, woven fabric, bronze/iron, ash and
fire damage, manuscript paper/leather. Damage tells the story but never hides the path
(§19.3). Tileable PBR sets at 2K.

### 3a. Architecture kit (replaces the scaled graybox boxes)

| # | Asset | Used in | Pri |
|---|---|---|---|
| E1 | Plaster wall segments (intact / cracked / scorched) + corner + low parapet | every district wall & filler mass | P0 |
| E2 | Brick/stone wall variant set | courtyard, gate structures | P1 |
| E3 | Gate posts + lintel set (small yard gate; grand arch variant) | guard yard, final gate, arena landmark arch | P0 |
| E4 | The **sealed gate slab** + open/sunken state | Captain's gate | P0 |
| E5 | Shortcut door slab (stone, sinkable) | archive corridor | P0 |
| E6 | Rooftop kit: ramp, roof surface, railing/parapet | rooftop route | P0 |
| E7 | Stone columns (intact + broken) | final gate courtyard | P1 |
| E8 | Building façade fillers (windows, awnings, doorways — background mass) | filler blocks bordering play space | P1 |
| E9 | Distant city vista pieces: rooftops, domes, minarets (respectful, background only) | skyline beyond walls | P1 |

### 3b. Props (§14.3 environmental storytelling list)

| # | Asset | Story beat | Pri |
|---|---|---|---|
| P1 | Market stall set (frame, awning, goods left behind: pottery, sacks, baskets, fabric bolts) | market lane, hurried evacuation | P0 |
| P2 | **Brazier checkpoint** (bronze, ember glow, unlit/lit states) | all three checkpoints | P0 |
| P3 | Fountain (carved stone, low water) | safe courtyard hub | P0 |
| P4 | Charred rubble set (beams, collapsed masonry, ash piles) | burned approach, arena edges | P0 |
| P5 | Archive set: desk with spilled ink, shelves, stacked books, **hastily wrapped manuscript bundles**, candle stands | archive annex (Beat 4) | P1 |
| P6 | **Manuscript fragment pickup** (small scroll — replaces the glowing box) | 3 collectibles | P0 |
| P7 | Abandoned meal, water containers prepared for fire, shield beside a doorway | §14.3 vignettes | P1 |
| P8 | Cart (broken), crates, rope, ladders (non-climbable dressing) | alleys/market | P2 |

### 3c. Sky & lighting (§19.4)

| # | Asset | Notes | Pri |
|---|---|---|---|
| S1 | Dusk skybox: warm horizon, **smoke columns over the city** | replaces procedural sky | P0 |
| S2 | Distant fire glow matte/cards for the library quarter | visible from rooftop | P1 |

---

## 4. VFX (§19.5 — grounded, no fantasy trails)

| # | Effect | Replaces/joins | Pri |
|---|---|---|---|
| V1 | Footstep + impact dust | current dust motes | P0 |
| V2 | Metal contact sparks (hit/block) | hit flash | P0 |
| V3 | Parry flash (§17.4: unmistakable, still grounded) | gold flash | P0 |
| V4 | Embers + smoke (brazier, arena arch, burned quarter) | ember particles | P0 |
| V5 | Subtle blood on unguarded hits (restrained, §5.3) | red tint flash | P1 |
| V6 | Heal drink shimmer (water, not magic) | green flash | P1 |
| V7 | Scripted debris puffs (gate slab sinking, distant collapses) | — | P2 |

---

## 5. UI skin (§17.1 — restrained shapes, muted colors, Abbasid-inspired geometry)

| # | Asset | Notes | Pri |
|---|---|---|---|
| U1 | HUD frame set: health/stamina bars, healing pips, boss bar | geometric border motif, no clutter | P0 |
| U2 | Title screen background (painted dusk cityscape) + logo treatment | | P0 |
| U3 | Menu panel/button styles (title, pause, settings, credits) | | P1 |
| U4 | Interaction prompt + objective banner styling; lock-on marker | | P1 |
| U5 | Fonts: Latin + **Arabic-capable** family (e.g. Noto Naskh class), license-checked | needed before ar strings ship | P1 |
| U6 | Controller glyphs | M7 controller QA | P2 |

*(Audio lives on its own sheet: [AUDIO_ASSET_LIST.md](AUDIO_ASSET_LIST.md), per §21.)*

---

## 6. Recommended AI toolchain (verify current versions & commercial terms when you start)

**Step 0 — style board first.** Generate ~15 reference images (player, each enemy, market,
burned street, archive, palette strip) with **Midjourney or Flux**, pick the winners, and
feed those images into every image-to-3D generation afterward. One board = consistent game.

| Need | Primary tool | Fallback / free | Why |
|---|---|---|---|
| Characters (C1–C8) | **Meshy AI** or **Tripo AI** (image→3D, PBR, auto-rig, GLB) | Hunyuan3D (open-source, local) | Humanoid output + rigging that maps onto the shared skeleton |
| Rig + locomotion/basic anims | **Mixamo** (free auto-rig + library) | UniRig | Covers A1–A3, A9, A11, A13 quickly |
| Combat animations (A5–A8, A15–A16) | **Cascadeur** (AI-assisted physics keyframing) | Rokoko Vision / DeepMotion (phone video mocap of yourself swinging) | Sword-and-shield timing needs authored control; §20.1 combat clarity first |
| Props & kit (E/P tables) | Meshy/Tripo per hero prop | Sloyd (parametric), plain Blender for boxes | Fountain/brazier/stalls benefit; walls are faster by hand + good textures |
| Tileable PBR materials | **Poly** or Substance Sampler AI | SD + material workflows | Plaster/brick/ash sets carry most of the look |
| Skybox (S1) | **Blockade Labs Skybox AI** | — | Purpose-built 360 dusk-with-smoke panorama |
| UI motifs (U1–U4) | **Recraft** (vector/SVG) | — | Clean geometric ornament; **never** generate Arabic calligraphy |

**Integration contract (what makes a generated asset usable here):** GLB/glTF · humanoid
skeleton compatible with retargeting · ~1.8 m scale, forward −Z · PBR textures ≤2K ·
materials must accept the rig's tint/flash recoloring · combat clips either match AttackData
timings or include §20.4 animation events. The engine seam is BUILT (M7 visual swap): clips
must use the `RigAnimations.CANONICAL_CLIPS` names (idle, walk, swing, heavy_swing,
block_pose, dodge_roll, flinch, heal_drink, death_fall) — plus, optionally, the
`RigAnimations.OPTIONAL_CLIPS` variety set (run, swing_2, heavy_swing_2, dodge_back,
dodge_left, dodge_right, block_walk): states pick these via `HumanoidRig.best_clip()` and
fall back to the canonical clip silently when absent (the rig warns per missing CANONICAL clip and
degrades cosmetically), weapon mounts are nodes NAMED `Blade`/`Shield` (e.g. under
BoneAttachment3D hand sockets), and materials are picked up from mesh surfaces automatically.
Import order per character: import GLB → retarget skeleton in the import dock → assign the
scene as `visual_scene` (player rig export, or `EnemyProfile.visual_scene` for a variant
.tres) → set the rig's `walk_reference_speed` to the clip's authored speed → run the full
regression incl. `tests/animation/visual_swap_test.tscn` (timing must not change until
events take over).
