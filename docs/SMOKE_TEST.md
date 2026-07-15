# Smoke Test Checklist — The Last Abbasid

Run after every milestone (and before tagging). Launch = F5 in the editor, or the godot MCP `run_project`.

## Milestone 0 — Bootstrap

- [ ] Project opens in the editor with no errors in the Output/Debugger panels.
- [ ] Running the project shows the bootstrap screen (title, version line, input status).
- [ ] Holding W/A/S/D, Q, E, R, Shift, Space shows the matching action names under "Held actions".
- [ ] Mouse buttons (left/right/middle) and wheel update "Last action".
- [ ] "Gamepads" line shows `none detected` without a pad, or the pad name with one. *(Physical gamepad check deferred — no pad available.)*
- [ ] Pressing E routes to the movement arena (once M1 exists).
- [ ] `git status` shows no `.godot/` files.

## Milestone 1 — Graybox movement

- [ ] Bootstrap → E loads the movement arena; mouse becomes captured.
- [ ] WASD moves the player relative to the camera; character turns toward movement direction.
- [ ] Holding Shift sprints (HUD state shows `Sprint`, speed rises to sprint value).
- [ ] Releasing input decelerates to `Idle` (HUD state returns, speed ~0).
- [ ] Mouse orbits the camera; pitch clamps at both extremes; Esc toggles mouse capture.
- [ ] Camera spring arm shortens against the pillar / alley / walls instead of clipping through.
- [ ] Middle mouse locks onto the dummy (player strafes facing it inside lock distance); walking far away auto-releases.
- [ ] Player cannot leave the arena (perimeter walls hold, including sprint + ramp jump attempts).
- [ ] Ramp walks up onto the platform smoothly; walking off the platform lands without errors.
- [ ] Debug HUD shows FPS, speed (m/s), state name, joypad count.
- [ ] Frame-rate independence: traversal feels/measures the same with `Engine.max_fps` 30 vs 144 (temporarily settable in `movement_arena` or via `--fixed-fps` testing).
- [ ] No recurring errors in the debugger after 2–3 minutes of play.

## Milestone 2 — Combat sandbox

Automated (headless-runnable, keep green): `tests/combat/components_smoke_test.tscn`,
`tests/combat/hitbox_pipeline_test.tscn`, `tests/combat/player_attack_test.tscn`.

Manual, in the movement arena:

- [ ] Left-click swings: the gold blade appears, brightens during the active window, vanishes after.
- [ ] Hitting a dummy: flash, HP label drops, brief hit-stop freeze on contact.
- [ ] A second left-click during a swing chains into light attack 2; clicking during the windup does nothing.
- [ ] Right-click heavy: slower windup, bigger damage (28), stronger forward push.
- [ ] Stamina bar drops per swing and while sprinting; refills after a short pause.
- [ ] Whiffed swings still cost stamina.
- [ ] Near-zero stamina: attacks refuse to start.
- [ ] Killing a dummy: it grays out, label reads DEAD, lock-on releases, respawns after ~3 s at full HP.
- [ ] Lock-on (middle mouse): player strafes facing the dummy while moving.
