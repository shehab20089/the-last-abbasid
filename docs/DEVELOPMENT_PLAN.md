# Development Plan — The Last Abbasid

Working plan derived from the canonical GDD ([docs/GDD.md](GDD.md), §26 milestones, §27 backlog).
The GDD is the single source of truth; this file only tracks execution status.

**Engine:** Godot 4.7.1-stable (pinned) · Forward+ · Windows PC first · typed GDScript.

## Milestone status

| Milestone | Content | Status |
|---|---|---|
| M0 — Project bootstrap | Git, folder structure, input map, collision layers, autoloads, bootstrap scene, standards docs | ✅ complete (2026-07-15) |
| M1 — Graybox movement slice | Player movement, orbit camera + collision, lock-on foundation, graybox arena, target dummy, debug HUD | ✅ complete (2026-07-15) |
| M2 — Combat sandbox | Health/stamina, AttackData, light/heavy attacks, hitbox/hurtbox, block, parry, dodge, hit reactions, death/respawn | 🔎 feature-complete — pending Shehab's manual feel pass, then tag `m2-combat` |
| M3 — First complete enemy | Light soldier: navigation, perception, positioning, attacks, reactions, engagement coordinator | 🔎 feature-complete — pending Shehab's manual feel pass, then tag `m3-enemy` |
| M4 — Vertical slice encounter | Courtyard, checkpoint, two enemy types, healing, shortcut, save/load, HUD + pause | 🔎 feature-complete — pending Shehab's playthrough, then tag `m4-slice` |
| M5 — Chapter content | Full district graybox, three enemy variants, narrative triggers, encounter placement | 🔨 in progress — animation foundation done |
| M6 — Boss & full alpha | Captain boss, arena, balancing, menus/settings, localization foundation | ⬜ |
| M7 — Beta polish | Final anim/audio, profiling, accessibility, controller polish, playtests | ⬜ |
| M8 — Release candidate | Final build, save migration lock, legal/licensing audit, release checklist | ⬜ |

## Conventions

- Milestone completion = exit criteria in GDD §26 pass + smoke test ([SMOKE_TEST.md](SMOKE_TEST.md)) clean + annotated git tag (`m0-bootstrap`, `m1-movement`, ...).
- Coding rules: [CODING_STANDARDS.md](CODING_STANDARDS.md).
- Scenes/scripts are authored as text; every change is verified by actually running the project before commit.
- Deferred items are tracked here, not silently dropped.

## Deferred / open items

- **Controller physical verification** — bindings for gamepad are defined in the input map from M0, but no gamepad is currently available. Re-run the full smoke test with a pad before M4 exit.
- **SaveManager autoload** — deliberately not created until checkpoints exist (~M4), per GDD smallest-solution rule (§0.2).
- **Pause menu** — Esc currently toggles mouse capture as a dev convenience; real pause flow arrives with M4 UI work.

## Current focus

**M3 — first complete enemy is feature-complete.** The light soldier guards, perceives with a line-of-sight ray (no wall vision), navigates on a runtime-baked navmesh, holds combat distance instead of body-blocking, telegraphs and attacks through the shared hit pipeline, staggers under player pressure, is interrupted + punished when parried, dies once and cleans up, and returns to its post and resets after losing the player. The engagement-token coordinator (GDD §11.4) is in place, trivially exercised with one enemy.

Next: Shehab's manual feel pass for M3 (SMOKE_TEST.md M3 section — "readable and enjoyable" is the human criterion) → tag `m3-enemy`.

