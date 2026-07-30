# Development Plan — The Last Abbasid

Working plan derived from the canonical GDD ([docs/GDD.md](GDD.md), §26 milestones, §27 backlog).
The GDD is the single source of truth; this file only tracks execution status.

**Engine:** Godot 4.7.1-stable (pinned) · Forward+ · Windows PC first · typed GDScript.

## Milestone status

| Milestone | Content | Status |
|---|---|---|
| M0 — Project bootstrap | Git, folder structure, input map, collision layers, autoloads, bootstrap scene, standards docs | ✅ complete (2026-07-15) — ⚠️ except §26 M0's "controller inputs are detected": bindings exist, no pad has ever been pressed |
| M1 — Graybox movement slice | Player movement, orbit camera + collision, lock-on foundation, graybox arena, target dummy, debug HUD | ✅ complete (2026-07-15) — ⚠️ same unmet controller criterion (§26 M1 "controller and keyboard/mouse work") |
| M2 — Combat sandbox | Health/stamina, AttackData, light/heavy attacks, hitbox/hurtbox, block, parry, dodge, hit reactions, death/respawn | ✅ complete, tagged `m2-combat` |
| M3 — First complete enemy | Light soldier: navigation, perception, positioning, attacks, reactions, engagement coordinator | 🔎 feature-complete — awaiting THE PLAYTHROUGH (see below), then tag `m3-enemy` |
| M4 — Vertical slice encounter | Courtyard, checkpoint, two enemy types, healing, shortcut, save/load, HUD + pause | 🔎 feature-complete — awaiting THE PLAYTHROUGH, then tag `m4-slice` |
| M5 — Chapter content | Full district graybox, three enemy variants, narrative triggers, encounter placement | 🔎 feature-complete — awaiting THE PLAYTHROUGH, then tag `m5-chapter` |
| M6 — Boss & full alpha | Captain boss, arena, balancing, menus/settings, localization foundation | 🔨 in progress — boss, arena, chapter flow, credits + legal, localization foundation done; balancing awaits playthrough notes |
| M7 — Beta polish | Final anim/audio, profiling, accessibility, controller polish, playtests | 🔨 started — model import/retarget seam done; asset production + remaining polish open |
| M8 — Release candidate | Final build, save migration lock, legal/licensing audit, release checklist | ⬜ |

> **THE PLAYTHROUGH — the single item on the critical path.** One uninterrupted run of
> `district.tscn`, spawn through Beat 6, with balance notes, discharges ALL of: the m3/m4/m5
> tags, M6 balancing, §13.5 boss acceptance, and the §26 90–120 min runtime measurement.
> These were tracked as four separate blockers, which made the owner's queue look four times
> larger than it is. M6 cannot close without it, and M7/M8 sit behind M6.
>
> **Pre-flight is now done** (2026-07-30): `tests/levels/golden_path_test.tscn` rehearses the
> whole run headlessly and every beat fires, so the chapter is known-completable before the
> session starts; the SMOKE_TEST lines that would have made a tester file intended behaviour
> as a bug are corrected; and the foot skate that would have contaminated the feel notes is
> fixed. Expect balancing to be a LOOP, not one sitting.

## Conventions

- Milestone completion = exit criteria in GDD §26 pass + smoke test ([SMOKE_TEST.md](SMOKE_TEST.md)) clean + annotated git tag (`m0-bootstrap`, `m1-movement`, ...).
- Coding rules: [CODING_STANDARDS.md](CODING_STANDARDS.md).
- Scenes/scripts are authored as text; every change is verified by actually running the project before commit.
- Deferred items are tracked here, not silently dropped.

## Deferred / open items

- **Controller physical verification** — ⚠️ **OVERDUE.** Bindings (17 joypad actions) have existed
  since M0 and have never been pressed; this was due "before M4 exit" and M4 is now
  feature-complete. It is an unmet §26 exit criterion for M0 and M1, not just a polish item.
- ~~SaveManager autoload~~ — done in M4 (versioned schema, atomic writes).
- ~~Pause menu~~ — done in M4; the Esc-capture dev hack is retired.
- **Never packaged.** No `export_presets.cfg` existed until 2026-07-18; GDD §25.5 defines done as
  passing "in a packaged development build", a bar no feature had ever been held to.
- **Asset-sheet framing.** ART/AUDIO_ASSET_LIST are self-authored wish lists, not canon: §26 gates
  M7 on final art/audio "where budget allows" and §2.1 names no asset counts. Reading the ~107 rows
  as required work makes shipping look impossible when the real decision is a scope cut. The
  genuinely ship-blocking subset is W1/W2, C2–C5, and a core of combat SFX.

## Current focus

**M3 — first complete enemy is feature-complete.** The light soldier guards, perceives with a line-of-sight ray (no wall vision), navigates on a runtime-baked navmesh, holds combat distance instead of body-blocking, telegraphs and attacks through the shared hit pipeline, staggers under player pressure, is interrupted + punished when parried, dies once and cleans up, and returns to its post and resets after losing the player. The engagement-token coordinator (GDD §11.4) is in place, trivially exercised with one enemy.

