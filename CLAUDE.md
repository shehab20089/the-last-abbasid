# The Last Abbasid — Claude Code project instructions

Grounded 3D third-person historical action game (fall of Baghdad, 1258). Godot **4.7.1-stable**
(pinned), Forward+, typed GDScript, Windows PC first. Chapter One: sword-and-shield only.

**New machine or fresh session? Read [docs/HANDOFF.md](docs/HANDOFF.md) first** — machine
setup (Godot exe, godot-mcp), full project state, and session history live there.

## Canon and status

- **`docs/GDD.md` is LOCKED canon.** §0.1 AI-editor rules and §2.2 non-goals are binding.
  Every implementation report states: files changed / assumptions / how to test in Godot /
  limitations / next smallest task (§0.1(8)). Smallest solution that satisfies the spec (§0.2).
- Live status: `docs/DEVELOPMENT_PLAN.md` (milestone table + running log).
  Manual checklists: `docs/SMOKE_TEST.md`. Asset production: `docs/ART_ASSET_LIST.md`
  + `docs/AUDIO_ASSET_LIST.md`.
- Content policy (non-negotiable): respectful religious treatment (§5.3), no sacred text in
  casual/damaged contexts, **never AI-generate or invent Arabic text** (§5.2 requires human
  review — English placeholder until then), no music soundtrack (§21.1), no magic, enemies
  are not caricatures, subtle blood only.

## Standing workflow (user-approved, per slice)

1. Implement the next smallest task from DEVELOPMENT_PLAN's "remaining" notes.
2. `godot --headless --path . --import` (MANDATORY after adding any `class_name` script or
   scene — the global class cache is stale otherwise and headless test scenes hang forever).
3. Run the affected test suites, then the FULL regression (all suites in `tests/`; each
   prints `... finished: N failure(s).` and self-quits with exit code).
4. Live-boot check via the godot MCP: `run_project` → wait → `get_debug_output` (expect zero
   errors) → `stop_project`. (MCP output is lost for self-quitting scenes — use CLI capture
   for tests, MCP for the real game.)
5. Update `docs/SMOKE_TEST.md` + `docs/DEVELOPMENT_PLAN.md`.
6. Small, spec-cited commit. Report per §0.1(8), naming the next smallest task.

Headless test run (bash):
`"<godot.exe>" --headless --path "<repo>" res://tests/<area>/<name>.tscn > out.txt 2>&1`
— exit 0 = pass. Suites live under `tests/movement|combat|enemies|saving|ui|levels|animation|narrative`.

## Commit rules

- NEVER put double quotes inside commit messages (PowerShell/pathspec mangling).
- Commit engine sidecars: `.gd.uid`, `.import`, `localization/*.translation`.
- The user's editor re-saves scenes with `uid=`/`unique_id=` churn — PRESERVE it, commit it
  separately as `dev: editor re-save churn`. Never revert or mention user-made scene edits.
- `.godot/` stays ignored.

## Architecture in one paragraph

Composition + Resources + signals (§22). Autoloads: GameSession (session/flags/collectibles),
SceneRouter, SaveManager (`user://savegame.json`, versioned, atomic), GameSettings
(`user://settings.cfg`, incl. `locale`). Combat: Hitbox/Hurtbox Area3Ds → DamageReceiver
(§10.5 order: i-frames → parry → frontal block/guard → health) → Health/Stamina components.
Actors: ActorStateMachine with per-state nodes; enemies share one controller + EnemyProfile
resources (variants are .tres files, the Captain is the one subclass). All humanoids render
through ONE shared rig (`scenes/characters/shared/humanoid_rig.tscn`) + code-built clips
(`RigAnimations`) — real art replaces rig internals + clip library, never gameplay code
(§22.9/§19.2). Collision layers are named in project.godot exactly per §22.10.

## Critical Godot 4.7 gotchas (each cost real debugging time)

- Hand-written .tscn: typed **Node** exports resolve null — use NodePath/StringName exports
  resolved in `_ready`. Plain NodePath exports are fine.
- NavigationAgent3D `path_desired_distance` must exceed navmesh height quantization (baked
  polys sit ~0.5 above the floor): use 1.0, `target_desired_distance` 0.6, bake radius 0.5.
- Navmesh erosion: walkable gaps need > 2×agent_radius (1.0 m) with margin or the baked mesh
  disconnects even though the player fits. Level tests assert connectivity via
  `NavigationServer3D.map_get_path` (compare XZ of path end vs target, tol 1.5).
- Area3D `monitoring` can't toggle during physics flush — Hitbox uses an armed flag +
  `set_deferred`; tests allow one extra physics frame.
- EnemyProfile .tres resources are SHARED — `profile.duplicate()` before mutating (the
  Captain does this in `_ready` for phase two).
- Enemies in tests fight back: wait for player state `Idle` before tapping inputs; retry
  loops are the standard pattern. Player heavy→light chains do NOT exist — wait for Idle.
- Graybox uses ONE unit BoxMesh/BoxShape scaled per StaticBody3D transform (physics + nav
  bake handle non-uniform scaled static boxes; editor shows cosmetic warnings).
- Quitting while audio plays logs 1–2 leaked-ObjectDB lines at exit — engine teardown
  ordering, cosmetic, documented in `wind_ambience.gd`.
- Layer-0 colliders drop out of nav bakes — opening the boss gate rebakes the navmesh.
- Movement arena: raised platform occupies part of the NE — stage test fights in the open
  SW quadrant (around x −14, z 3..8).