**M4 underway.** Done: SaveManager autoload (§22.12 versioned schema, atomic writes, §25.3 corrupted/old-version rejection), GameSession checkpoint + world-flag + play-time state, the single interaction interface (§9.5), the brazier Checkpoint with HUD prompt, death→respawn-at-checkpoint, enemy resets on rest/respawn (§7.3, §14.4), and the healing item (§9.4: 3 charges, interruptible drink with the heal landing at the animation-hook point, HUD pips, checkpoint/respawn refills, charge-on-start so careless healing is punishable, never applies after death). Shortcut door done (§22.13 proven end-to-end: open → flag saved immediately → survives death → a reloaded level re-applies the flag and starts open; alley door in the arena). Pause menu done (§17.2: Esc pauses/resumes, gameplay + play time freeze, Resume/Quit with controller focus nav §25.4; the camera rig's Esc-capture dev hack is retired — the menu owns the mouse swap). Title screen + continue flow done (§17.2/§25.3: boots to title, Continue gated on a valid save, New Game with overwrite confirmation, Return-to-Title confirmation in the pause menu, SceneRouter spawns the player at the saved checkpoint with world flags applied). **M4 is feature-complete.** All §26 deliverables exist: the courtyard slice (`scenes/levels/chapter_01/courtyard_slice.tscn` — entry plaza with fountain + brazier checkpoint, market lane with two light soldiers, inner courtyard with the gate landmark and the armored soldier, shortcut-door loop back to the checkpoint), two enemy types (armored soldier: EnemyProfile poise so light hits don't stagger it but heavies do, §11.2; heavier cleave; slower; steel-blue identity), healing, save/load + continue, HUD + pause + settings, temporary ambience (baked wind loop on the Ambience bus) and effects (dust + ember particles). Level-mode spawners keep the slain down until a checkpoint rest or respawn resets the region (§7.3/§14.4). The game flow (New Game/Continue) targets the courtyard; the movement arena remains the test level.

The technical exit criteria (death/retry loop, checkpoint persistence) are automated; the human ones (10–15 minute completion, readable visual direction) are Shehab's playthrough — then tag `m4-slice` (and `m3-enemy`, also awaiting his pass). Deferred §17.3 settings items unchanged. Known cosmetic quirk: quitting mid-audio logs one engine-side leaked-instance line at exit (teardown ordering, documented in wind_ambience.gd).

**M5 progress — group combat done.** The §11.4 rules are now fully live: the primary commit token is held only for the duration of a swing (attack cooldowns rotate it naturally between fighters — verified: all three soldiers in a 3v1 take turns, never two committed at once), one SECONDARY presses in just outside strike reach while circling slowly (its commit reach includes the pressure gap, covered by the attack lunge), and everyone else orbits the ring — worst measured standstill 2.1 s. Combo follow-ups re-claim the token atomically so a chain is one commit.

**M5 progress — elite guard done.** The third and final Chapter One enemy variant (§11.3) exists and is test-verified: fast decisions (0.15s ticks), a two-hit combo (primary chains into the secondary through a shortened recovery, both readable), a lunging gap-closer (forward_motion 2.8), healing punished through its cooldown at 1.75× reach, mid-tier poise (6), a shorter parry-punish window (1.0s), and a crimson identity. New shared mechanics — combo chaining and heal punishment — are profile-driven (`combo_chance`, `punishes_healing`), so the boss can reuse them (§12.1: the boss reuses base states with a dedicated profile). The elite is deliberately placed in no level yet ("limited use"); it debuts with the district graybox. Feinting (§11.3 "only if readable") is deferred to boss work.

**M5 began with the animation foundation.** The capsules are gone: player and enemies share one articulated placeholder rig (`scenes/characters/shared/humanoid_rig.tscn`, §19.2 one humanoid foundation) with a code-built clip library (`RigAnimations`: idle, walk, swing, heavy_swing, block_pose, dodge_roll, flinch, heal_drink, death_fall). The rig IS the animation controller (§22.9 single owner); states/controllers call its API only, and action clips time-scale to AttackData durations so gameplay timing is unchanged (data remains the timing source of truth at placeholder stage — real animation events take over when authored assets land, §20.4). Swapping in real character models later means replacing the rig scene internals + `RigAnimations`, touching no gameplay code. Remaining M5: full district graybox, elite (third) enemy variant, narrative triggers + NPC moments, encounter placement, group-combat polish (token rotation, orbiting), full checkpoint path, chapter start/ending.

Automated tests (run headless after `--import`, keep green): `tests/movement/movement_smoke_test.tscn`, `tests/combat/components_smoke_test.tscn`, `tests/combat/hitbox_pipeline_test.tscn`, `tests/combat/player_attack_test.tscn`, `tests/combat/player_defense_test.tscn`, `tests/combat/player_heal_test.tscn`, `tests/enemies/light_soldier_test.tscn`, `tests/saving/save_manager_test.tscn`, `tests/saving/checkpoint_test.tscn`, `tests/saving/shortcut_door_test.tscn`, `tests/ui/pause_menu_test.tscn`, `tests/ui/title_flow_test.tscn`, `tests/ui/settings_test.tscn`, `tests/levels/courtyard_slice_test.tscn`, `tests/animation/rig_animation_test.tscn`, `tests/enemies/elite_guard_test.tscn`, `tests/enemies/group_combat_test.tscn`.
