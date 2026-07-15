---
title: "The Last Abbasid"
subtitle: "Game Design Document and Godot Technical Specification"
author: "Shehab Mohsen"
date: "July 2026"
version: "1.0 - Canonical AI Development Specification"
---

# Table of Contents

1. Document Status
2. Instructions for the AI Code Editor
3. Executive Summary
4. Locked Product Decisions
5. Game Vision
6. Audience, Positioning, and Experience Goals
7. Setting and Historical Treatment
8. Narrative Design
9. Core Game Loop
10. Camera and Controls
11. Player Mechanics
12. Combat System
13. Enemy Design
14. Enemy AI Architecture
15. Boss Design: The Captain
16. Level Design
17. Progression and Rewards
18. Future Weapon Vision
19. User Interface and User Experience
20. Accessibility
21. Art Direction
22. Animation Direction
23. Audio Direction
24. Godot Technical Architecture
25. Coding Standards
26. AI-Assisted Development Rules
27. Testing and Quality Assurance
28. Production Milestones
29. Prioritized Backlog
30. Risks and Mitigations
31. Success Metrics
32. Future Roadmap
33. Appendices: AI prompts, review checklist, decision log, and references

# Document Status

- **Project:** The Last Abbasid
- **Document purpose:** Single source of truth for design, implementation, AI-assisted development, testing, and scope control.
- **Engine:** Godot 4.x, using the latest stable version selected for the project.
- **Language:** Typed GDScript.
- **Game format:** 3D third-person, single-player, grounded historical action game.
- **First release:** A polished 90-120 minute Chapter One.
- **Target platform:** Windows PC first; gamepad and keyboard/mouse supported.
- **Camera:** Third-person follow camera with optional enemy lock-on.
- **Combat focus:** Sword and shield, timing, positioning, stamina, blocking, parrying, dodging, and enemy reading.
- **Tone:** Dark, grounded, tragic, dignified, and historically inspired.
- **Content policy:** No magic, no superhuman powers, no sexual content, no gambling systems, and no disrespectful use of Islamic symbols or worship.
- **Audio direction:** Environmental sound, combat sound, spoken dialogue, and optional non-instrument vocal or nasheed-style ambience; no conventional instrumental soundtrack.
- **Scope authority:** This document overrides improvised suggestions made by an AI editor unless Shehab explicitly changes a decision.

# 0. Instructions for the AI Code Editor

This document is not a brainstorm. It is the canonical implementation specification for the project. The AI code editor must treat all items labeled **Locked**, **Required**, **Non-goal**, or **Out of scope** as binding.

## 0.1 Mandatory behavior

The AI code editor must:

1. Read this entire document before proposing architecture or writing major systems.
2. Build the game in vertical slices. A feature is not complete until its input, logic, animation hooks, feedback, failure states, and test scene work together.
3. Prefer small, composable scenes, typed GDScript classes, Resources for data, and signals for event communication.
4. Avoid giant manager scripts, giant player scripts, deep inheritance trees, and hidden dependencies.
5. Never create a new major system merely because it is common in other action games.
6. Never add crafting, loot rarity, skill trees, procedural generation, open-world systems, dialogue trees, companion systems, or online functionality to Chapter One.
7. Never replace an existing working architecture without explaining the migration cost and obtaining explicit approval.
8. When implementing a task, state:
   - files created or changed;
   - assumptions made;
   - how to test the result in Godot;
   - known limitations;
   - the next smallest useful task.
9. Use placeholder meshes, animations, sounds, and UI until the gameplay proves the feature.
10. Keep every gameplay value editable through exported variables or Resource data rather than hard-coded in multiple scripts.
11. Preserve save compatibility whenever practical. When save structure changes, use a version number and migration logic.
12. Do not claim a feature works without providing a reproducible test procedure.

## 0.2 Scope escalation rule

When a request appears to require a new major system, the AI must first classify it as one of the following:

- **Chapter One requirement:** necessary to deliver the defined first release.
- **Polish:** improves an existing feature without expanding content scope.
- **Future roadmap:** valuable, but should not be built before Chapter One ships.
- **Rejected:** conflicts with the project identity, religious constraints, technical direction, or commercial scope.

The default choice is the smallest solution that protects the player experience.

## 0.3 Definition of an implementation-ready response

A good AI implementation response contains:

- a short architecture explanation;
- exact file paths;
- complete code rather than disconnected fragments;
- node setup instructions when editor work is required;
- input actions and collision layers used;
- acceptance criteria;
- a test checklist;
- no unrelated refactors.

# 1. Executive Summary

**The Last Abbasid** is a grounded third-person action game set during a fictionalized interpretation of the fall of Baghdad in 1258. The player controls an Abbasid defender moving through a ruined district while civilians, scholars, soldiers, and cultural landmarks are threatened by invasion and collapse.

The game is not a power fantasy built around magic. Its identity comes from disciplined melee combat, historical atmosphere, the emotional weight of a civilization falling, and the struggle to preserve people, knowledge, faith, and dignity when victory may no longer be possible.

The first commercial release is intentionally small: a self-contained 90-120 minute chapter in one Baghdad district. The player uses one sword-and-shield fighting style, faces three enemy variants, reaches several checkpoints, protects or discovers traces of civilians and scholars, and confronts one elite captain as the final boss.

The long-term vision may eventually add historically grounded weapons such as spear, mace, dagger, and bow, with different matchups against armor. Those systems are not part of the first release unless Shehab explicitly reopens the scope.

# 2. Locked Product Decisions

## 2.1 Locked for Chapter One

- 3D third-person action gameplay.
- Godot 4.x and typed GDScript.
- Windows PC as the first target.
- Single-player only.
- One authored Baghdad district.
- One playable character.
- One sword-and-shield loadout.
- Light attack, heavy attack, block, parry, dodge, sprint, interact, healing item, and lock-on.
- Health and stamina resources.
- Three normal enemy variants using one shared humanoid skeleton where possible.
- One elite captain boss.
- Checkpoint-based saving and respawning.
- A clear beginning, escalation, boss confrontation, and chapter ending.
- Grounded visuals and combat.
- No conventional instrumental soundtrack.

## 2.2 Explicit non-goals for Chapter One

The following are not to be implemented before the core chapter is content-complete:

- Open world.
- Multiple playable characters.
- Weapon switching.
- Inventory grids.
- Equipment rarity or random loot.
- Skill tree.
- Crafting.
- Economy, vendors, or trading.
- Dialogue choice systems.
- Branching quests.
- Procedural levels.
- Large-scale battles with dozens of active fighters.
- Mounted combat.
- Advanced gore or full dismemberment.
- Companions.
- Stealth as a full parallel playstyle.
- Multiplayer, networking, or dedicated servers.
- Live service features.
- User-generated content.

# 3. Game Vision

## 3.1 One-sentence pitch

A grounded Abbasid defender fights through a collapsing Baghdad district to protect lives and preserve a final fragment of the city's knowledge and dignity.

## 3.2 Player fantasy

The player should feel like a trained but mortal warrior. Survival comes from reading opponents, using distance correctly, timing defense, controlling stamina, and committing to attacks only when an opening exists.

The character is capable, but never invincible. A careless player can be surrounded or killed quickly. A skilled player looks controlled and deliberate rather than supernatural.

## 3.3 Design pillars

### Pillar 1: Grounded historical identity

Architecture, clothing, shields, weapons, props, language, lighting, and environmental storytelling must create a distinct Abbasid and Baghdad identity. The world must not feel like generic European fantasy with Islamic decoration added afterward.

### Pillar 2: Readable, weighty combat

Every attack should communicate anticipation, impact, recovery, and risk. Enemies must telegraph actions clearly enough for mastery, while still punishing panic and button mashing.

### Pillar 3: Tragedy with dignity

