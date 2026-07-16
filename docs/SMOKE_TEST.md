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

### Defense (practice against DummyB — the one that fights back)

- [ ] DummyB telegraphs: turns orange with a "!" ~0.6 s before its radial swipe.
- [ ] Hold Q: shield disc appears, movement slows to a strafe; a blocked swipe drains stamina, not health.
- [ ] Tap Q just as the swipe lands: gold flash + brief time freeze, dummy shows PARRIED and is stunned ~1.5 s (free punish window).
- [ ] Space: directional dodge with movement input, backstep without; dodging through the swipe takes no damage (i-frames).
- [ ] Block a swipe with nearly empty stamina: guard breaks — player staggers and cannot act for a moment.
- [ ] Get hit unguarded: red flash + flinch interrupts what you were doing.
- [ ] Turn your back and block: the rear hit goes through (guard is frontal only).
- [ ] Stand in swipes until death: player stops responding, respawns at the arena spawn after ~2 s with full bars.
- [ ] No recurring errors in the debugger throughout.

## Milestone 3 — First enemy (light soldier)

Automated: `tests/enemies/light_soldier_test.tscn`.

Manual, in the movement arena (the olive soldier guards the far corner, around x=-8 z=-10):

- [ ] The soldier idles at its post with a state label overhead (Guard).
- [ ] Walk into its view: it spots you (Chase), navigates around obstacles, and settles at sword range (CombatPosition) instead of body-blocking you.
- [ ] It turns orange during its windup, then swings — block, parry, and dodge all answer it.
- [ ] Parry its swing: it staggers ~1.6 s (label shows Stagger) — free punish window.
- [ ] Your hits interrupt it with a brief stagger (light soldiers fold under pressure, GDD §11.1).
- [ ] Kill it: corpse grays out and stops blocking lock-on, disappears after ~4 s, and a fresh soldier spawns at the post ~5 s later.
- [ ] Sprint far away mid-fight: it hunts briefly, gives up, walks home, and resets to full health.
- [ ] Sneak behind the pillar or alley walls before being seen: it stays calm — no vision through walls.
- [ ] The one-on-one duel feels readable: you can always tell what it is about to do.
- [ ] No jitter or foot-sliding wobble while it approaches or holds position.

## Milestone 4 (in progress) — Checkpoint + save foundation

Automated: `tests/saving/save_manager_test.tscn`, `tests/saving/checkpoint_test.tscn`.

Manual, in the movement arena (the brazier checkpoint sits near x=5 z=10, south-east of spawn):

- [ ] Walking up to the brazier shows the "[E]  Rest at checkpoint" prompt; walking away hides it.
- [ ] Pressing E at the brazier: the ember brightens, health/stamina refill, dummies and the soldier reset to full.
- [ ] After resting once, dying anywhere respawns you at the brazier (not the arena spawn), with enemies reset.
- [ ] Before ever resting, dying still respawns at the arena spawn.
- [ ] A save file exists after resting (`%APPDATA%/Godot/app_userdata/The Last Abbasid/savegame.json`) and survives restarting the game.
- [ ] The prompt only appears when relevant — never mid-fight at a distance.

### Healing item

Automated: `tests/combat/player_heal_test.tscn`.

- [ ] Three green charge pips sit under the stamina bar.
- [ ] R at full health does nothing (no charge wasted).
- [ ] Take damage, press R: slow drinking walk, then the green flash lands the heal ~0.8 s in; one pip empties.
- [ ] Getting hit during the drink cancels it — the charge is still gone and no health arrives (heal carelessly near the soldier and it will punish you).
- [ ] With zero pips, R does nothing.
- [ ] Resting at the brazier (or dying and respawning) refills all pips.

### Shortcut door

Automated: `tests/saving/shortcut_door_test.tscn`.

- [ ] A stone slab blocks the east end of the narrow alley; "[E]  Open shortcut" appears beside it.
- [ ] Pressing E: the slab sinks into the ground and the alley becomes a usable shortcut.
- [ ] The prompt is gone afterward — it cannot be "re-opened".
- [ ] Die and respawn: the door stays open.
- [ ] Quit the game entirely and relaunch: the door starts open (flag read from the save file).

### Pause menu

Automated: `tests/ui/pause_menu_test.tscn`.

