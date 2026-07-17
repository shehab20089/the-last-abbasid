# Audio Asset Sheet — The Last Abbasid, Chapter One

Production list for the audio pass, derived from the GDD (§21 audio direction, §17.4
feedback clarity, §13 boss, §14 areas) and what actually ships in the graybox today. The
only audio in the game right now is the code-baked wind loop (`wind_ambience.gd`, Ambience
bus) — everything below replaces or joins it. Companion sheet: [ART_ASSET_LIST.md](ART_ASSET_LIST.md).

**Priorities:** P0 = combat reads + the core loop sounds (first audio slice) · P1 = full
area/actor coverage · P2 = texture and identity layers.

---

## 0. Hard rules before generating anything (GDD content policy)

- **No conventional instrumental soundtrack** — not required, not desired (§21.1). The
  identity is environmental: city, wind, fire, stone, cloth, steel, voices.
- **Optional nasheed-style / non-instrument vocal ambience** is allowed "where appropriate"
  (§21.1) but is P2 and needs the same human review discipline as Arabic text: **never
  AI-generate Arabic lyrics or sacred content** (§5.2/§5.3). Nothing that reads as
  recitation of sacred text may play over ruin/combat contexts (§5.3). When in doubt, use
  wordless vocalise or leave it out.
- **Dialogue**: Arabic VO strengthens identity (§21.3) but ships only after the §5.2 human
  language review — until then all VO is **English placeholder** (same policy as strings).
  Never AI-clone a real person's voice; synthetic voices need commercial-use terms checked.
- Voice scope stays SMALL (§21.3): short lines, barks, reactions, key conversations. No
  narrator, no monologues.
- **Keep a provenance log per asset** (tool/library, plan/tier, date, license terms) — the
  M8 release audit requires it. Library sounds (Freesound etc.) need per-file license notes.

---

## 1. Engine integration contract (what makes an audio asset usable here)

- **Formats**: one-shots as WAV (16/24-bit, 44.1 or 48 kHz, mono for 3D-positioned
  sources); loops/beds as OGG Vorbis with clean loop points (or WAV with loop markers).
  Keep raw masters outside the repo; imported files live under
  `assets/audio/{combat,foley,world,ambience,ui,dialogue}/`.
- **Buses** (exist since M4, wired to the settings sliders): `Effects` (all SFX),
  `Dialogue` (VO), `Ambience` (beds + vocal ambience), under `Master`. New sounds must
  route to the right bus or the player's volume settings won't govern them.
- **Placement**: world sounds through `AudioStreamPlayer3D` (distance attenuation);
  UI/cards/ambience beds through plain `AudioStreamPlayer`.
- **Loudness discipline**: mix against the existing wind bed (−20 dB on Ambience) — combat
  reads must sit clearly above ambience without clipping; parry is the loudest non-boss
  accent by design (§17.4 unmistakable / §21.2 unique).
- **Single trigger owner** (§21.2 "audio should not play twice"): every sound has exactly
  one trigger site in gameplay code (see §5 below). When §20.4 animation events land with
  real clips, swing/impact triggers MOVE from timers to events — never both at once.
- Combat timing sounds must fit the actual AttackData windows (windup lengths differ per
  enemy variant and time-scale with the clips — prefer sounds with a clear transient that
  survives ±25% time-stretch, or ship per-variant takes).

---

## 2. Combat SFX (§21.2 priorities — this table IS the first audio slice)

| # | Asset | Notes | Pri |
|---|---|---|---|
| C1 | Light sword swing whoosh ×2–3 takes | player + soldier sabers share takes with pitch variation | P0 |
| C2 | Heavy overhead swing (bigger windup + release) | reads slower than C1 | P0 |
| C3 | Attack WINDUP riser, parryable | short, helps timing without exaggeration (§21.2); pairs with the orange telegraph | P0 |
| C4 | Attack windup, NON-PARRYABLE (breaker) | distinct family from C3 — one consistent warning language with the crimson flash (§17.4, §13.2) | P0 |
| C5 | **Parry** — unique, unmistakable | THE signature sound; nothing else may sound like it (§21.2, §17.4) | P0 |
| C6 | Block impact (shield wood/leather) | drains-stamina feel; differs clearly from C7/C8 | P0 |
| C7 | Armor hit (lamellar/mail) | armored soldier + Captain guard; metallic, no gore | P0 |
| C8 | Unguarded hit (cloth/flesh) | restrained — subtle blood policy (§5.3/§19.5) | P0 |
| C9 | Environmental hit (stone/wood) | whiffs into walls/stalls | P1 |
| C10 | Guard-break stagger (player guard + boss guard) | long punishable opening — audible "give way" | P0 |
| C11 | Boss guard deflect (steel flash pairing) | light taps bounce off the Captain's guard | P0 |
| C12 | Boss gap-closer lunge | brief cloth+step rush, readable at range (§21.2 boss cues) | P1 |
| C13 | Boss phase-two flip accent | one hit, no music sting | P1 |
| C14 | Dodge roll (cloth + scuff) | | P0 |
| C15 | Death fall (body + gear settle), player + enemy takes | | P0 |
| C16 | Flinch/stagger grunts, per family (light/armored/elite/boss/player) | exertion set, restrained (§21.1 breathing/exertion) | P1 |
| C17 | Low-stamina breathing layer (player) | must not rely on color alone (§17.4) — audio is the second channel | P1 |
| C18 | Heal drink (waterskin uncork + swallow) + interrupt spill | matches the interruptible drink timing | P0 |