The game explores collapse, sacrifice, faith, knowledge, duty, and survival. It should not turn suffering into spectacle. Civilians and cultural loss provide emotional meaning, not disposable shock value.

### Pillar 4: Small scope, high polish

One memorable district and one excellent combat system are more valuable than a large unfinished game. Reuse animation skeletons, modular architecture pieces, and enemy foundations while varying behavior and presentation.

### Pillar 5: Player improvement, not numerical grinding

Progress comes mainly from learning timing, spacing, enemy patterns, shortcuts, and resource management. Chapter One must not depend on repetitive farming.

# 4. Audience, Positioning, and Experience Goals

## 4.1 Target audience

- Players who enjoy focused third-person melee action.
- Players interested in underrepresented historical and Islamic settings.
- Players who appreciate difficult but fair combat.
- Indie game players comfortable with a short, polished chapter.
- Players who enjoy environmental storytelling and tragic historical atmosphere.

## 4.2 Desired difficulty

The baseline should be challenging but readable. The game should reward observation and practice without requiring frame-perfect execution.

Difficulty should come from:

- attack timing;
- stamina discipline;
- enemy combinations;
- spatial pressure;
- limited healing;
- learning the boss pattern.

Difficulty should not come from:

- hidden attacks;
- unreadable camera behavior;
- enemies attacking through walls;
- arbitrary input delay;
- excessive health pools;
- random unavoidable damage;
- long walks after death.

## 4.3 Intended emotional arc

1. **Order under threat:** the defender still believes the district can be held.
2. **Escalation:** evidence of collapse becomes undeniable.
3. **Responsibility:** the goal shifts from victory to protecting people or knowledge.
4. **Sacrifice:** the player faces an elite enemy while escape or preservation becomes urgent.
5. **Defiant continuation:** the chapter ends with survival and legacy rather than triumph.

# 5. Setting and Historical Treatment

## 5.1 Time and place

The game is inspired by Baghdad during the Mongol invasion and fall of the city in 1258. It is a fictional dramatic work, not a documentary reconstruction.

The first chapter occurs in one district containing:

- narrow residential alleys;
- a market lane;
- a courtyard or caravanserai-like space;
- a small prayer space or exterior religious architecture treated respectfully;
- a scholar's residence, archive, or library annex;
- damaged rooftops or elevated walkways;
- a fortified gate or final courtyard for the boss encounter.

## 5.2 Historical authenticity policy

Authenticity should be pursued in visible, high-impact areas:

- clothing silhouettes;
- shields and weapons;
- architectural forms and materials;
- household and market props;
- manuscript, book, and scholarly details;
- Arabic environmental text reviewed for correctness;
- military hierarchy and social context.

Perfect simulation is not required. When gameplay and historical accuracy conflict, choose a believable simplification and document it.

## 5.3 Respect and religious constraints

- Islamic scripture and sacred phrases must not be placed on floors, damaged casually, used as combat decoration, or shown in disrespectful contexts.
- Mosques and prayer spaces must not become arenas unless a later scene is carefully justified and reviewed.
- The protagonist's faith should be represented through character, restraint, intention, and optional respectful dialogue rather than supernatural abilities.
- Enemy factions must not be reduced to racial caricatures.
- Avoid glorifying massacre.
- Avoid sexual content and gambling mechanics.

# 6. Narrative Design

## 6.1 Working chapter title

**Chapter One: The Burned Library**

This is a working title and may be changed without affecting the game systems.

## 6.2 Protagonist

The protagonist is an Abbasid soldier or district defender. His final name can be chosen later. Until then, design files and code should use the neutral identifier `Player` rather than inventing a permanent name.

### Character traits

- disciplined;
- protective;
- tired but not broken;
- loyal to people and duty more than political status;
- religious without being preachy;
- capable of fear;
- not eager for violence;
- determined to preserve something meaningful even when the city cannot be saved.

## 6.3 Chapter premise

The defender returns to or awakens within a district already under attack. Initial orders focus on reaching a defensive position. Along the route, he discovers that a scholar, a group of civilians, or a collection of important manuscripts is trapped near a library annex.

The military objective becomes impossible. The player chooses action through gameplay rather than a dialogue branch: push deeper into the district, clear a path, activate shortcuts, reach the archive, and hold off an elite captain long enough for survivors or preserved works to escape.

## 6.4 Suggested narrative beats

### Beat 1: The broken order

- Player begins near a damaged guard post.
- A wounded soldier provides minimal direction.
- Tutorial movement and first combat occur naturally.
- Distant smoke, bells, shouts, and collapsing structures establish urgency.

### Beat 2: The market lane

- Player encounters looting or invading soldiers.
- First checkpoint appears after the player secures a safe courtyard.
- Environmental details reveal abandoned goods and hurried evacuation.

### Beat 3: The scholar's warning

- A surviving scholar or messenger explains that people and manuscripts remain trapped.
- The player's objective changes from reaching command to opening a route to the archive.
- The player gains the healing item or replenishes it here.

### Beat 4: The burned approach

- Combat difficulty increases.
- Armored enemies appear.
- A shortcut loops back to the checkpoint.
- The player sees the library burning or threatened.

### Beat 5: The captain

- The elite captain blocks the final exit or archive courtyard.
- The boss represents disciplined military threat, not a supernatural monster.
- During or after the fight, environmental events communicate that time is running out.

### Beat 6: Preservation, not victory

- Survivors or manuscripts leave through the opened route.
- The defender sees the city continuing to fall.
- The chapter ends with a clear hook: survival, regrouping, or carrying knowledge beyond Baghdad.

## 6.5 Dialogue policy

Dialogue should be short, purposeful, and natural. Avoid long exposition during active danger. Important historical context should be shown through environment, optional examined objects, loading text, and brief conversations.

# 7. Core Game Loop

## 7.1 Moment-to-moment loop

1. Observe the environment and enemy positions.
2. Approach, lock on when useful, and manage spacing.
3. Defend, evade, or parry an enemy action.
4. Punish the opening with a short attack sequence.
5. Reposition before stamina is exhausted or another enemy surrounds the player.
6. Defeat the group.
7. Explore for healing replenishment, story details, shortcuts, or the next checkpoint.

## 7.2 Chapter loop

1. Enter a combat space.
2. Defeat or bypass immediate resistance.
3. Reach a checkpoint or open a shortcut.
4. Learn a new enemy variation.
5. Face a mixed encounter that tests the learned behavior.
6. Reach the final arena.
7. Defeat the boss.
8. Resolve the chapter objective and show consequences.

## 7.3 Failure loop

- On death, fade out quickly.
- Respawn at the most recent checkpoint.
- Restore player health and healing charges.
- Reset normal enemies associated with the checkpoint region.
- Preserve permanent shortcut states and chapter progression flags.
- Keep the return path to the failed encounter short.

# 8. Camera and Controls

## 8.1 Camera goals

The camera must prioritize combat readability over cinematic movement.

Required behavior:

- smooth third-person follow;
- mouse and right-stick orbit;
- collision avoidance to prevent wall clipping;
- adjustable horizontal and vertical sensitivity;
- optional Y-axis inversion;
- lock-on to the most relevant nearby enemy;
- target cycling left and right;
- automatic lock release when the target dies, becomes invalid, or moves too far away;
- gentle recentring only when useful;
- no forced camera rotation that fights player input.

## 8.2 Default input map

- **Move:** WASD or left stick. Camera-relative movement.
- **Camera:** Mouse or right stick. Sensitivity adjustable.
- **Light attack:** Left mouse or right shoulder. Fast and lower commitment.
- **Heavy attack:** Right mouse or Shift + left mouse; right trigger on gamepad. Slower and stronger stagger.
- **Block / parry:** A dedicated key such as Q or left shoulder. Tap timing may parry; holding blocks.
- **Dodge:** Space or a face button. Directional step or roll.
- **Sprint:** Left Shift or left-stick click. Disabled during specific combat recoveries.
- **Interact:** E or a face button. Context sensitive.
- **Heal:** R or D-pad up. Interruptible and limited.
- **Lock-on:** Middle mouse or right-stick click. Toggle behavior.
- **Cycle target left/right:** Mouse wheel, dedicated keys, or right-stick flick while locked.
- **Pause:** Escape or menu button.