Next: Shehab's manual feel pass for M3 (SMOKE_TEST.md M3 section — "readable and enjoyable" is the human criterion) → tag `m3-enemy`.

**M4 underway.** Done: SaveManager autoload (§22.12 versioned schema, atomic writes, §25.3 corrupted/old-version rejection), GameSession checkpoint + world-flag + play-time state, the single interaction interface (§9.5), the brazier Checkpoint with HUD prompt, death→respawn-at-checkpoint, enemy resets on rest/respawn (§7.3, §14.4), and the healing item (§9.4: 3 charges, interruptible drink with the heal landing at the animation-hook point, HUD pips, checkpoint/respawn refills, charge-on-start so careless healing is punishable, never applies after death). Shortcut door done (§22.13 proven end-to-end: open → flag saved immediately → survives death → a reloaded level re-applies the flag and starts open; alley door in the arena). Pause menu done (§17.2: Esc pauses/resumes, gameplay + play time freeze, Resume/Quit with controller focus nav §25.4; the camera rig's Esc-capture dev hack is retired — the menu owns the mouse swap). Title screen + continue flow done (§17.2/§25.3: boots to title, Continue gated on a valid save, New Game with overwrite confirmation, Return-to-Title confirmation in the pause menu, SceneRouter spawns the player at the saved checkpoint with world flags applied). **M4 is feature-complete.** All §26 deliverables exist: the courtyard slice (`scenes/levels/chapter_01/courtyard_slice.tscn` — entry plaza with fountain + brazier checkpoint, market lane with two light soldiers, inner courtyard with the gate landmark and the armored soldier, shortcut-door loop back to the checkpoint), two enemy types (armored soldier: EnemyProfile poise so light hits don't stagger it but heavies do, §11.2; heavier cleave; slower; steel-blue identity), healing, save/load + continue, HUD + pause + settings, temporary ambience (baked wind loop on the Ambience bus) and effects (dust + ember particles). Level-mode spawners keep the slain down until a checkpoint rest or respawn resets the region (§7.3/§14.4). The game flow (New Game/Continue) targets the courtyard; the movement arena remains the test level.

The technical exit criteria (death/retry loop, checkpoint persistence) are automated; the human ones (10–15 minute completion, readable visual direction) are Shehab's playthrough — then tag `m4-slice` (and `m3-enemy`, also awaiting his pass). Deferred §17.3 settings items unchanged. Known cosmetic quirk: quitting mid-audio logs one engine-side leaked-instance line at exit (teardown ordering, documented in wind_ambience.gd).

**M5 progress — group combat done.** The §11.4 rules are now fully live: the primary commit token is held only for the duration of a swing (attack cooldowns rotate it naturally between fighters — verified: all three soldiers in a 3v1 take turns, never two committed at once), one SECONDARY presses in just outside strike reach while circling slowly (its commit reach includes the pressure gap, covered by the attack lunge), and everyone else orbits the ring — worst measured standstill 2.1 s. Combo follow-ups re-claim the token atomically so a chain is one commit.

**M5 progress — elite guard done.** The third and final Chapter One enemy variant (§11.3) exists and is test-verified: fast decisions (0.15s ticks), a two-hit combo (primary chains into the secondary through a shortened recovery, both readable), a lunging gap-closer (forward_motion 2.8), healing punished through its cooldown at 1.75× reach, mid-tier poise (6), a shorter parry-punish window (1.0s), and a crimson identity. New shared mechanics — combo chaining and heal punishment — are profile-driven (`combo_chance`, `punishes_healing`), so the boss can reuse them (§12.1: the boss reuses base states with a dedicated profile). The elite is deliberately placed in no level yet ("limited use"); it debuts with the district graybox. Feinting (§11.3 "only if readable") is deferred to boss work.

**M5 began with the animation foundation.** The capsules are gone: player and enemies share one articulated placeholder rig (`scenes/characters/shared/humanoid_rig.tscn`, §19.2 one humanoid foundation) with a code-built clip library (`RigAnimations`: idle, walk, swing, heavy_swing, block_pose, dodge_roll, flinch, heal_drink, death_fall). The rig IS the animation controller (§22.9 single owner); states/controllers call its API only, and action clips time-scale to AttackData durations so gameplay timing is unchanged (data remains the timing source of truth at placeholder stage — real animation events take over when authored assets land, §20.4). Swapping in real character models later means replacing the rig scene internals + `RigAnimations`, touching no gameplay code. Remaining M5: full district graybox, elite (third) enemy variant, narrative triggers + NPC moments, encounter placement, group-combat polish (token rotation, orbiting), full checkpoint path, chapter start/ending.

