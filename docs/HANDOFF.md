# Handoff — continuing this project on another PC

This document carries everything from the original development sessions that does not live
in code, so Claude Code on any machine can pick up exactly where we left off.
Read together with [CLAUDE.md](../CLAUDE.md) (standing rules), [GDD.md](GDD.md) (locked
canon), [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md) (live status), and
[SMOKE_TEST.md](SMOKE_TEST.md) (manual checklists).

**First message to Claude on the new PC** (suggestion):
> Read CLAUDE.md and docs/HANDOFF.md, set up the machine per the setup section, verify the
> test suite runs green, then continue with the next task in docs/DEVELOPMENT_PLAN.md.

---

## 1. New-machine setup

1. **Godot 4.7.1-stable** (Windows x64). Download the official build and note the full exe
   path — call it `<GODOT>` below. The version is pinned; do not upgrade casually.
2. **Clone**: `git clone https://github.com/shehab20089/the-last-abbasid`
3. **First import** (mandatory before anything runs):
   `<GODOT> --headless --path <repo> --import`
   (One-time note: if translation catalogs ever get deleted, the first import logs
   missing-`.translation` errors, then generates them; a second import is clean.)
4. **Verify green** — run any suite, e.g.
   `<GODOT> --headless --path <repo> res://tests/levels/district_test.tscn`
   Exit code 0 and `... finished: 0 failure(s).` = good. The full list is at the bottom of
   DEVELOPMENT_PLAN.md (22 suites at handoff time).
5. **godot-mcp** (the MCP server Claude uses to run/inspect the game live):
   - It is the npm package `@coding-solo/godot-mcp` (github.com/Coding-Solo/godot-mcp).
   - Install: `npm install -g @coding-solo/godot-mcp` (any Node ≥ 18; on the original
     machine a portable Node lived at `~/.claude/tools/nodejs` because nothing was on PATH —
     a normal Node install is fine).
   - Register in `~/.claude.json` under `mcpServers` (adjust the three paths):
     ```json
     "godot": {
       "command": "<path-to>/node.exe",
       "args": ["<global-node_modules>/@coding-solo/godot-mcp/build/index.js"],
       "env": { "GODOT_PATH": "<GODOT>" }
     }
     ```
   - Direct `node.exe <build/index.js>` invocation is deliberate: npm `.cmd` shims fall back
     to bare `node` and break when Node is not on PATH.
   - Usage pattern: `run_project` → `get_debug_output` → `stop_project` for live-boot checks
     of the real game. For self-quitting test scenes use CLI capture instead (MCP loses
     output when the process exits itself).

## 2. Where the project stands (2026-07-16)

- **Git**: branch `master`; tags `m0-bootstrap`, `m1-movement`, `m2-combat`.
- **Milestones**: M0–M2 done+tagged. M3/M4/M5 feature-complete and test-green — tags
  `m3-enemy`, `m4-slice`, `m5-chapter` await Shehab's manual playthrough (one full chapter
  run covers all three; checklists in SMOKE_TEST.md). M6 nearly done: Captain boss actor,
  arena + gate + boss bar + real Beat 6 ending, credits + legal notices, localization
  foundation are all in. **The only remaining M6 deliverable is chapter balancing**, which
  waits on Shehab's playthrough notes (difficulty, pacing, boss feel, §26 runtime target
  90–120 min — the graybox run is far shorter today; density grows with balancing).
- **The game today**: F5 → title → intro card → full district (10 areas, 3 brazier
  checkpoints, archive shortcut, NPCs, objectives, 3 manuscript collectibles) → elite at the
  final gate → unseal the gate → the Captain (guard, two combo families, non-parryable
  breaker, gap closer, phase two) → Beat 6 ending → title. Saves/continue/death loops all
  work; 22 automated suites green.
- **Next after balancing**: M7 — real art/animation/audio replacing placeholders (see
  ART_ASSET_LIST.md; the import/retarget pass is the next code work), accessibility (§18),
  controller QA (**needs a physical gamepad** — bindings exist since M0, never verified),
  performance, playtests. Then M8 release candidate (save migration lock, licensing audit —
  keep the per-asset provenance log).

## 3. Commit history at handoff (newest first)