Final bindings may change during playtesting. All actions must be defined in Godot's Input Map and exposed in a controls menu where practical.

# 9. Player Mechanics

## 9.1 Movement

The player uses camera-relative movement. The character rotates toward movement direction while free-moving and generally faces the target while locked on.

Movement states:

- idle;
- walk or combat strafe;
- run;
- sprint;
- dodge;
- attack movement;
- hit reaction;
- stagger;
- death;
- interaction lock.

The first release does not require jumping unless a specific level design need is proven. Avoid adding a generic jump that introduces animation, collision, and level-design complexity without meaningful gameplay.

## 9.2 Health

- Health represents physical survival.
- Normal damage reduces health after defense calculations.
- At zero health, enter the death state once.
- Health values must be data-driven.
- The UI should hide or reduce prominence outside danger when appropriate.

## 9.3 Stamina

Stamina governs attacks, dodges, sprinting, blocking impact, and possibly parry failure.

Rules:

- Stamina regenerates after a short delay when no stamina-consuming action is active.
- Blocking can reduce stamina based on incoming attack guard damage.
- Reaching zero stamina while blocking may cause a guard break.
- The player cannot start actions without the required cost.
- The system must prevent negative stamina and duplicate spending.

## 9.4 Healing

- One healing item type.
- Limited charges restored at checkpoints.
- Healing has an animation and can be interrupted.
- Healing should not instantly cancel every previous action.
- The heal amount and charge count are exported data.
- No potion crafting or inventory management in Chapter One.

## 9.5 Interaction

Interaction is used for:

- checkpoints;
- doors or levers;
- inspectable story objects;
- speaking to a small number of NPCs;
- chapter objective triggers.

Use a single interaction interface or component. The player should not contain custom code for every interactable type.

# 10. Combat System

## 10.1 Combat philosophy

Combat is deliberate and grounded. The main questions are:

- Is the player at the correct distance?
- Is the enemy currently vulnerable?
- Does the player have enough stamina?
- Is another enemy about to attack?
- Should the player block, parry, dodge, or reposition?

Button mashing should lead to missed attacks, stamina loss, or punishment during recovery.

## 10.2 Sword-and-shield move set

### Light attack chain

- A short chain of two or three attacks.
- Each step has startup, active, and recovery periods.
- The next attack can queue only inside a defined combo window.
- Missing or being blocked still consumes stamina.
- The player can stop the chain instead of being forced to complete it.

### Heavy attack

- Slower startup.
- Higher stamina cost.
- More poise or stagger damage.
- Better against guarded or armored enemies.
- Greater recovery and punish risk.

### Block

- Shield reduces or negates eligible frontal damage.
- Incoming attacks consume stamina through guard damage.
- Attacks from behind or outside the guard angle bypass normal blocking.
- Some boss attacks may be unblockable, but must use a clear visual and audio cue.

### Parry

Recommended behavior:

- pressing block creates a short parry window;
- holding after the window becomes normal block;
- parrying a parryable attack interrupts the enemy and creates a punish opening;
- failed timing may still block if stamina and guard direction allow;
- not every attack must be parryable;
- parry feedback requires a distinct sound, visual flash, brief hit pause, and enemy reaction.

### Dodge

- Directional dodge relative to movement input.
- Limited invulnerability window if used.
- Clear recovery.
- Stamina cost.
- Must not pass freely through every enemy body.

### Guard break and stagger

- Heavy guard damage can break guard at zero stamina.
- Repeated heavy attacks or parries can stagger enemies.
- Stagger opens a normal punish window; Chapter One does not require a complex cinematic execution system.

## 10.3 Attack data model

Every attack should be represented by an `AttackData` Resource or equivalent data object.

Suggested fields:

```gdscript
class_name AttackData
extends Resource

@export var attack_id: StringName
@export var damage: float = 10.0
@export var stamina_cost: float = 10.0
@export var guard_damage: float = 10.0
@export var stagger_damage: float = 5.0
@export var startup_time: float = 0.2
@export var active_time: float = 0.15
@export var recovery_time: float = 0.35
@export var can_be_blocked: bool = true
@export var can_be_parried: bool = true
@export var causes_heavy_hit_reaction: bool = false
@export var forward_motion: float = 0.0
@export var hit_stop_seconds: float = 0.04
```

Animation remains responsible for presentation and precise timing events, while the Resource defines gameplay values and rules.

## 10.4 Hit detection

Use explicit hitboxes and hurtboxes rather than relying on the weapon mesh collider as a permanent damaging object.

Required rules:

- Hitboxes are disabled by default.
- An animation event or combat state enables the hitbox only during active frames.
- A target can be hit at most once per attack unless the attack explicitly supports multiple hits.
- The attacker provides an immutable damage payload for that strike.
- Hurtboxes forward the payload to a health or damage receiver component.
- The system records already-hit targets for the current swing.
- Friendly fire is disabled for Chapter One.

## 10.5 Damage resolution order

1. Validate attacker and target.
2. Reject duplicate hits from the same attack instance.
3. Determine attack direction relative to defender.
4. Check invulnerability.
5. Check parry state when attack is parryable.
6. Check block angle, guard state, and stamina.
7. Apply health, stamina, and stagger results.
8. Trigger hit reaction, guard reaction, parry reaction, or death.
9. Emit feedback events for sound, particles, camera impulse, UI, and hit stop.

## 10.6 Combat feedback

Every confirmed hit should combine several small signals:

- weapon impact sound selected by material or armor type;
- hit spark, dust, cloth, or small blood effect appropriate to the rating;
- animation reaction;
- short hit stop on strong attacks;
- controlled camera impulse;
- directional audio;
- optional minimal controller vibration;
- stamina or health UI response.

Avoid excessive screen shake and large fantasy particles.

# 11. Enemy Design

All Chapter One enemies should share as much technical foundation as possible: navigation, perception, health, stamina or poise, hit reactions, animation interfaces, and combat state machine.

## 11.1 Enemy 1: Light Soldier

Purpose: teach basic attack reading and punishment.

Characteristics:

- low armor;
- moderate movement speed;
- simple one- or two-hit attacks;
- weak guard or no shield;
- lower health;
- vulnerable to light attack pressure;
- may hesitate before engaging when another enemy is already attacking.

## 11.2 Enemy 2: Armored Soldier

Purpose: teach heavy attacks, parries, and stamina discipline.

Characteristics:

- higher damage resistance or poise;
- slower movement;
- stronger guard;
- heavy committed attacks;
- more guard damage against the player;
- vulnerable after missed heavy attacks;
- should not simply be the light soldier with more health.

## 11.3 Enemy 3: Elite Raider or Guard

Purpose: prepare the player for the boss.

Characteristics:

- faster decision making;
- can use a short combo;
- may feint through animation timing only if still readable;
- better gap closing;
- can punish careless healing;
- stronger parry or block response;
- limited use in the level so the enemy remains meaningful.

## 11.4 Group combat rules

The game should avoid every enemy attacking simultaneously.

Use an engagement token or coordinator system:

- one primary attacker has permission to commit;
- one secondary enemy may pressure, reposition, or use a slower attack;
- others circle, threaten, or seek position;
- the token rotates based on distance, cooldown, and current state;
- enemies should never freeze obviously while waiting.

This system should stay simple for Chapter One. Its purpose is readability, not cinematic choreography.

# 12. Enemy AI Architecture

## 12.1 Required states