**M5 progress — district graybox done.** Chapter One has its full playable space (`scenes/levels/chapter_01/district.tscn`, the ten §14.1 areas): guard-post yard (spawn, tutorial soldier, first brazier) → serpentine alley → market (two-soldier group fight between the stalls) → safe-courtyard hub (fountain, second brazier, no enemies) → the mandatory rooftop ramp route with its overlook rail → burned approach (a light + the armored converging on the ramp exit, 2v1) → archive annex with the locked shortcut corridor looping back to the market → final gate courtyard, where the elite debuts guarding the third brazier and the SEALED Captain's arena gate (the M6 seam — navmesh-verified impassable, labeled in-world). New Game/Continue now target the district (`GameSession.GAMEPLAY_SCENE`); the courtyard slice stays as a test level, and the title-flow suite runs against the district. The 24-check district suite covers the roster split (five light / one armored / exactly one elite, §11.3 limited use), navmesh connectivity along the whole golden path including over the rooftop ramps, the seal blocking pathing, checkpoint rest + save, death→respawn at the safe courtyard with region reset (§7.3), and the archive door blocking→clearing the shortcut. Level-authoring lesson the test now guards: walkable crossovers must exceed 2×agent_radius with margin, or the baked navmesh disconnects even where the player's capsule fits (the alley S-bend began 1.0 m wide — enemies could never have chased through; it is 3.0 m now). The rooftop ramps' top faces end exactly flush with the floor (y 0) and the platform top (y 3), so there is no lip to catch movement. Remaining M5: narrative triggers + NPC moments, chapter start/ending, collectibles decision.

**M5 progress — narrative pass done; M5 is feature-complete.** The §6.4 beats now play in the district: a non-blocking chapter title card opens a fresh run (Beat 1, "Baghdad, 1258" / working title §6.1) and sets the opening objective; the Wounded Soldier at the guard post gives minimal direction (Beat 1, §14.1); the Scholar in the safe courtyard re-aims the objective at the archive annex (Beat 3, "chapter objective clarified"); one-shot area triggers cover the burned-approach reveal (Beat 4) and the archive discovery; and examining the sealed gate after the elite falls plays the M5 chapter ending (closing cards → title) — the Beat 5/6 scaffold the M6 boss replaces. Dialogue is subtitle-style short lines with speaker names plus a brief objective banner, both in the PlayerHud (§6.5, §17.1 "shown briefly"); narrative one-shots persist as world flags (§22.13). Collectibles are RETAINED per §15.2 in their cheapest useful form: three manuscript fragments (market stall, rooftop, archive table) that save into the reserved `collectibles` field the moment they're taken. NPCs use the shared HumanoidRig, so the model swap stays free. New systems kept minimal: `NarrativeTrigger`, `NpcCharacter`, `ManuscriptFragment`, `GateExamine`, a chapter-intro layer, and a static `NarrativeUi` locator — no dialogue trees, no quest log (§2.2 non-goals untouched). Known gaps, deliberate: all text is English placeholder (Arabic + review = later content pass, §21.3/§14.3); subtitle on/off + size settings stay with the deferred §17.3 items; the §26 M5 runtime target (~90–120 min) is far off for a graybox chapter — encounter density and pacing grow with M6 balancing, so judge the target then.

**M6 progress — the Captain boss actor is done** (§13, verified by `tests/enemies/captain_boss_test.tscn`; the arena behind the sealed gate, boss checkpoint, boss HUD bar, and the real Beat 6 ending are the next slice). The captain is a disciplined human: he reuses the base enemy states and specializes through two new controller seams (`choose_attack` opener selection, `next_combo_attack` chain continuation) plus M6 profile fields — so the whole §13.2 kit is data + one subclass, no state forks. Kit: a STRONG GUARD between commitments (first enemy with a DefenseComponent — frontal hits pay guard-stamina instead of health, visible steel flash; sustained heavies deplete the meter for a guard-break stagger, the earned opening), two combo families (probing slash chain vs. cleave into the BREAKER — the slow, high-guard-damage, non-parryable attack, which telegraphs in a distinct crimson so the §17.4 warning language stays consistent; all other attacks parry normally), a lunging gap closer beyond 4.5 m that flows into family A, heal punishment (reused elite mechanic), and a §13.3 PHASE TWO below half health: faster decisions, shorter cooldowns, more chaining with a third-hit overhead finisher, more aggressive gap closing — no health restore, no transformation. Fixing the guard exposed a latent positioning flaw: ring repositioning used to face enemies along their movement direction (drifting the guard arc — and telegraphs — off the player); combat positioning now strafes with eyes on the player for every enemy. Boss numbers (340 hp, poise 22, guard 70) are first-pass; real balancing lands with the arena playthroughs.