```
1d4d1ae docs: art asset sheet + AI toolchain recommendation (GDD 19-20)
8d8b02e M6: credits + legal notices, localization foundation (GDD 17.2, 21.3)
155323e M6: Captain arena - gate opening, boss bar, Beat 6 ending (GDD 13.4)
c586d49 M6: Captain boss actor - guard, two families, phases (GDD 13)
bb73385 M5: narrative pass - intro, NPCs, triggers, collectibles, ending (GDD 6.4)
2205330 M5: district graybox - ten areas, full roster, three checkpoints (GDD 14.1)
3c1919e M5: group combat - token rotation, secondary pressure, orbiting (11.4)
e5137a8 M5: elite guard - combo, gap close, healing punish (GDD 11.3)
1445cd3 M5: animation foundation - shared articulated rig + code-built clips
248b461 M4: courtyard vertical slice (+ earlier M4 slices: save/checkpoint,
        healing, shortcut door, pause, title/continue, settings)
...     M0-M3 bootstrap, movement, combat sandbox, light soldier
```

## 4. Decisions and preferences from the chat (the user is Shehab)

- Work proceeds **slice by slice**; Shehab says "continue" and the next smallest task from
  DEVELOPMENT_PLAN runs end-to-end (implement → import → tests → regression → MCP boot →
  docs → commit → §0.1(8) report). He asks for progress summaries periodically.
- **No gamepad available** — controller bindings are defined but physically unverified;
  deferred to M7. Do not claim controller verification.
- Milestone "feel" criteria are HIS to judge — automated tests cover the technical exit
  criteria; tags wait for his playthroughs.
- Placeholder capsules were replaced by the shared mannequin rig in M5 by his approval; real
  models are an M7 swap (rig internals + RigAnimations only).
- Editor re-saves by Shehab (uid churn, main-scene changes) are intentional — keep them,
  commit churn separately, never revert or comment on them.
- Art: he will generate assets with AI tools per docs/ART_ASSET_LIST.md (style board first;
  Meshy/Tripo for characters; Mixamo + Cascadeur/video-mocap for animation; Blockade Labs
  skybox; Recraft UI motifs). Absolute rule: no AI-generated Arabic text ever (§5.2 review).
- Localization: `ar` column ships EMPTY pending human language review; the visible language
  picker joins settings only when reviewed content exists. `GameSettings.locale` is
  config-settable ("en"/"ar").
- Claude should keep using the **godot MCP** for live verification runs.

## 5. Key runtime/world facts not obvious from a quick read

- Save schema (§22.12): `user://savegame.json` — chapter/checkpoint ids, `world_flags`
  (all narrative one-shots + door/gate states), `collectibles` (manuscript ids, saved the
  moment they're taken), play time. Settings live separately in `user://settings.cfg`.
- Story flags: `chapter_intro_seen`, `met_wounded_soldier`, `scholar_warned`,
  `saw_burned_approach`, `archive_reached`, `archive_shortcut_open`, `captain_gate_open`,
  `captain_defeated`.
- District landmarks: spawn (44,0.05,30) guard yard; checkpoints `guard_post` (40,0.05,24),
  `safe_courtyard` (−6,0.05,15), `final_gate` (−9,0.05,−19.5); archive door (20.5,0,−7);
  elite post (−2,0.05,−24); arena beyond the seal, Captain at (−2,0.05,−45).
- The mandatory rooftop ramp route is the ONLY south↔north link; ramps are rotated scaled
  unit boxes whose top faces end exactly flush at floor y0 and platform top y3.
- Boss numbers are first-pass: 340 hp, poise 22, guard meter 70, phase two at 50%.
- Enemy classification in tests: boss = `profile.phase_two_threshold > 0`; elite =
  `punishes_healing` and not boss; armored = `poise > 0`; else light.
- Root-level-runner pattern for tests that change scenes (`title_flow`, `narrative_flow`):
  the runner attaches to the tree root so `change_scene_to_file` can't free it.

## 6. Claude memory note

The original machine's Claude auto-memory was keyed to a local path and does NOT travel.
Everything it contained has been folded into CLAUDE.md and this file. On the new PC, Claude
will rebuild its own memory from these documents — nothing else is needed.