A practical enemy finite state machine may include:

- `Idle`
- `Patrol` or `Guard`
- `Suspicious`
- `Chase`
- `CombatPosition`
- `Attack`
- `Block`
- `Stagger`
- `ReturnToPost`
- `Dead`

The boss may reuse the same base states with a dedicated decision profile and attack set.

## 12.2 Perception

Chapter One needs a straightforward perception model:

- sight distance;
- field of view;
- optional line-of-sight ray test;
- short memory time after losing sight;
- alert when damaged;
- optional local alert to nearby allies.

Do not build a full sensory simulation framework.

## 12.3 Navigation

Enemies use `NavigationAgent3D` for pathfinding and steering support. Combat movement should not blindly chase the player's exact position. Once in combat range, the AI chooses positions around the player, respects attack ranges, and avoids crowding where possible.

## 12.4 Decision model

Use a simple utility or scored-action layer on top of the state machine only if needed. Candidate actions can be scored using:

- distance;
- angle;
- stamina or cooldown;
- player state;
- ally attack token availability;
- wall or obstacle risk;
- recent repeated action penalty.

A behavior tree is not required for this scope.

# 13. Boss Design: The Captain

## 13.1 Boss fantasy

The boss is an experienced human captain. He is dangerous because of discipline, armor, timing, reach, and composure, not supernatural size or abilities.

## 13.2 Core behavior

- Strong guard.
- Two main combo families.
- One slow, high-guard-damage attack.
- One gap closer.
- One punish for healing at unsafe distance.
- Clear parryable and non-parryable attacks.
- Recoveries that create earned openings.
- Slight behavior escalation below a health threshold without magical transformation.

## 13.3 Phase structure

### Phase 1: Controlled duel

The captain tests the player with basic combinations and guard pressure.

### Phase 2: Desperation and pressure

Below a threshold, the captain uses longer combinations, closes distance more aggressively, and introduces one new attack. He does not restore all health or become supernatural.

## 13.4 Boss arena

- Medium-size courtyard or gate approach.
- Enough room to move without becoming empty.
- Minimal camera obstruction.
- Strong visual landmark behind the boss.
- Arena boundaries justified by gates, debris, fire, or collapsing structures.
- Checkpoint placed close enough to support repeated attempts.

## 13.5 Boss acceptance criteria

- Every damaging action has a readable tell.
- The camera remains stable near walls.
- The player can win using block, dodge, or parry-focused strategies.
- No attack tracks the player unfairly after commitment.
- The fight can be completed without taking damage by a highly skilled player.
- Average completion target after learning is approximately three to six minutes.

# 14. Level Design

## 14.1 Chapter structure

The district should feel interconnected rather than like disconnected combat rooms.

Suggested sequence:

1. **Guard post:** movement, first light enemy, basic interaction.
2. **Residential alley:** one-on-one combat and environmental storytelling.
3. **Market lane:** first mixed encounter.
4. **Safe courtyard:** checkpoint, wounded NPC, chapter objective clarified.
5. **Rooftop or upper passage:** change of rhythm and visual overview.
6. **Burned approach:** armored enemy introduced.
7. **Archive annex:** story discovery, shortcut opened.
8. **Final gate courtyard:** elite enemy or pre-boss test.
9. **Captain arena:** boss.
10. **Escape route or closing vista:** narrative resolution.

## 14.2 Encounter design principles

- Introduce one idea at a time before combining it.
- Give the player visual information before committing to a space.
- Use architecture to create flanking risk without cheap surprise attacks.
- Avoid placing enemies directly beside a checkpoint respawn.
- Ensure lock-on and camera have enough space.
- Provide retreat room in early encounters.
- Use elite enemies sparingly.

## 14.3 Environmental storytelling

Examples:

- an abandoned meal;
- ink spilled across a scholar's desk;
- hastily wrapped manuscripts;
- a shield placed beside a doorway where someone made a final stand;
- market goods left behind;
- water containers prepared for fire;
- messages or names written in Arabic only after language review;
- evidence of civilians escaping through the route the player later opens.

## 14.4 Checkpoints

Checkpoints may be represented by a defensible rest location, brazier, lantern, guard marker, or another respectful grounded object.

Checkpoint behavior:

- save progression;
- update respawn transform;
- restore health;
- restore healing charges;
- reset normal enemies in relevant regions;
- optionally allow a short rest animation;
- never open a large progression menu in Chapter One.

# 15. Progression and Rewards

## 15.1 Chapter One progression

Progression is mostly experiential and spatial:

- player learns combat;
- player gains access to healing early;
- new enemy behaviors appear;
- shortcuts reduce travel time;
- story information increases emotional stakes;
- the boss tests all learned skills.

## 15.2 Collectibles

Optional collectibles may be used only if cheap to produce and narratively useful. The best candidate is a small number of manuscript fragments, letters, or historical notes.

Rules:

- no collectible should require a new traversal system;
- collectibles should not grant large combat power;
- keep the number small;
- collection status can be saved;
- text must be concise and reviewed.

## 15.3 Long-term progression, future only

Potential later systems:

- mastery of sword and shield;
- new historical weapon styles;
- armor matchup knowledge;
- modest technique unlocks;
- narrative chapter selection.

Do not create these systems in Chapter One pre-emptively.

# 16. Future Weapon Vision

This section preserves the broader identity without expanding the first release.

- **Sword and shield:** Balanced defense and versatile attacks. Strong against light and medium enemies, but only moderately effective against heavy armor.
- **Mace:** High impact and armor disruption. Strong against heavily armored enemies, with slower attacks, shorter reach, and higher stamina cost.
- **Spear:** Range and spacing control. Strong against approaching enemies and in open spaces, but weaker at very close range.
- **Dagger:** Speed and close pressure. Strong against exposed or lightly armored targets, with low reach and poor guard damage.
- **Bow:** Controlled ranged engagement. Strong against unaware or distant targets, with limited ammunition and weak performance under close pressure.

Future weapons should change timing, spacing, animation, and matchup decisions. They must not be cosmetic stat variations.

# 17. User Interface and User Experience

## 17.1 HUD

Required HUD elements:

- player health;
- player stamina;
- healing charges;
- boss health when active;
- small interaction prompt;
- lock-on marker;
- optional current objective text shown briefly, not permanently dominating the screen.

HUD design should use restrained shapes, muted colors, and Abbasid-inspired geometry without becoming decorative clutter.

## 17.2 Menus

Required menus:

- title screen;
- new game;
- continue;
- settings;
- credits;
- pause;
- confirmation for returning to title;
- game-over or death transition without a complex separate menu.

## 17.3 Settings

Minimum settings:

- master volume;
- effects volume;
- dialogue volume;
- vocal ambience volume when included;
- mouse sensitivity;
- controller sensitivity;
- invert Y;
- fullscreen or window mode;
- resolution;
- VSync;
- graphics quality preset if needed;
- subtitles on or off;
- subtitle size;
- camera shake strength;
- controller vibration strength;
- remappable controls when feasible.

## 17.4 Feedback and clarity

- Interaction prompts should appear only when relevant.
- Unblockable attacks need a consistent warning language.
- Parry success must be unmistakable.
- Low stamina feedback must not rely on color alone.
- The player must understand why an action failed whenever practical.

# 18. Accessibility

Chapter One should include achievable, high-value accessibility features:

- subtitles with speaker labels;
- adjustable subtitle size;
- separate volume controls;
- camera shake slider;
- vibration slider;
- hold or toggle options for lock-on and sprint when practical;
- high-contrast lock-on indicator;
- configurable sensitivity;
- difficulty assist options that modify damage or parry timing without changing the narrative;
- readable fonts and safe UI scaling.

Potential assist presets:

- **Standard:** intended balance.
- **Story:** lower incoming damage, more healing, wider parry window.
- **Veteran:** higher pressure and tighter resource values, introduced only after standard balance is stable.

