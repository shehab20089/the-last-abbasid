# Development Plan — The Last Abbasid

Working plan derived from the canonical GDD ([docs/GDD.md](GDD.md), §26 milestones, §27 backlog).
The GDD is the single source of truth; this file only tracks execution status.

**Engine:** Godot 4.7.1-stable (pinned) · Forward+ · Windows PC first · typed GDScript.

## Milestone status

| Milestone | Content | Status |
|---|---|---|
| M0 — Project bootstrap | Git, folder structure, input map, collision layers, autoloads, bootstrap scene, standards docs | ✅ complete (2026-07-15) |
| M1 — Graybox movement slice | Player movement, orbit camera + collision, lock-on foundation, graybox arena, target dummy, debug HUD | ✅ complete (2026-07-15) |
| M2 — Combat sandbox | Health/stamina, AttackData, light/heavy attacks, hitbox/hurtbox, block, parry, dodge, hit reactions, death/respawn | 🔨 in progress |
| M3 — First complete enemy | Light soldier: navigation, perception, positioning, attacks, reactions, engagement coordinator | ⬜ |
| M4 — Vertical slice encounter | Courtyard, checkpoint, two enemy types, healing, shortcut, save/load, HUD + pause | ⬜ |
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

**M2 — combat sandbox**: health/stamina components, `AttackData` resource, light/heavy attacks, hitbox/hurtbox pipeline, block/parry/dodge, hit reactions, death/respawn — per GDD §26 Milestone 2 deliverables.

Automated movement test: `tests/movement/movement_smoke_test.tscn` (simulated input; prints PASS/FAIL and quits — run headless via `--headless --path . res://tests/movement/movement_smoke_test.tscn`). Keep it green as combat work begins.
