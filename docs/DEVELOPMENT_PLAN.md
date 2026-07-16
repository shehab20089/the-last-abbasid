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
| M4 — Vertical slice encounter | Courtyard, checkpoint, two enemy types, healing, shortcut, save/load, HUD + pause | 🔨 in progress — checkpoint + SaveManager foundation done |
| M5 — Chapter content | Full district graybox, three enemy variants, narrative triggers, encounter placement | ⬜ |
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

**M4 underway.** Done: SaveManager autoload (§22.12 versioned schema, atomic writes, §25.3 corrupted/old-version rejection), GameSession checkpoint + world-flag + play-time state, the single interaction interface (§9.5), the brazier Checkpoint with HUD prompt, death→respawn-at-checkpoint, enemy resets on rest/respawn (§7.3, §14.4), and the healing item (§9.4: 3 charges, interruptible drink with the heal landing at the animation-hook point, HUD pips, checkpoint/respawn refills, charge-on-start so careless healing is punishable, never applies after death). Shortcut door done (§22.13 proven end-to-end: open → flag saved immediately → survives death → a reloaded level re-applies the flag and starts open; alley door in the arena). Pause menu done (§17.2: Esc pauses/resumes, gameplay + play time freeze, Resume/Quit with controller focus nav §25.4; the camera rig's Esc-capture dev hack is retired — the menu owns the mouse swap). Title screen + continue flow done (§17.2/§25.3: boots to title, Continue gated on a valid save, New Game with overwrite confirmation, Return-to-Title confirmation in the pause menu, SceneRouter spawns the player at the saved checkpoint with world flags applied). Settings menu done (§17.3 foundation: GameSettings autoload → user://settings.cfg separate from the save §25.3; Master/Effects/Dialogue/Ambience buses; live mouse/stick sensitivity + invert-Y consumed by the camera; fullscreen + VSync; opened from title and pause). Remaining M4 slices: courtyard graybox with a second enemy-type encounter, temporary ambience. Deferred §17.3 items (need their systems first): subtitles + size, camera shake strength, vibration strength, resolution list, remapping.

Automated tests (run headless after `--import`, keep green): `tests/movement/movement_smoke_test.tscn`, `tests/combat/components_smoke_test.tscn`, `tests/combat/hitbox_pipeline_test.tscn`, `tests/combat/player_attack_test.tscn`, `tests/combat/player_defense_test.tscn`, `tests/combat/player_heal_test.tscn`, `tests/enemies/light_soldier_test.tscn`, `tests/saving/save_manager_test.tscn`, `tests/saving/checkpoint_test.tscn`, `tests/saving/shortcut_door_test.tscn`, `tests/ui/pause_menu_test.tscn`, `tests/ui/title_flow_test.tscn`, `tests/ui/settings_test.tscn`.