# 19. Art Direction

## 19.1 Style

A stylized-realistic 3D presentation is recommended. Forms and materials should be believable, while shapes, lighting, and color grouping remain clear enough for an indie production.

Avoid:

- hyper-realistic asset demands that exceed team capacity;
- generic fantasy armor;
- excessive gold ornament;
- bright magical effects;
- perfect, clean environments during a city under attack;
- random visual noise that harms combat readability.

## 19.2 Character direction

Protagonist baseline:

- adult male;
- medium-muscular build;
- short beard;
- dark charcoal or black Abbasid clothing;
- medium protective armor;
- medieval Islamic helmet with a grounded silhouette;
- round shield;
- sword appropriate to the chosen historical interpretation;
- worn materials and practical equipment.

Enemy variants should use shared skeleton and base proportions where possible, with differentiation through:

- helmet silhouette;
- cloth color grouping;
- armor coverage;
- shield presence;
- weapon silhouette;
- posture and animation timing.

## 19.3 Environment direction

Core materials:

- sun-baked plaster;
- brick;
- stone;
- carved wood;
- woven fabric;
- bronze and iron;
- smoke, ash, dust, and fire damage;
- manuscript paper, ink, leather, and shelves.

The level needs strong landmarks and readable paths. Damage should communicate story while preserving navigation clarity.

## 19.4 Color and lighting

Suggested palette:

- sand, clay, parchment, dark wood, charcoal, muted red, oxidized metal, and smoke-gray;
- warm sunlight outside;
- cooler shadows and interiors;
- controlled orange fire accents;
- restrained teal or blue accents only where historically and visually appropriate.

The player silhouette must remain readable against the environment.

## 19.5 Effects

Effects should be grounded:

- dust from foot movement and impacts;
- small sparks on metal contact;
- cloth movement;
- smoke and embers;
- subtle blood effects;
- debris from scripted destruction;
- no large fantasy trails.

# 20. Animation Direction

## 20.1 Priorities

1. Combat timing clarity.
2. Weight and recovery.
3. Correct shield and weapon alignment.
4. Responsive locomotion.
5. Reusable humanoid rig.
6. Consistent root motion policy.

## 20.2 Required player animations

- idle;
- walk and run blend directions;
- sprint;
- combat strafe blend;
- turn-in-place if needed;
- light attack chain;
- heavy attack;
- block enter, hold, and reactions;
- parry;
- dodge directions;
- heal;
- light and heavy hit reactions;
- guard break;
- death;
- interactions and checkpoint rest.

## 20.3 Root motion policy

Choose one consistent policy early:

- locomotion generally uses code-driven movement;
- committed attacks may use controlled root-motion-like displacement through animation curves, exported movement values, or a dedicated motion component;
- do not mix uncontrolled imported root motion and script velocity without a clear owner.

## 20.4 Animation events

Animation events or call method tracks may trigger:

- hitbox on and off;
- combo window open and close;
- footstep sound;
- shield block state timing;
- parry window timing;
- movement impulse;
- attack completion;
- heal application;
- weapon trail or effect toggles.

Gameplay must not depend only on manually guessed timers when animation timing is the real source of truth.

# 21. Audio Direction

## 21.1 Audio identity

The audio experience should rely on:

- city ambience;
- wind, distant fire, collapsing structures, animals, and crowds;
- footsteps by material;
- cloth and armor movement;
- weapon impacts by material;
- shield impacts;
- breathing and exertion;
- restrained dialogue;
- optional non-instrument vocal or nasheed-style ambience where appropriate.

No conventional instrumental soundtrack is required or desired for the current direction.

## 21.2 Combat audio priorities

- attack wind-up should help timing without becoming exaggerated;
- parry sound must be unique;
- block, armor hit, flesh hit, and environmental hit must differ;
- boss cues must remain readable;
- audio should not play twice from overlapping animation and gameplay systems.

## 21.3 Dialogue language

Arabic dialogue can strengthen identity. Subtitles should support Arabic and English. Voice scope must remain small: short lines, barks, reactions, and key conversations.

# 22. Godot Technical Architecture

## 22.1 Architectural principles

- Composition over deep inheritance.
- Scenes represent reusable entities or node compositions.
- Scripts provide behavior.
- Resources hold reusable data and tuning.
- Signals communicate events without unnecessary direct references.
- Autoloads are reserved for truly global services.
- Each feature must be testable in a small dedicated scene.
- Gameplay code should not depend on final art assets.

## 22.2 Recommended project structure

```text
res://
  addons/
  assets/
    animations/
    audio/
      ambience/
      dialogue/
      effects/
      ui/
      vocals/
    fonts/
    materials/
    models/
      characters/
      environment/
      props/
      weapons/
    textures/
    vfx/
  data/
    attacks/
    characters/
    enemies/
    items/
    settings/
  scenes/
    bootstrap/
    camera/
    characters/
      player/
      shared/
    enemies/
      base/
      light_soldier/
      armored_soldier/
      elite/
      boss_captain/
    interactables/
    levels/
      chapter_01/
      test_levels/
    props/
    systems/
      checkpoints/
      combat/
      encounters/
      saving/
    ui/
  scripts/
    core/
    components/
    state_machine/
      player/
      enemy/
    interfaces/
    utilities/
  shaders/
  tests/
    combat/
    enemies/
    movement/
    saving/
    ui/
  localization/
  project.godot
```

Assets may stay close to their feature scene when that improves maintainability. Do not create empty folders merely to match the diagram.

## 22.3 Autoloads

Recommended maximum for the first release:

### `GameSession`

Responsibilities:

- current chapter state;
- current checkpoint ID;
- selected difficulty or assist settings;
- pause state coordination;
- start new game and continue flow.

### `SaveManager`

Responsibilities:

- serialize and deserialize versioned save data;
- validate save file;
- atomic save strategy where practical;
- expose `has_save()`, `save_game()`, and `load_game()`.

### `SceneRouter`

Responsibilities:

- loading screens or fades;
- scene transitions;
- spawning the player at the requested checkpoint.

An `AudioManager` autoload is optional. Prefer scene-local audio where possible and use a global service only for volume buses, cross-scene ambience, and UI audio.

Avoid a universal `EventBus` unless a clear need appears. Local signals and direct ownership are easier to understand.

## 22.4 Player scene tree

Suggested structure:

```text
Player (CharacterBody3D)
  VisualRoot (Node3D)
    CharacterModel (imported scene)
    WeaponSocket
      Sword
    ShieldSocket
      Shield
  CollisionShape3D
  Hurtboxes (Node3D)
    BodyHurtbox (Area3D)
  Combat (Node)
    WeaponHitbox (Area3D)
    CombatController
  Components (Node)
    HealthComponent
    StaminaComponent
    DamageReceiver
    InteractionDetector
    TargetingComponent
  StateMachine (Node)
    IdleState
    MoveState
    SprintState
    AttackState
    BlockState
    DodgeState
    HealState
    HitState
    DeadState
  AnimationPlayer
  AnimationTree
  Audio (Node3D)
  Effects (Node3D)
```

The exact imported model hierarchy may differ. Gameplay code should reference stable wrapper nodes rather than fragile imported paths.

## 22.5 Enemy base scene tree

```text
EnemyBase (CharacterBody3D)
  VisualRoot (Node3D)
    CharacterModel
    WeaponSocket
  CollisionShape3D
  NavigationAgent3D
  Perception (Node3D)
  Hurtboxes (Node3D)
  Combat (Node)
    WeaponHitbox
    EnemyCombatController
  Components (Node)
    HealthComponent
    StaminaOrPoiseComponent
    DamageReceiver
    EngagementComponent
  StateMachine (Node)
  AnimationPlayer
  AnimationTree
  Audio (Node3D)
  Effects (Node3D)
```