**M6 progress — the Captain's arena and the real chapter flow are in.** The district extends north past the great gate: a 22×21 m arena (§13.4 — room to maneuver, rubble-justified edges, a burning arch landmark behind the boss, no mid-floor obstructions) holding the Captain. Examining the sealed gate after the elite falls now UNSEALS it (world flag `captain_gate_open`, §22.13-persistent: the slab sinks, its collider drops out, and the navmesh rebakes so the arena island connects for the fight). Crossing the threshold raises the §17.1 boss health bar; the Captain's death sets `captain_defeated` (his spawner is retired by flag — rest, respawn, and reload keep him down), and after a beat the REAL Beat 6 ending plays — survivors and manuscripts out, Baghdad falls, what was carried away endures — then the title. The M5 examine-ending scaffold is gone; the chapter now plays exactly as the §7.2 loop orders it: fight through the district, unseal the gate, defeat the Captain, resolution. Live-boot verified through the godot MCP (Vulkan Forward+, clean console — it also surfaced a rig lint warning, fixed). Remaining M6: full chapter balancing (incl. the 90–120 min runtime target), credits + legal notices, localization foundation, deferred §17.3 settings items.

**M6 progress — credits, legal notices, and the localization foundation are in.** The title screen gains Credits (§17.2's last required menu besides game-over, which the death transition already covers): historical-fiction note (§5.1), roles, and third-party notices pulled live from `Engine.get_license_text()` so the legal text can never drift from the shipped binary (the full copyright database audit belongs to M8). Localization foundation (§21.3, M6): a translation CSV (`localization/strings.csv`, en + ar columns) where ENGLISH SOURCE STRINGS ARE THEIR OWN KEYS — scene `Control` texts auto-translate through Godot's built-in mechanism with zero scene churn, dynamic strings (HUD prompt/objective/subtitles/boss name, intro and ending cards) route through `tr()` at their single assignment points, and missing Arabic entries fall back to the English source. `GameSettings.locale` persists in settings.cfg and applies at boot (deterministic regardless of OS language). Deliberate gaps: the ar column ships empty pending the §5.2 language review — machine-authored Arabic would violate the review policy — and the visible language picker joins the settings menu when reviewed content exists; NPC-name prompt composition ("Talk to X") localizes with the content pass. Remaining M6: chapter balancing against your playthrough notes (incl. the §26 runtime target).

**M7 progress — the model import/retarget seam is in** (the "next code work" named at
handoff; §19.2/§22.9, verified by `tests/animation/visual_swap_test.tscn`). `HumanoidRig`
gains a `visual_scene` slot: assign an imported character scene (GLB shape — Skeleton3D +
skinned meshes + an AnimationPlayer) and it replaces the box mannequin at ready or at
runtime, behind the exact same API — so gameplay code, states, and tests never change when
art lands. What the seam handles: clip lookup by canonical name across namespaced imported
libraries (`RigAnimations.CANONICAL_CLIPS`; a missing clip = one setup warning + per-call
warning, cosmetic degradation only, timing stays in AttackData); body materials discovered
from mesh SURFACES (how GLB authors them) and duplicated once per distinct source so
tint/telegraph/flash/identity recolor whole imported figures (shared sources stay shared;
authored resources untouched); weapon mounts found by node name (`Blade`/`Shield`, e.g.
under BoneAttachment3D hand sockets) with the blade-active highlight applied to the imported
blade's material; `walk_reference_speed` export replaces the hardcoded walk-clip speed; and
a runtime `set_visual_scene()` that re-applies identity color, tint, and blade/shield state
across a swap. Enemy variants carry their model in data — `EnemyProfile.visual_scene`
(null = mannequin), applied by the shared controller at spawn, so the Captain and every
soldier get real models by editing .tres files (§22.7 variants-are-data). The mannequin path
is bit-for-bit unchanged (same library, same colors, same timing — the full regression stays
green with no scene edits). Docs updated: ART_ASSET_LIST integration contract now states the
exact seam (canonical clip names, mount names, per-character import order); SMOKE_TEST gains
the M7 section. Remaining M7: produce/import the real P0 assets per ART_ASSET_LIST (style
board → characters → retarget), §20.4 animation events when authored clips land, audio pass
(§21 list), accessibility (§18), controller QA (physical gamepad), profiling, playtests.

**M7 progress — subtitle accessibility settings** (§17.3 "subtitles on or off; subtitle
size" + two §18 bullets; the items deferred since the M5 narrative pass). `GameSettings`
gains `subtitles_enabled` (default ON) and `subtitle_scale` (0.8–1.6, clamped), persisted in
settings.cfg like everything else; the settings menu gains the toggle and the size slider
(panel grown to fit); the PlayerHud applies both live through `settings_changed` — size
scales the authored subtitle font size, disabling hides the current line instantly, and
narrative pacing runs unchanged while display is suppressed (one-shot triggers behave
identically with subtitles off). Speaker labels were already part of every line (§18).
Verified inside the settings suite: clamping, persistence roundtrip, menu wiring both ways,
and the live HUD behavior (show/scale/hide/restore). Still deferred with their systems:
camera-shake and vibration sliders (no shake/rumble systems exist yet), resolution picker,
remapping, §18 assist presets (Story/Veteran derive from the Standard balance — after the
balancing pass), lock-on/sprint toggle-vs-hold.

**M7 progress — lock-on marker, high-contrast by construction** (§17.1's last listed HUD
element; §18 "high-contrast lock-on indicator"; both the HUD and TargetingComponent carried
"marker arrives later" notes since M1). A `LockOnMarker` Control (code-drawn diamond:
bright warm core over a thick near-black rim, so it reads on sky, shadow, or fight noise
without relying on color alone, §17.4) lives in the PlayerHud; the HUD listens to
`TargetingComponent.target_changed` and projects the marker over the locked target's head
(`unproject_position`) every frame, hiding it when unlocked, when the target dies/frees
(targeting auto-clears), or when the anchor goes behind the camera. Placeholder-stage
drawing only — the U4 UI-skin asset replaces the `_draw`, nothing else. Verified in the
movement suite: hidden while unlocked, shows on lock, tracks the target's screen position
(0 px error), hides on release.

**M7 progress — §18 hold-or-toggle input modes** (the last small unblocked accessibility
item): `GameSettings.sprint_toggle` (default off = hold, the original feel) and
`lock_on_hold` (default off = toggle, the original feel), persisted like everything else,
with two new settings rows. Sprint states poll `player.wants_sprint()` — held action, or
the armed toggle intent in toggle mode; a sprint tap arms/disarms it and ANY Sprint-state
exit (stopping, attacking, staggering) disarms, so sprinting again is always an explicit
re-tap, never a surprise. Lock-on in hold mode locks on press and releases with the button
(`_unhandled_input` branches; the marker and camera behavior ride along untouched). The
settings panel now scrolls (`ScrollContainer`, `follow_focus` for §25.4 controller nav) so
current and future §17.3 rows fit any window height. Verified live in the settings suite:
tap-sprint without holding + second-tap cancel, hold-lock press/release, persistence, menu
wiring. Unblocked §18 work is now done; the remaining §18 items wait on their systems
(shake/vibration sliders, assist presets after the Standard balance pass, UI scaling with
the real UI skin).

**M7 progress — window resolution picker** (§17.3's last settings item needing no new
system). `GameSettings.resolution: Vector2i` with a curated 16:9 list; the ZERO sentinel
means "project default — never touch the window", so first runs and old settings files are
never surprise-resized. Applies only in windowed mode (fullscreen always uses native size;
leaving fullscreen restores the pick), recenters the window after each resize, no-ops
headless. The settings dropdown lists Default plus only the sizes that fit the current
screen. Storage, validation (unsupported sizes rejected on set AND on load), and menu wiring
are automated in the settings suite; the physical resize is manual smoke, same policy as
fullscreen/VSync. §17.3 now stands at: remappable controls ("when feasible" — likely M8
polish), graphics quality preset ("if needed" — revisit after the art pass), camera
shake/vibration strength (wait on their systems).

**M7 progress — the FIRST REAL CHARACTER ASSET is in the repo**: C1 the Defender
(`assets/characters/c1_defender/c1_defender.glb`, 17,212 tris, 30 tintable
StandardMaterial3D parts, importer `root_scale=1.8` → exactly 1.8 m). Produced via the
documented pipeline: GPT-Image style board (hero front approved as the C1 anchor) → Tripo
Studio image→3D → Tripo segmentation to CUT the baked shield/sword/hilt out of the mesh
(the socketed-weapons contract holds: rig mounts stay the only equipment) → 4K texture
pass. Verified: GLB header complete, Godot import clean, seam dry-run finds all 30 parts
tintable (`tools/inspect_scene.gd`, the new asset-inspection dev tool), review scene
`scenes/levels/test_levels/art_review.tscn` (C1 beside the mannequin, dusk light) boots
with zero errors. STILL PENDING before he enters gameplay: skeleton + the 9 canonical
clips — the Mixamo pass (FBX converted and waiting at
`D:\personal\abbasid-art\tripo\c1\c1_defender.fbx` via Steam Blender 5.2 headless);
until then the asset is deliberately NOT wired into any actor scene. Provenance rows
logged (license wording confirmation on Shehab).

**M7 progress — C1 rigged, animated, and PLAYABLE** (commits ba254c6, af555e7). The
Defender is now the player: `assets/characters/c1_defender/c1_defender_rigged.glb` —
Mixamo humanoid auto-rig (65 bones) + 10 sword-and-shield clips renamed to the canonical
names, assembled with Blender 5.2 headless, single GLB with embedded 4K textures,
importer root_scale 2.0. Wired via `HumanoidRig.visual_scene` on the player's rig instance
(`scenes/characters/player/player.tscn`), with a new `visual_yaw_degrees=180` export
(Mixamo faces +Z; game forward is −Z) and code-side loop flags on idle/walk/run/block_pose.
LIVE-VERIFIED in the district via computer-use: idle/walk/attack animate, faces forward,
stamina/HUD/interactions intact, enemies+NPCs stay mannequins. Full regression green (22
suites). Pipeline gotchas + provenance logged (see docs/ASSET_PROVENANCE.md and memory
c1-defender-pipeline: rotation-only Blender apply, NLA slot binding, scale via Godot).
**Remaining for C1**: (1) weapons — he fights bare-handed; W1 sword + W2 shield are
separate assets to socket onto hand bones; (2) combat-clip retiming polish — death_fall
and heal_drink source clips are long (~8.9 s) so they look fast when time-scaled to the
gameplay durations; (3) a full playthrough as the Defender; (4) Shehab: paste Tripo +
Mixamo license wording into the provenance log. C2–C5 reuse this exact pipeline (same
skeleton, clips re-target for free).

**M7 progress — audio asset sheet authored** ([AUDIO_ASSET_LIST.md](AUDIO_ASSET_LIST.md),
§21): the audio-production equivalent of the art sheet — content-policy hard rules (no
instrumental soundtrack §21.1, nasheed-style ambience P2 + human review only, Arabic VO
human-only post-§5.2-review, provenance log for M8), the engine integration contract
(formats, the four buses, single-trigger-owner rule per §21.2, AttackData time-scaling
caveat), prioritized tables (combat C1–C18 with the unique parry and the parryable vs
breaker windup families per §17.4; foley; world one-shots; per-area ambience beds replacing
the baked wind loop; UI + small-scope VO per §21.3), the engine work that lands with the
first audio slice, and a toolchain (ElevenLabs SFX / Stable Audio / library sources —
verify commercial terms; step 0 is a one-scene reference mix for Shehab's palette
sign-off). With this, all unblocked solo work is exhausted — next actions are Shehab's:
playthrough (M6 balancing + m3/m4/m5 tags), first art or audio assets, or gamepad QA.

**M7 progress — C1 combat clips fixed and live-verified** (closes the earlier
"combat-clip retiming polish" note): motion-profiling the FBX masters
(`tools/profile_clips.gd`) exposed that three Mixamo downloads were the WRONG animations
under the right names — swing was a run cycle, flinch a block idle, death_fall a drinking
motion (cause: Mixamo's genre filter panel overlays the result cards; a card click landed
on the Skinning Test checkbox and the download exported the still-applied previous
animation — protocol now: dismiss the panel, verify the right-panel title before every
download). All three redownloaded genuine; GLB reassembled (assemble_v6) with NLA strip
trims so clip length ≈ gameplay window: swing 1.23 s, heavy 1.53 s, dodge_roll 1.33 s,
flinch 0.73 s, heal_drink 2.23 s, death_fall 3.53 s (all 112 tracks,
`tools/check_clips.gd`). `dead_state.gd` now spreads the fall over min(1.9, respawn−0.1) s
so the two-stage collapse reads near-natural instead of 4×. Verified by playing the game
via computer-use (movement arena vs the guard soldier): real slash + overhead heavy +
ground-roll dodge on screen, State: Hit flinch from a genuine enemy hit, R-heal spending a
flask charge mid-fight (correctly refused at full health), full death→respawn cycle with
enemy reset, lock-on marker, enemy telegraph/hit tints on the shared rig. Full regression
27/27 suites green. Shehab's verdict (2026-07-18): clips are serviceable but not great —
ACCEPTED for now, quality polish deferred. The later pass, in impact order: (1) cross-fade
blend times between clips (rig code, removes the hard-cut stiffness), (2) hand-pick
stronger Mixamo variants per action and re-run the assembly, (3) walk/run blend +
additive look/lean once combat is final. Upgrades touch only the GLB + rig — never
gameplay code (§22.9).

**M7 progress — variety-clip pass, four playtest complaints fixed** (Shehab's feedback
2026-07-18: same-swing combo, wrong-facing locked dodge, frozen-leg guard walk, sprint
plays fast-walk): the rig gained `RigAnimations.OPTIONAL_CLIPS` + `best_clip()` silent
fallback, so states request variety clips and degrade to canonical on visuals that lack
them. (a) Sprint: `update_locomotion` now switches to the `run` clip above
`run_speed_threshold` (6.5 m/s — between player move 5 and sprint 8; enemies stay under
it). (b) Light combo: `AttackData.animation_clip` (presentation-only field);
player_light_2 requests `swing_2` — the chain's two hits are now different cuts.
(c) Heavies alternate `heavy_swing` / `heavy_swing_2` (overhead, then lunging bash) via
PlayerCombat.next_heavy_clip() — no gameplay change, heavy chains still don't exist
(§10.2). (d) Locked-on and backstep dodges pick `dodge_back/left/right` by dodge
direction relative to facing (upright hops — no more forward-roll-facing-up); free
directional dodge unchanged (turns + rolls). (e) Guard strafe swaps `block_pose` for the
looping `block_walk` while moving. Six new Mixamo clips fetched (dialog protocol held;
strafe exported In Place; left/right verified mirrored via hips-X motion profile),
GLB reassembled (assemble_v7, 16 clips × 117 tracks), art_review cycle extended to all
16. Live-verified in game (chain shows two silhouettes, heavies alternate, backstep hops
upright at 5.3 m/s) and in art_review (labeled stills of all six). 27/27 suites green.

**M7/M2 — real combo chains + the attack-clip rebuild** (Shehab 2026-07-18: "the light
attack animation looks so weird… I need a 3~4 combo for light and 2~3 for heavy").
Designed via a 12-agent survey/design/judge workflow; the array-chain design won.
*Gameplay:* `PlayerCombat` now exports `light_chain`/`heavy_chain` as `Array[AttackData]`
(replacing `light_attack_1/2` + `heavy_attack`); the array length IS the cap. AttackState
carries a chain identity, so a light press can never queue a heavy link or the reverse, and
it stores the resolved follow-up (`_queued_next`) instead of a bool. The combo window moved
into data as `AttackData.chain_queue_recovery_only`: lights queue from the active frames
(fluid), heavies only once their active frames resolve (committed). New
`player_light_3.tres` (18 dmg / 15 stam, 1.03 s) and `player_heavy_2.tres` (22 dmg /
26 stam, 1.45 s). **The heavy follow-up costs MORE stamina for LESS damage than the
opener and recovers longer**, so chaining heavies is a deliberate trade and mashing stays
punished (§10.1); the opener keeps its §10.2 punish risk. `next_heavy_clip()` alternation
is gone — each link names its own clip.
*Art:* the whole attack set was rebuilt from ONE source, Mixamo's Pro Sword And Shield
Pack, after motion-profiling proved the old light clips were deep crouching lunges (hips
drop ~22, travel ~125) — which is exactly what Shehab saw. New clips stay upright
(drop 1–7) and each is trimmed so its contact frame lands on the hitbox window; all five
attack clips now play within 4% of natural speed (no time-scale distortion). GLB v8 =
17 clips × 117 tracks.
**CANON DELTA — needs Shehab's ruling:** §10.2 grants the player NO heavy chain (it lists
heavy as a single attack; multi-hit combos belong to enemies/boss, §13.2). The 3-link light
chain is compliant (§10.2 allows "two or three"), so a FOURTH light hit would also need an
amendment. GDD.md is locked and was NOT edited — proposed §10.2 addition is in the report.
27/27 suites green, including new assertions for the three-link chain, the heavy queue
window, and per-link clip wiring.

**M7 — baked root motion removed (the slide-and-teleport bug)** (Shehab 2026-07-18: "the
animation makes the character move a lot forward but when it finishes he magically
teleports back"). Every Mixamo clip baked travel onto the Hips bone, so the mesh slid
away while the body stayed where code put it, then snapped back on clip end. Measured in
the SHIPPED asset, not just the sources: heavy_swing 238 units (~2.4 m), dodge_back 219,
dodge_roll 151, death_fall 108 — all 17 clips affected. GDD §20.3 already forbids this
("do not mix uncontrolled imported root motion and script velocity without a clear
owner"); code owns displacement everywhere (`forward_motion`, `dodge_speed`,
`move_with_input`), so the clips were the violation. A 6-agent audit confirmed nothing in
the project reads root motion — there is no AnimationTree and no `get_root_motion_*` call
anywhere — so removing it breaks nothing.
*Fix (assemble_v10):* the assembly now subtracts the straight line from each clip window's
first Hips value to its last, rather than zeroing the channel. That kills net drift AND
the mid-action start offset from trimming while PRESERVING sway around that line — run's
per-stride hip drive, idle's weight shift, flinch's knockback all survive (verified: net
drift 0.000 on all 17 clips, sway still 5–43 units). Zeroing outright, the first attempt,
flattened that authored motion for no benefit on the 5 clips that never drifted.
*Second half of the same bug — ROTATION:* the audit caught that trimming had also left
net pelvis YAW (heavy_swing_2 166 deg, swing_3 57, heavy_swing 25), which counter-spins
the model on blend-out exactly like the translation snapped it. Cause was mine: the source
clips are all yaw-neutral over their full length, and the v8 windows cut mid-spin. New
windows chosen yaw-neutral at the same lengths (scan_windows.py): now 0.2/0.5/1.2/4.3/1.1
deg. Gameplay clip lengths unchanged.
*Guard:* `tests/animation/root_motion_test.tscn` fails if any clip in the shipped GLB
carries net horizontal drift — verified to FAIL on the pre-fix asset (naming all 10
offenders) and pass on the fixed one, so a future re-export cannot silently regress it.
`tools/check_root_motion.gd` prints per-clip drift vs sway. 27/27 suites green.
**Checkpoint-review remediation pass (2026-07-18).** A full audit of plan vs canon vs code
vs assets vs tests produced a status correction and a batch of unblocked engineering:
- **Pushed 18 local commits to origin** — the entire M7 art run, including the only real
  asset in the project, had existed on one disk. Highest-value risk reduction available.
- **First packaged build ever** (`export_presets.cfg`, Windows x86_64, dead assets excluded:
  the superseded unrigged GLB, 30 per-part JPGs, art_review, tests/tools/docs). Boots clean —
  Vulkan init, zero errors, zero warnings. §25.5 defines done as passing "in a packaged
  development build"; until now no feature had ever met that bar.
- **Weapon sockets exist.** `HumanoidRig` now builds Blade/Shield `BoneAttachment3D` mounts on
  the hand bones when an imported visual lacks them, so W1/W2 socket the day the art lands —
  and C2–C5 inherit it with no per-asset setup. The GLB was NOT rebuilt for this.
- **Clip cross-fades** (`action_blend_seconds`, `locomotion_blend_seconds`, per-clip overrides,
  and a longer blend for combo links) — item (1) of the deferred animation-polish list, which
  was misfiled as art work when it is rig code.
- **Dialogue externalised.** ~20 hardcoded district lines moved into `strings.csv`; NPC name
  and prompt are now translated as parts rather than composed-then-translated (a composed
  "Name: line" can never match a key, and name-first order is not universal, §5.2).
- **Two new suites for silent-failure areas** (25 total): `camera_rig_test` (14 assertions on
  yaw basis, pitch clamps, invert-Y, spring arm, and camera-relative forward/strafe — the
  camera owned every movement direction with zero coverage) and `chapter_ending_test`
  (the post-gate navmesh rebake actually reconnects the arena, and a defeated Captain stays
  defeated across a level reload and a save/load round trip).

**Known follow-up, NOT caused by this fix:** `walk_reference_speed` (3.0) and
`run_reference_speed` (6.0) on HumanoidRig were never retuned to the imported clips'
authored speeds, so feet skate against body speed during ordinary locomotion, and
`run_speed_threshold` 6.5 means the run clip only appears while sprinting. Pre-existing;
needs a measurement pass before retuning (two audit agents disagreed on the unit scale by
2x, so the numbers must be re-derived rather than taken from the audit).

Automated tests (run headless after `--import`, keep green): `tests/movement/movement_smoke_test.tscn`, `tests/combat/components_smoke_test.tscn`, `tests/combat/hitbox_pipeline_test.tscn`, `tests/combat/player_attack_test.tscn`, `tests/combat/player_defense_test.tscn`, `tests/combat/player_heal_test.tscn`, `tests/enemies/light_soldier_test.tscn`, `tests/saving/save_manager_test.tscn`, `tests/saving/checkpoint_test.tscn`, `tests/saving/shortcut_door_test.tscn`, `tests/ui/pause_menu_test.tscn`, `tests/ui/title_flow_test.tscn`, `tests/ui/settings_test.tscn`, `tests/levels/courtyard_slice_test.tscn`, `tests/animation/rig_animation_test.tscn`, `tests/enemies/elite_guard_test.tscn`, `tests/enemies/group_combat_test.tscn`, `tests/levels/district_test.tscn`, `tests/narrative/narrative_flow_test.tscn`, `tests/enemies/captain_boss_test.tscn`, `tests/ui/credits_localization_test.tscn`,
`tests/animation/visual_swap_test.tscn`, `tests/animation/root_motion_test.tscn`, `tests/movement/camera_rig_test.tscn`, `tests/levels/chapter_ending_test.tscn`, `tests/levels/golden_path_test.tscn`, `tests/ui/dev_overlay_test.tscn`.

**Playthrough pre-flight pass (2026-07-30).** Cleared the blockers that would have wasted or
corrupted the owner's playthrough session:
- **Committed the environment/vista work** (47 MB, 17 GLBs, background skyline) that had been
  sitting untracked on one disk — the same single-disk failure mode the previous checkpoint
  flagged. Verified before committing rather than assumed: no colliders in any GLB, not in the
  `navigation_geometry` group, district navmesh assertions unchanged.
- **Gated the debug HUD** (`OS.is_debug_build()`), which was instanced unconditionally in BOTH
  shipping levels with no export exclusion — the FPS/state panel was reaching players. Guarded
  by `tests/ui/dev_overlay_test.tscn`.
- **Corrected SMOKE_TEST**: it described the vanished placeholder blade (weapons are carried
  now), a 2-link light chain (it is 3), and made the heavy chain a pass criterion when §10.2
  grants the player no heavy chain — that last one is now flagged as awaiting Shehab's ruling
  rather than presented as a QA item.
- **Fixed foot skate.** The rig's reference speeds were never matched to the imported clips.
  Measured the authored gait from the toe bones (walk 1.2 m/s, run 3.5 m/s), set
  `run_speed_threshold` to 2.0 — so ordinary movement at 5 m/s correctly uses the run clip,
  since 5 m/s IS a jog — and raised the run playback clamp to cover sprint. Skate dropped from
  ~3 m/s to under 0.5. Overridden on the player rig, not the shared defaults, so the box
  mannequins (which have no `run` clip) are untouched.
- **Rehearsed the chapter** with `tests/levels/golden_path_test.tscn`: spawn → wounded soldier →
  checkpoint rest → burned approach → scholar → archive → elite → gate → arena → Captain. All
  beats fire. Two things it taught: the narrative zones are small enough that being ~6 m off
  misses them entirely, and the chapter ending only wires up when the player physically crosses
  the arena threshold at z=−32.75.

27/27 suites green.
