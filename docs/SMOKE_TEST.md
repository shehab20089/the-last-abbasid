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

- [ ] Left-click swings: the sword is CARRIED at all times (it does not appear and vanish —
      that was the old placeholder blade), and the blade brightens during the active window.
- [ ] Hitting a dummy: flash, HP label drops, brief hit-stop freeze on contact.
- [ ] A second left-click during a swing chains into light attack 2, and a third chains into
      light attack 3 (the chain is three links, §10.2's ceiling); clicking during the windup
      of the first swing does nothing.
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
- [ ] With no save: Continue is grayed out; New Game starts immediately at the gameplay scene's spawn.
- [ ] Rest at the brazier, then pause → Return to Title → confirmation appears; Yes lands on the title unpaused.
- [ ] Continue is now enabled — it loads the gameplay scene with you standing AT the brazier you rested at, shortcut door still open, checkpoint lit.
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

Automated: `tests/levels/courtyard_slice_test.tscn`.

Since M5 the game flow (New Game/Continue) targets the district — to walk this checklist, open
`scenes/levels/chapter_01/courtyard_slice.tscn` in the editor and use Play Scene.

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

### Elite guard

Automated: `tests/enemies/elite_guard_test.tscn`. The crimson elite appears exactly once in the
chapter (§11.3 "limited use so the enemy remains meaningful") — at the district's final gate.
Its verified behaviors: two-hit combo with a readable follow-up telegraph, healing punished through
its cooldown at lunge range, mid-tier poise (second light hit staggers), and a shorter parry-punish
window (~1.0 s vs 1.6 s) than rank-and-file soldiers.

### District graybox (the M5 layout — one full playthrough)

Automated: `tests/levels/district_test.tscn` (the title-flow suite also runs against this level).

Manual — New Game lands here now; walk the golden path start to finish:

- [ ] New Game: dusk guard-post yard — brazier with embers to the northwest, one olive soldier
      further on with its back to the brazier. Rest first, then take the soldier on.
- [ ] Through the west gate posts into the serpentine alley: a second soldier waits near the far
      mouth; the two wall jogs force short readable turns and the camera never clips.
- [ ] The alley opens into the market: three wooden stalls, drifting dust, TWO soldiers — watch
      them share the fight (one commits to a swing while the other presses in or circles).
- [ ] Exit west (south end of the market's west wall) into the safe courtyard: fountain, second
      brazier, no enemies — the hub. Rest here.
- [ ] Take the ramp up at the courtyard's northwest corner onto the rooftop: the rail on the right
      overlooks the burned approach; walk down the far ramp (no jumping needed anywhere).
- [ ] Burned approach: charred rubble, heavier dust; a light soldier and the blue-gray armored
      soldier converge on the ramp exit — a genuine 2v1 (M4 poise rules apply).
- [ ] Through the east wall gap and the narrow strip into the archive annex: a quiet room with
      wood tables (lore hooks arrive with the narrative pass).
- [ ] On the archive's east wall: "[E]  Open shortcut" — the slab sinks and the corridor behind it
      runs straight back to the market's northeast corner (the loop to safety).
- [ ] North through the burned wall gap into the final gate courtyard: column row, a third brazier
      near the entry, and the CRIMSON ELITE — two-hit combos, a lunging gap-closer, and it punishes
      drinking in its face. Resting at this brazier while it lives gets interrupted.
- [ ] The great gate behind it is sealed (the label says the Captain waits beyond) while the
      elite lives; after the elite falls, examining it opens the way to the boss arena (see the
      M6 checklist below).
- [ ] Die on purpose anywhere: you respawn at the last brazier you lit, all enemies reset, and the
      archive shortcut stays open.
- [ ] Quit to title mid-run, then Continue: back at your brazier with world flags intact.
- [ ] The full run reads clearly in graybox and takes roughly 10–15 minutes as a new player.
- [ ] Known cosmetic quirk: quitting while audio plays logs one or two engine-side leaked-instance
      lines at exit — teardown ordering, not a gameplay error.

### Narrative pass (intro, NPCs, collectibles, chapter ending)

Automated: `tests/narrative/narrative_flow_test.tscn`.

- [ ] New Game: a brief dark title card — "Baghdad, 1258. The city is falling." / "Chapter One:
      The Burned Library" — fades over the first seconds (the game stays live behind it), then
      "Objective:  Reach the western defenses" shows briefly top-center and hides again.
- [ ] The Wounded Soldier stands by the guard-post wall: "[E]  Talk to Wounded Soldier" plays
      three short subtitle lines bottom-center with the speaker's name; talking again gives one
      shorter repeat line.
- [ ] The Scholar waits in the safe courtyard near the fountain: the first talk re-aims the
      objective — "Open a route to the archive annex".
- [ ] Coming down the rooftop ramp into the burned approach shows a one-time line about the
      burning library quarter.
- [ ] Entering the archive fires its discovery lines and sets "Reach the final gate".
- [ ] Three manuscript fragments (small glowing scrolls): market stall, rooftop, archive table —
      "[E]  Take manuscript" shows its short text and removes the scroll. Quit and Continue: it
      stays collected (saved the moment you take it).
- [ ] At the sealed gate: "[E]  Examine the sealed gate" — while the elite lives you get a hint
      line; once it falls, examining unseals the gate and the objective becomes "Face the
      Captain" (the fight and the chapter ending live in the M6 checklist below).
- [ ] All narrative text is English placeholder — Arabic lines and the language review are a
      later content pass (§21.3, §14.3).

## Milestone 6 (in progress) — The Captain

Automated: `tests/enemies/captain_boss_test.tscn` (the boss actor) plus the narrative suite,
which drives the whole gate → arena → ending flow headlessly.

Also visible everywhere since the boss slice: enemies holding combat distance now STRAFE — they
keep facing you while circling or adjusting range instead of turning toward their walking
direction.

### The boss fight (the M6 playthrough — §13.5 human criteria)

- [ ] After the elite falls, "[E]  Examine the sealed gate": the slab sinks, the label goes dark,
      the objective reads "Face the Captain", and the arena beyond stands open (burning arch,
      drifting ash, rubble at the edges).
- [ ] Crossing the threshold raises the boss bar: "The Captain" over a long dark-red bar.
- [ ] He holds a strong guard while circling — light hits bounce off with a steel flash (his
      guard meter pays, not his health); sustained heavy pressure breaks the guard for a long
      stagger you can punish freely.
- [ ] Two readable families: quick slash chains, and the cleave into the slow BREAKER — the
      breaker winds up in CRIMSON (not orange) and cannot be parried: block it (big stamina hit)
      or dodge it.
- [ ] Keep your distance and he lunges the gap; drink a heal in his face and he punishes it.
- [ ] Every damaging action has a readable tell; nothing re-aims at you after it commits.
- [ ] Below half health: a flash, then faster decisions, three-hit combos ending in the overhead,
      and more aggressive gap closing — no health restore, no transformation.
- [ ] The fight is winnable leaning on block, on dodge, or on parry (§13.5); a skilled run can
      finish untouched.
- [ ] The camera stays stable near the arena walls and the arch.
- [ ] Dying respawns you at the final-gate brazier — the run back takes seconds, the gate stays
      open, the Captain returns fresh.
- [ ] Victory: the bar clears, a beat, then the Beat 6 cards — survivors and manuscripts slip
      out, Baghdad falls, what was carried endures — and the title. Continue afterward: the
      district persists, the gate open, the Captain gone for good.
- [ ] Average completion after learning the fight lands around three to six minutes (§13.5).

### Credits and localization foundation

Automated: `tests/ui/credits_localization_test.tscn`.

- [ ] The title screen has a Credits button (between Settings and Quit); it opens a panel with the
      game title, the historical-fiction note, roles, and scrollable third-party notices that
      include the Godot Engine license; Back returns focus to the Credits button.
- [ ] Everything works with keyboard/gamepad focus only.
- [ ] Localization plumbing (no visible picker yet — Arabic ships after the §5.2 language
      review): edit `%APPDATA%/Godot/app_userdata/The Last Abbasid/settings.cfg`, set
      `locale="ar"`, relaunch — UI strings still read in English (fallback), nothing breaks;
      set back to `en`.

## Packaged build (GDD §25.5 — "done" means done in a build)

Build: `godot --headless --path . --export-debug "Windows Desktop" ../builds/windows/TheLastAbbasid.exe`
(release swaps `--export-release`). The preset excludes `tests/`, `tools/`, `docs/`, the dev
art-review scene, and the superseded unrigged C1 mesh + its 30 per-part textures.

- [ ] The exported .exe launches with no console errors and reaches the title screen.
- [ ] New Game → play → rest at a checkpoint → quit → relaunch → Continue restores the run
      (proves `user://` save paths work outside the editor, not just in it).
- [ ] Settings persist across a relaunch of the packaged build.
- [ ] Fullscreen, VSync and resolution behave — these are deliberately skipped by the headless
      suites and can ONLY be checked here.
- [ ] Credits third-party notices render (they call `Engine.get_license_text()`, which behaves
      differently in an exported build than in the editor).

## Milestone 7 (in progress) — Art import seam

Automated: `tests/animation/visual_swap_test.tscn` (an import-shaped character — skeleton,
mesh-surface materials, namespaced clips, bone-attached weapon mounts — swapped through the
rig API, plus the runtime EnemyProfile path).

- [ ] With no real assets assigned yet, the game is UNCHANGED: mannequins everywhere, same
      colors/telegraphs/flashes, all suites green (the seam must be invisible until used).
- [ ] When the first real character lands (per docs/ART_ASSET_LIST.md): assign its scene as
      `visual_scene` on the player rig (or `EnemyProfile.visual_scene` for a variant .tres),
      press F5 — the model appears, plays idle/walk/attacks, tints on telegraphs, flashes on
      hits, and shows its blade/shield in combat, with combat timing identical to before.
- [ ] Console shows no missing-clip warnings for a complete asset (a partial asset lists the
      clips it still needs — cosmetic degradation only).

### C1 Defender combat-clip pass (§19.2)

Automated: `tests/animation/root_motion_test.tscn` (fails if any clip carries net
horizontal root motion — run it after EVERY character re-export); clip lengths/track
counts via `godot --headless -s tools/check_clips.gd`; per-clip drift/sway detail via
`tools/check_root_motion.gd`;
motion sanity via `tools/profile_clips.gd` (root + wrist curves — catches a wrong file
that has the right name). Review scene: run
`scenes/levels/test_levels/art_review.tscn` — cycles every clip on the C1 model with a
NOW PLAYING label.

- [ ] Light attack reads as a committed, UPRIGHT sword cut — feet planted, no deep
      crouching lunge (the pre-v8 clips sank ~22 units and lunged 125; these stay standing).
- [ ] Light chain of three (§10.2 ceiling): tap attack three times, each inside the previous
      swing. Three visibly different cuts land — quick cut, sweeping cut, wider finisher —
      and the chain ends back in Idle. Stopping early is always allowed.
- [ ] Mashing light during the FIRST swing's startup does nothing (§10.1).
- [ ] Heavy attack: overhead wind-up, then the follow-through — clearly slower than light.
- [ ] ⚠️ **AWAITING A CANON RULING — do not sign this off as pass/fail yet.** Heavy chain of
      two: press heavy again DURING the swing and nothing queues; press it once the swing has
      resolved (recovery) and the finisher slam follows. The follow-up costs more stamina and
      deals LESS damage than the opener. **§10.2 as written grants the player no heavy chain
      at all** (multi-hit combos belong to enemies and the boss, §13.2), so this is shipped
      code sitting outside locked canon pending Shehab's decision: amend §10.2, or delete the
      second link from `heavy_chain` in player.tscn. Judge how it FEELS and note that; the
      pass/fail is a canon question, not a QA one.
- [ ] Sprint (Shift): the run cycle plays — arms pumping, not a sped-up walk.
- [ ] Dodge with no direction or while locked on: an upright hop in the dodge direction
      (back/left/right) — never the forward roll facing the wrong way. Free directional
      dodge still turns the body and rolls.
- [ ] Block + move: the guard-walk loop steps under the raised shield arm — no frozen-leg
      slide. Stops back to the held pose when you stop.
- [ ] Flinch on taking a hit: shoulders recoil with a brace step (State: Hit in the debug HUD).
- [ ] Heal (R, only when damaged): flask charge spends, hand rises to the mouth over ~1.1 s.
- [ ] Death: the two-stage collapse plays over ~1.9 s of the 2 s respawn delay — near-natural
      speed, not a blink — then respawn releases back to locomotion.
- [ ] **No sliding or snapping.** In every attack, dodge and hit reaction the model stays on
      the body: it must never glide away during the clip and jump back when the clip ends,
      and must never finish the move facing a different direction than it started. Watch the
      heavy especially — it was the worst offender (2.4 m of slide, 166 deg of spin).

Automated: covered inside `tests/ui/settings_test.tscn`.

- [ ] Settings (title or pause) shows two new rows: a Subtitles toggle (default ON) and a
      Subtitle size slider (0.8×–1.6×).
- [ ] Talk to the Wounded Soldier with subtitle size at 1.6×: the lines render visibly larger;
      at 0.8× visibly smaller; the text never clips off-screen.
- [ ] Toggle Subtitles OFF mid-conversation: the current line disappears instantly; further
      talks show nothing, but objectives/prompts still work (only dialogue lines are affected).
- [ ] Quit and relaunch: both settings are remembered.

### Lock-on marker (§17.1, §18)

Automated: covered inside `tests/movement/movement_smoke_test.tscn`.

- [ ] Middle mouse on any enemy: a gold diamond with a dark rim appears above its head and
      follows it as both of you move; it reads clearly against the sky, dark walls, and fire.
- [ ] Release lock-on (middle mouse again), walk out of range, or kill the target: the
      marker disappears immediately.
- [ ] Camera spins so the target goes off-screen behind you: no marker ghost remains on screen.
- [ ] Pause mid-lock: the marker freezes with the world and is correct again on resume.

### Hold-or-toggle input modes (§18)

Automated: covered inside `tests/ui/settings_test.tscn`.

- [ ] The settings panel scrolls (mouse wheel; keyboard/controller focus auto-scrolls rows
      into view) and shows two new rows: "Sprint: toggle mode" and "Lock-on: hold mode",
      both OFF by default — with them off, sprint and lock-on feel exactly as before.
- [ ] Sprint toggle ON: tap Shift once while moving — you sprint without holding anything;
      tap again to drop to a walk. Stopping, attacking, or getting hit also ends it, and
      sprinting again needs a fresh tap.
- [ ] Lock-on hold ON: hold middle mouse to stay locked (marker up); release and the lock
      plus marker drop instantly.
- [ ] Both modes survive a quit and relaunch.

### Window resolution (§17.3)

Automated (storage + menu wiring): inside `tests/ui/settings_test.tscn`; the actual window
resize is manual (headless display ignores window ops, same as fullscreen/VSync).

- [ ] Settings shows a "Window resolution" dropdown: "Default" plus common sizes, listing
      only sizes that fit your screen.
- [ ] Picking a size in windowed mode resizes and RE-CENTERS the window immediately.
- [ ] Fullscreen ON ignores the picker (native size); turning fullscreen OFF returns to the
      picked size.
- [ ] "Default" leaves the window exactly as the project ships it (no resize on boot).
- [ ] The choice survives a quit and relaunch.