Enemy variants should be inherited scenes or composed scenes that change Resources, model presentation, and attack sets without copying the entire base implementation.

## 22.6 Component contracts

### Health component

Signals:

```gdscript
signal health_changed(current: float, maximum: float)
signal damaged(result: DamageResult)
signal died(context: DamageContext)
```

Responsibilities:

- clamp health;
- prevent duplicate death;
- expose read-only state where practical;
- not choose animations or audio directly.

### Stamina component

Signals:

```gdscript
signal stamina_changed(current: float, maximum: float)
signal stamina_depleted
signal stamina_recovered
```

Responsibilities:

- validate and spend cost;
- regeneration delay;
- regeneration rate;
- no combat decision logic.

### Damage receiver

Responsibilities:

- understand owner defense state;
- evaluate parry, block, invulnerability, and hit direction;
- create a `DamageResult`;
- call health and stamina components;
- emit a single result for presentation systems.

### Hitbox

Responsibilities:

- hold current attack instance;
- track already-hit targets;
- detect valid hurtboxes;
- submit damage context;
- disable safely when attack ends.

## 22.7 Data Resources

Recommended custom Resources:

- `CharacterStats`
- `AttackData`
- `AttackSet`
- `EnemyProfile`
- `DifficultyProfile`
- `CheckpointData` when needed
- `AudioSet`
- `VfxSet`

Example enemy profile:

```gdscript
class_name EnemyProfile
extends Resource

@export var display_name: String
@export var max_health: float = 100.0
@export var move_speed: float = 3.0
@export var acceleration: float = 12.0
@export var rotation_speed: float = 8.0
@export var sight_distance: float = 14.0
@export_range(0.0, 180.0) var field_of_view_degrees: float = 100.0
@export var preferred_distance: float = 2.0
@export var attack_set: AttackSet
@export var decision_cooldown: float = 0.25
@export var engagement_priority: float = 1.0
```

## 22.8 State machine pattern

A reusable state base may expose:

```gdscript
class_name ActorState
extends Node

var actor: CharacterBody3D
var state_machine: ActorStateMachine

func enter(_message: Dictionary = {}) -> void:
    pass

func exit() -> void:
    pass

func physics_update(_delta: float) -> void:
    pass

func handle_input(_event: InputEvent) -> void:
    pass
```

Rules:

- only the active state receives state-specific updates;
- state transitions pass explicit context;
- components remain usable across states;
- state names use `StringName` constants or direct node references, not repeated raw strings;
- do not put all combat logic inside the state machine itself.

## 22.9 Animation architecture

Use `AnimationPlayer` for imported and authored animations and `AnimationTree` for playback, blending, and state transitions.

Recommended layers:

- locomotion blend space;
- combat or action state machine;
- optional upper-body layer only if proven necessary;
- one controlled source for animation state changes.

Animation playback decisions should be made by an animation controller that receives gameplay state. Avoid several unrelated scripts competing to travel the same animation state machine.

## 22.10 Collision layers and masks

Define named layers early. Suggested allocation:

- **Layer 1 - World:** Static environment collision.
- **Layer 2 - PlayerBody:** Player physical body.
- **Layer 3 - EnemyBody:** Enemy physical bodies.
- **Layer 4 - PlayerHurtbox:** Player damage-receiving areas.
- **Layer 5 - EnemyHurtbox:** Enemy damage-receiving areas.
- **Layer 6 - PlayerHitbox:** Player active attacks.
- **Layer 7 - EnemyHitbox:** Enemy active attacks.
- **Layer 8 - Interactable:** Interaction detection.
- **Layer 9 - NavigationObstacle:** Dynamic obstacle helpers when used.
- **Layer 10 - Trigger:** Checkpoints, objectives, and encounter triggers.

Masks must be minimal. For example, a player weapon hitbox should query enemy hurtboxes, not every physics object.

## 22.11 Groups

Suggested groups:

- `player`
- `enemies`
- `damageable`
- `interactable`
- `checkpoints`
- `lock_on_targets`
- `persistent_state`

Groups are tags, not replacements for typed interfaces or ownership.

## 22.12 Save data

Suggested schema:

```gdscript
{
  "save_version": 1,
  "chapter_id": "chapter_01",
  "checkpoint_id": "market_courtyard",
  "player": {
    "healing_upgrade_level": 0
  },
  "world_flags": {
    "archive_shortcut_open": true,
    "scholar_conversation_seen": true,
    "boss_defeated": false
  },
  "collectibles": [
    "manuscript_01"
  ],
  "play_time_seconds": 3421.5,
  "settings_profile_id": "default"
}
```

Do not save transient combat state such as current enemy health unless a specific design requirement is approved.

## 22.13 Checkpoint persistence

Each persistent object should have a stable ID. The level reads saved flags and applies them after loading.

Examples:

- shortcut door remains open;
- collected manuscript remains collected;
- boss remains defeated;
- normal enemies respawn unless explicitly permanent.

## 22.14 Scene loading

For Chapter One, full level scene loading is acceptable if performance is good. Do not build complex world streaming before profiling proves it necessary.

Use loading or fade transitions to prevent visible setup. Large assets should be optimized and imported consistently.

## 22.15 Performance targets

Initial PC target:

- stable 60 FPS at 1080p on a reasonable mid-range gaming PC;
- no regular frame spikes during combat;
- responsive input under load;
- limited active enemies per encounter;
- controlled real-time lights and shadows;
- pooled effects only where repeated allocation becomes measurable.

Optimization order:

1. profile;
2. identify real bottleneck;
3. reduce expensive content or logic;
4. optimize the relevant system;
5. re-profile.

Do not prematurely build complex pooling or multithreading systems.

# 23. Coding Standards

## 23.1 GDScript rules

- Use typed variables, typed parameters, and typed return values.
- Follow Godot's GDScript naming conventions.
- Use `class_name` for reusable project types when global registration adds clarity.
- Use `@export` for designer-tunable values.
- Prefer Resources for shared data.
- Use `StringName` for frequently compared IDs.
- Keep public methods small and purposeful.
- Return early for invalid states.
- Avoid hidden node lookups every frame.
- Cache required child references with `@onready`.
- Do not use `get_tree().get_first_node_in_group()` repeatedly in physics loops.
- Avoid circular dependencies.
- Comments should explain intent and constraints, not repeat obvious code.

## 23.2 File size guidance

A script exceeding roughly 300-500 lines is a review signal, not an automatic failure. The AI should inspect whether the script combines unrelated responsibilities.

## 23.3 Error handling

- Use assertions for developer-only invariants in test builds.
- Use `push_warning()` for recoverable setup problems.
- Use `push_error()` for missing required dependencies.
- Fail safely when optional presentation assets are absent.
- Never silently ignore a missing combat data Resource.

## 23.4 Dependency rule

A high-level actor may own components. Components should not assume unrelated siblings exist unless the dependency is exported or injected explicitly.

## 23.5 Version control

- Commit small coherent changes.
- Do not commit `.godot/` cache content.
- Store importable source assets where licensing permits.
- Use Git LFS for large binary assets if repository size requires it.
- Each milestone should have a playable tagged build.

# 24. AI-Assisted Development Rules

## 24.1 Code generation

AI-generated code must be:

- reviewed before integration;
- compatible with the selected Godot version;
- typed;
- free of nonexistent APIs;
- tested in an isolated scene;
- integrated in small steps;
- documented when architecture changes.

## 24.2 Asset generation

AI-generated visual or audio assets must be checked for:

- commercial usage rights;
- consistency with the art direction;
- historical plausibility;
- anatomy and topology problems;
- rig compatibility;
- hidden trademarks or copied recognizable designs;
- religious or cultural mistakes;
- performance cost.

Generated assets are starting points, not automatically production-ready assets.