## 3. Foley & movement (§21.1)

| # | Asset | Notes | Pri |
|---|---|---|---|
| F1 | Footsteps: stone/plaster set (walk/sprint) | the whole district floor today | P0 |
| F2 | Footsteps: rubble/ash set | burned approach, arena edges | P1 |
| F3 | Footsteps: wood set | rooftop route, market boards | P1 |
| F4 | Cloth + armor movement layer (walk/sprint/roll) | per armor weight: cloth, lamellar, boss | P1 |
| F5 | Enemy approach layer (steps + gear, distance-attenuated) | group fights read by ear before sight | P1 |

## 4. World interactables & narrative one-shots

| # | Asset | Notes | Pri |
|---|---|---|---|
| W1 | Brazier: checkpoint REST (ember flare + settle) | the save/reset ritual — warm, not magical | P0 |
| W2 | Brazier: lit ember loop (3D, short radius) | all three checkpoints | P0 |
| W3 | Stone slab sinking (shortcut door + great gate variants) | heavy grind + settle; gate variant longer/deeper | P0 |
| W4 | Manuscript pickup (paper + leather wrap) | 3 collectibles | P1 |
| W5 | Fountain water loop (low, safe-courtyard hub) | the calm landmark | P1 |
| W6 | Boss-bar raise / threshold crossing accent | single hit, no sting | P1 |
| W7 | Chapter intro/ending card whooshes (paper/wind, quiet) | Beat 1 and Beat 6 framing | P1 |
| W8 | Distant collapse one-shots (random, far) | the city is falling — never close enough to imply gameplay | P1 |

## 5. Ambience beds (§21.1 city; replaces the baked wind loop)

One bed per district mood, all OGG loops, Ambience bus, cross-faded by area triggers
(engine work lands with this slice — see §7):

| # | Asset | Areas | Pri |
|---|---|---|---|
| A1 | Dusk wind + distant smoke-muffled city (base bed) | whole district (replaces `wind_ambience.gd`) | P0 |
| A2 | Distant fire + occasional far collapse layer | burned approach, final gate, arena | P0 |
| A3 | Close fire crackle (burning arch, 3D) | arena landmark | P1 |
| A4 | Interior hush (wind through gaps, paper rustle) | archive annex | P1 |
| A5 | Sparse far crowd/evacuation murmur (no words) | market approach, Beat 1 framing | P2 |
| A6 | Animal accents (distant dogs, birds scattering) | alley, rooftop | P2 |
| A7 | **Vocal/nasheed-style ambience, wordless or reviewed** (§21.1, §5.2/§5.3 — see §0 rules; safe-courtyard/ending candidates only) | safe courtyard, ending card | P2 |

## 6. UI & dialogue

| # | Asset | Notes | Pri |
|---|---|---|---|
| U1 | Menu focus tick + confirm + back (restrained, woody/paper) | title, pause, settings, credits | P1 |
| U2 | Objective banner + subtitle appear tick (very quiet) | §17.1 "shown briefly" | P2 |
| V1 | Wounded Soldier — 4 lines + 1 repeat bark | English placeholder now; Arabic after §5.2 review | P1 |
| V2 | Scholar — 4 lines + 1 repeat bark | same policy | P1 |
| V3 | Player exertion-only voice (no lines) | part of C16/C17 set | P1 |
| V4 | Captain — 2–3 combat barks (challenge, phase flip) | human, disciplined, never monstrous (§13.1) | P2 |

## 7. Engine work that lands WITH the first audio slice (not assets)

- An `AudioStreamPlayer3D` + trigger hook per actor (states/DamageReceiver own the trigger
  sites: swing start → C1–C4, DamageReceiver resolution order → C5/C6/C7/C8 by result,
  guard break → C10, dodge/heal/death states → C14/C18/C15). One owner per sound (§21.2).
- Area ambience cross-fade (reuse `NarrativeTrigger`-style Area3D volumes; A1 always on,
  A2–A4 layered by region).
- Footstep timer tied to `update_locomotion` speed until §20.4 events land.
- Keep the leaked-stream-at-exit note from `wind_ambience.gd` in mind — it's engine
  teardown, cosmetic, already documented.

## 8. Recommended AI/source toolchain (verify commercial terms on your plan when you start)

| Need | Primary | Fallback / free | Why |
|---|---|---|---|
| Combat + foley one-shots (C/F/W tables) | **ElevenLabs SFX** (text→SFX) | Sonniss GDC packs, Freesound (CC0/CC-BY, log each license) | fast iteration on transient-heavy sounds |
| Ambience beds (A table) | **Stable Audio** (licensed tiers) | field-recording libraries; layering in Audacity/Reaper | long consistent loops |
| English placeholder VO (V table) | **ElevenLabs TTS** (commercial tier, stock voices only) | record yourself | small scope, placeholder anyway |
| Arabic VO (post-review) | **Human voice actors only** | — | §5.2 review policy; AI Arabic is banned outright |
| Vocal/nasheed ambience (A7) | commissioned/human-performed, reviewed | omit | §5.3 respect rules; hardest item to get right, hence P2 |
| Mastering/loudness pass | Reaper/Audacity + LUFS meter | — | mix discipline vs the §1 contract |

**Step 0 when the pass starts:** cut ONE reference scene mix (guard yard: A1 bed + F1
steps + C1/C3/C6/C5 combat set + W1 rest) and get Shehab's sign-off on the palette before
mass-producing — the audio identity equivalent of the art style board.