- [ ] Esc opens the pause menu: dimmed screen, PAUSED panel, mouse becomes visible.
- [ ] Everything freezes — enemies mid-swing, the soldier mid-step, health/stamina bars stop moving.
- [ ] Resume (click, or Enter/gamepad A on the focused button) returns to the game and recaptures the mouse.
- [ ] Esc while paused also resumes.
- [ ] Quit to Desktop exits cleanly.
- [ ] Keyboard/gamepad focus moves between the buttons (up/down or D-pad).

### Title screen + continue flow

Automated: `tests/ui/title_flow_test.tscn`.

- [ ] The game boots to the title screen (mouse visible, focus on a button).
- [ ] With no save: Continue is grayed out; New Game starts immediately at the arena spawn.
- [ ] Rest at the brazier, then pause → Return to Title → confirmation appears; Yes lands on the title unpaused.
- [ ] Continue is now enabled — it loads the arena with you standing AT the brazier, shortcut door still open, checkpoint lit.
- [ ] New Game over an existing save asks "Existing progress will be lost" first; No cancels.
- [ ] Everything above works with keyboard/gamepad only (focus navigation).

### Settings menu

Automated: `tests/ui/settings_test.tscn`.

- [ ] Settings opens from BOTH the title screen and the pause menu; Back returns to the right place.
- [ ] Mouse sensitivity slider visibly changes camera speed immediately (no restart).
- [ ] Invert camera Y flips mouse and stick pitch.
- [ ] Fullscreen toggle switches window mode; VSync toggle applies.
- [ ] Quit and relaunch: every setting is remembered (stored in settings.cfg, separate from the save).
- [ ] Volume sliders move the audio buses (audible once sound content lands).

### Courtyard vertical slice (the M4 playthrough)

Automated: `tests/levels/courtyard_slice_test.tscn` (the title-flow suite also runs against this level).

Manual — one 10–15 minute playthrough, the M4 exit criterion:

- [ ] New Game drops you in the entry plaza at dusk: fountain landmark, drifting dust, quiet wind, embers at the brazier.
- [ ] Rest at the brazier, then follow the south corridor west and turn north into the market lane.
- [ ] Two light soldiers guard the market — fight them between the stalls (watch the engagement token: one commits at a time).
- [ ] North into the inner courtyard: the column row, the gate landmark, and the blue-gray armored soldier.
- [ ] The armored soldier shrugs off single light hits (poise), staggers to heavy hits or sustained pressure, and its cleave hurts — blocked, it chews big stamina; unblocked, it causes the long flinch.
- [ ] Open the shortcut door in the east passage — the loop back to the checkpoint plaza.
- [ ] Die on purpose: you respawn at the brazier, enemies reset, the shortcut stays open.
- [ ] Quit to title mid-run and Continue: back at the brazier with the world as you left it.
- [ ] The slice reads clearly in graybox and takes roughly 10–15 minutes as a new player.
- [ ] Note: quitting while audio plays logs one engine-side "leaked instance" line in the console — known cosmetic teardown quirk, not a gameplay error.

## Milestone 5 (in progress) — Animation foundation

Automated: `tests/animation/rig_animation_test.tscn`.

- [ ] The player is an articulated figure now (head, torso, arms, legs) — legs swing walking, arms counter-swing.
- [ ] Light attack: arm winds up and cuts, timed exactly to the swing (windup = the dodgeable part).
- [ ] Heavy attack: two-handed overhead slam, visibly slower.
- [ ] Block: shield arm raises across the body while held.
- [ ] Dodge: crouching lean through the roll; heal: hand raised to the face while drinking.
- [ ] Deaths (yours and enemies') fall backward and hold the pose.
- [ ] Enemies use the same figure: olive light soldiers, steel-blue armored, orange during windups.
- [ ] Nothing about combat *timing* changed — only what it looks like.

### Group combat

Automated: `tests/enemies/group_combat_test.tscn`.

- [ ] Facing the two market soldiers in the courtyard: only one commits to a swing at a time.
- [ ] The other presses in close or circles — nobody stands frozen waiting.
- [ ] Attacks alternate between them over a longer fight (the token rotates).

### Elite guard (automated-only until the district)

Automated: `tests/enemies/elite_guard_test.tscn`. The crimson elite is deliberately not placed in any
level yet (§11.3 "limited use so the enemy remains meaningful") — it debuts in the district graybox.
Its verified behaviors: two-hit combo with a readable follow-up telegraph, healing punished through
its cooldown at lunge range, mid-tier poise (second light hit staggers), and a shorter parry-punish
window (~1.0 s vs 1.6 s) than rank-and-file soldiers.