## 24.3 Prompting standard

Every implementation prompt to an AI editor should include:

- current milestone;
- exact feature;
- relevant locked constraints;
- existing file paths;
- expected node hierarchy;
- acceptance criteria;
- request for test steps;
- instruction not to modify unrelated systems.

## 24.4 Anti-hallucination rule

When uncertain about a Godot API, the AI must verify against the official documentation for the selected stable version rather than inventing a method or property.

# 25. Testing and Quality Assurance

## 25.1 Test scene strategy

Create small scenes for:

- player movement and camera;
- attack timing and hitboxes;
- block and parry outcomes;
- stamina edge cases;
- one enemy AI;
- group engagement;
- checkpoint save and load;
- boss pattern testing;
- UI scaling;
- controller input.

Do not require loading the full chapter to test basic systems.

## 25.2 Combat test matrix

- **Light attack hits an unguarded enemy:** Health is reduced once and the correct reaction and feedback play.
- **Weapon remains overlapping during the active window:** The same target is not damaged repeatedly by one swing.
- **Attack contacts a shield from the front:** Damage is blocked or reduced and stamina is affected.
- **Attack contacts from behind:** Normal block does not protect the defender.
- **Parry is timed correctly:** Enemy is interrupted, normal damage is prevented, and distinct feedback plays.
- **Parry is mistimed but block remains held:** Normal block occurs when otherwise valid.
- **Dodge occurs during the invulnerability window:** The eligible attack misses.
- **Player lacks stamina:** The action cannot begin and stamina never becomes negative.
- **Enemy reaches zero health:** Death occurs once and the target is removed from lock-on.
- **Locked target dies:** Lock selects a valid target or releases cleanly.
- **Player dies during healing:** Healing does not apply after death.

## 25.3 Save test matrix

- new game creates valid state;
- continue appears only with valid save;
- corrupted save fails safely;
- checkpoint ID restores correct spawn;
- opened shortcut persists;
- defeated boss persists;
- collected item persists;
- settings remain separate from gameplay save where appropriate;
- older version can migrate or is rejected with a clear developer message.

## 25.4 Controller QA

The entire game must be completable with a controller without requiring mouse input. Focus navigation, pause menus, settings, dialogue advance, lock-on, target switching, and chapter completion must all work.

## 25.5 Definition of done for a gameplay feature

A feature is done when:

- design behavior is documented;
- code is typed and reviewed;
- node setup is committed;
- placeholder visuals and audio hooks exist;
- input conflict is checked;
- save impact is considered;
- edge cases are tested;
- no recurring errors appear in the Godot debugger;
- test steps are written;
- acceptance criteria pass in a packaged development build.

# 26. Production Milestones

The schedule is feature-driven rather than date-driven. Do not move to content multiplication before the foundation is stable.

## Milestone 0: Project bootstrap

Deliverables:

- Godot project created with Git metadata;
- folder structure established;
- renderer and target platform decided;
- input map configured;
- collision layers named;
- bootstrap scene and scene router;
- coding standards recorded in repository;
- simple automated or manual smoke-test checklist.

Exit criteria:

- project opens without errors;
- empty playable scene launches;
- keyboard/mouse and controller inputs are detected;
- repository ignores generated cache.

## Milestone 1: Graybox movement slice

Deliverables:

- player movement;
- camera orbit and collision;
- free movement and lock-on movement foundation;
- graybox arena;
- target dummy;
- debug HUD for speed and state.

Exit criteria:

- movement feels stable at variable frame rates;
- camera does not commonly clip through walls;
- player cannot leave the test arena accidentally;
- controller and keyboard/mouse work.

## Milestone 2: Combat sandbox

Deliverables:

- health and stamina components;
- attack data Resource;
- one light attack and one heavy attack;
- hitbox/hurtbox pipeline;
- block;
- parry;
- dodge;
- hit reactions;
- death and respawn in test arena;
- combat feedback placeholders.

Exit criteria:

- all combat matrix basics pass;
- no duplicate hit bug;
- stamina costs are reliable;
- attack timings are animation-driven or centrally controlled;
- player cannot act while dead or hard-staggered.

## Milestone 3: First complete enemy

Deliverables:

- light soldier model placeholder;
- navigation;
- perception;
- combat positioning;
- attacks;
- reactions and death;
- lock-on integration;
- basic engagement coordinator.

Exit criteria:

- one-on-one fight is readable and enjoyable;
- enemy does not jitter around navigation target;
- enemy cannot attack through obvious obstacles;
- enemy returns or resets safely after losing the player.

## Milestone 4: Vertical slice encounter

Deliverables:

- small Baghdad-inspired courtyard;
- one checkpoint;
- two enemy types;
- healing item;
- shortcut door;
- save and load;
- basic HUD and pause menu;
- temporary ambience and effects.

Exit criteria:

- a new player can complete a 10-15 minute slice;
- death and retry loop works;
- checkpoint persistence works;
- visual direction is understandable even with placeholder assets.

## Milestone 5: Chapter content

Deliverables:

- complete district graybox;
- all three enemy variants;
- narrative triggers and NPC moments;
- final art pass begins;
- final encounter placements;
- collectibles if retained;
- full checkpoint path;
- chapter start and ending.

Exit criteria:

- entire chapter playable from start to finish;
- no blocker bugs;
- runtime target approximately 90-120 minutes for a first playthrough;
- all major systems are content-complete.

## Milestone 6: Boss and full alpha

Deliverables:

- captain boss;
- boss checkpoint and arena;
- full chapter balancing;
- all menus and settings;
- localization foundation;
- credits and legal notices.

Exit criteria:

- full game can be completed and restarted;
- boss is fair and readable;
- save path works across the chapter;
- no placeholder system is required for completion.

## Milestone 7: Beta polish

Deliverables:

- final animations and audio where budget allows;
- performance profiling;
- accessibility options;
- controller polish;
- bug fixing;
- external playtests;
- packaging and store assets.

Exit criteria:

- no known critical or high-severity bugs;
- stable target performance on minimum test hardware;
- tutorialization validated by players unfamiliar with the project;
- religious, Arabic-language, and cultural review completed.

## Milestone 8: Release candidate

Deliverables:

- final build;
- save migration decision locked;
- crash and error log review;
- legal and licensing audit;
- final credits;
- release checklist;
- backup and source tag.

# 27. Prioritized Backlog

## P0 - Required to prove the game

1. Camera-relative movement.
2. Stable third-person camera.
3. Player state machine.
4. Attack data model.
5. Light and heavy attack.
6. Hitbox and hurtbox system.
7. Health and stamina.
8. Block and parry.
9. Dodge.
10. Enemy navigation and one attack.
11. Lock-on.
12. Death and reset.
13. Checkpoint.
14. Save and load.
15. One complete vertical slice.

## P1 - Required for Chapter One

1. Three enemy profiles.
2. Engagement coordination.
3. Boss.
4. Healing item.
5. Shortcut persistence.
6. Full HUD and menus.
7. Settings.
8. Narrative triggers.
9. Final level path.
10. Audio and VFX feedback.
11. Accessibility basics.
12. Packaging and credits.

## P2 - Polish when P0 and P1 are stable

1. Better foot placement or IK solution supported by the selected Godot version.
2. Additional hit reactions.
3. Material-aware impact sounds.
4. Improved crowd ambience.
5. Minor optional collectibles.
6. Photo mode only if nearly free and explicitly approved.
7. Extra graphics settings based on profiling.

## Future backlog - do not implement now

- mace combat;
- spear combat;
- dagger combat;
- bow combat;
- weapon switching;
- advanced dismemberment;
- large battles;
- companion AI;
- branching campaign;
- full stealth;
- inventory and vendors;
- skill tree;
- open-world Baghdad.

# 28. Risks and Mitigations

- **Scope growth from exciting ideas** may prevent the project from shipping. Keep Chapter One non-goals visible and require an explicit scope change.
- **Animation bottlenecks** may prevent the combat from feeling good. Use one shared humanoid rig, placeholder animations early, and a limited move set.
- **Inconsistent AI-generated code** may create bugs and fragile architecture. Use canonical patterns, typed code, small tasks, test scenes, and review.
- **Historical errors** may damage credibility. Research high-impact details and use cultural and Arabic-language review.
- **Camera problems in narrow alleys** may make combat frustrating. Test the camera from the graybox stage and design spaces around camera needs.
- **Multiple enemies may overwhelm the player.** Use an engagement coordinator, encounter limits, and readable spacing.
- **Starting final art before gameplay is fun** may waste asset effort. Require combat-sandbox and vertical-slice exit criteria.
- **Godot API or version mismatch** may make generated code fail. Pin the selected stable version and verify official documentation.
- **Save corruption or schema changes** may lose player progress. Use versioned data, validation, an atomic save strategy, and a test matrix.
- **Fire, smoke, and dynamic lights** may destabilize performance. Profile representative scenes, limit dynamic lights, and use scalable effects.
- **Religious or cultural misrepresentation** would conflict with project values. Review text, symbols, audio, scenes, and marketing before release.
- **Solo-developer burnout** may cause long pauses and loss of direction. Use small milestones, playable builds, and no content multiplication before systems stabilize.

# 29. Success Metrics

## 29.1 Design success

- Players can explain the block, parry, dodge, stamina, and opening systems after the first section.
- Death feels attributable to a readable mistake.
- The setting is immediately recognizable as distinct from generic medieval fantasy.
- The boss tests learned skills rather than introducing unrelated rules.
- The chapter leaves players interested in a second chapter.

## 29.2 Production success

- A playable build exists at every major milestone.
- No major feature requires rewriting the entire player controller.
- Enemy variants reuse foundation code and rigging.
- AI-generated contributions follow the same architecture.
- The first release ships before future weapon systems begin.

## 29.3 Commercial learning goals

The first chapter should answer:

- Do players respond to the Abbasid setting?
- Is the combat satisfying enough to support a longer game?
- Can the visual pipeline produce consistent content at indie scale?
- Which enemy and level types players enjoy most?
- Is a second chapter or expanded weapon system commercially justified?

# 30. Future Roadmap

Only consider this roadmap after Chapter One is stable or released.

## Expansion 1: New district and mace

- one new authored district;
- mace combat style;
- heavily armored enemy emphasis;
- one new boss;
- reuse core systems and player foundation.

## Expansion 2: Spear and formation pressure

- spear style;
- longer-range enemy archetypes;
- more open courtyards;
- controlled small-unit encounters.

## Full game possibility

A larger version may connect several chapters through the fall and aftermath of Baghdad, focusing on survival, preserved knowledge, displaced communities, and the protagonist's changing purpose.

The game should remain grounded even as scale grows.

# Appendix A: Canonical AI Editor Kickoff Prompt

Copy the following prompt into the AI code editor together with this document:

> You are helping build **The Last Abbasid** in Godot 4.x using typed GDScript. Read the attached Game Design Document and Technical Specification completely. Treat it as the canonical source of truth. Do not add unapproved systems or expand Chapter One scope.
>
> First, inspect the existing repository and report:
> 1. current Godot version and renderer;
> 2. current folder and scene structure;
> 3. implemented gameplay systems;
> 4. conflicts with the canonical document;
> 5. the smallest next vertical-slice task;
> 6. files you recommend changing for that task.
>
> Do not write code until after the repository assessment unless I explicitly ask for implementation. When implementing, use typed GDScript, composition, Resources for data, signals for events, test scenes, and complete code. Avoid giant managers and unrelated refactors. Every response must include setup steps, test steps, acceptance criteria, and changed file paths.

# Appendix B: Standard Feature Prompt Template

```text
Project: The Last Abbasid
Engine: Godot 4.x
Current milestone: [MILESTONE]
Feature: [ONE FEATURE]

Canonical constraints:
- Follow the attached GDD.
- Typed GDScript only.
- Do not modify unrelated systems.
- Do not introduce future-scope features.
- Reuse existing components and Resources where appropriate.

Existing relevant files:
- [PATH]
- [PATH]

Required behavior:
1. [BEHAVIOR]
2. [BEHAVIOR]
3. [BEHAVIOR]

Acceptance criteria:
- [TESTABLE RESULT]
- [TESTABLE RESULT]

Deliver:
1. short architecture explanation;
2. exact files created or modified;
3. complete code;
4. Godot editor/node setup steps;
5. manual test procedure;
6. known limitations;
7. next smallest task.
```

# Appendix C: Repository Review Checklist

Before accepting an AI-generated change, check:

- Does it match the selected Godot version?
- Are all referenced nodes and paths real?
- Is the code typed?
- Does the feature have one clear owner?
- Are values exported or data-driven?
- Are signals connected safely?
- Could the system be tested in isolation?
- Does it introduce a forbidden Chapter One feature?
- Does it create duplicate health, damage, or state logic?
- Does it handle death and invalid references?
- Does it produce debugger errors?
- Does it explain how to test?
- Does it preserve save behavior?
- Is the change small enough to review?

# Appendix D: Decision Log

- **Use Godot - Locked.** This is the current development direction and supports a scene-based workflow.
- **Use a 3D third-person presentation - Locked for this document.** This preserves the later combat and art direction while avoiding the 2D sprite-sheet bottleneck.
- **Use typed GDScript - Locked.** This supports fast Godot iteration and clearer AI-generated code contracts.
- **The first release is one short chapter - Locked.** This protects completion and polish.
- **Sword and shield only in Chapter One - Locked.** This prevents animation and balance multiplication.
- **No magic or superhuman powers - Locked.** This is part of the core grounded identity.
- **No conventional instrumental music - Locked.** This matches the project's religious and audio direction.
- **One shared humanoid foundation - Strong requirement.** This reduces animation and AI production cost.
- **Checkpoint-based structure - Locked.** This supports difficult combat and compact level loops.
- **Advanced gore is delayed - Locked.** It has high technical and content cost for limited first-release value.
- **Future weapons use meaningful armor matchups - Vision.** This preserves the broader combat concept after release.

# Appendix E: Godot Official Documentation Basis

The technical architecture in this document is aligned with Godot's official documentation on:

- CharacterBody3D: https://docs.godotengine.org/en/stable/classes/class_characterbody3d.html
- NavigationAgent3D: https://docs.godotengine.org/en/stable/classes/class_navigationagent3d.html
- AnimationTree: https://docs.godotengine.org/en/stable/classes/class_animationtree.html
- Animation state machines: https://docs.godotengine.org/en/stable/classes/class_animationnodestatemachine.html
- Signals: https://docs.godotengine.org/en/stable/classes/class_signal.html
- Groups: https://docs.godotengine.org/en/stable/tutorials/scripting/groups.html
- Scene organization: https://docs.godotengine.org/en/stable/tutorials/best_practices/scene_organization.html
- Project organization: https://docs.godotengine.org/en/stable/tutorials/best_practices/project_organization.html
- Scenes versus scripts: https://docs.godotengine.org/en/stable/tutorials/best_practices/scenes_versus_scripts.html
- GDScript style guide: https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html
- Version control: https://docs.godotengine.org/en/stable/tutorials/best_practices/version_control_systems.html

# Final Canonical Statement

The Last Abbasid succeeds by being focused, culturally distinct, mechanically disciplined, and finishable. Chapter One is not a prototype for every possible system. It is a complete short game built around one excellent combat style, one memorable Baghdad district, and one emotionally meaningful objective.

When uncertain, choose the option that improves combat readability, respects the setting, reduces content multiplication, and moves the project toward a playable release.
