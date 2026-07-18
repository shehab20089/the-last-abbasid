# Asset Provenance Log — The Last Abbasid

Required by ART_ASSET_LIST §0 / AUDIO_ASSET_LIST §0; the M8 release licensing audit reads
this file. **One row per generated or sourced asset, filled in the day you make it** —
reconstructing licenses months later is how release audits fail.

Review columns per GDD §24.2: check commercial rights, art-direction consistency,
historical plausibility, anatomy/topology, rig compatibility, hidden trademarks or copied
designs, religious/cultural mistakes, performance cost. Mark ✔ only after you actually
looked.

| Sheet ID | File(s) in repo | Tool / source | Plan & license terms | Date | Prompt / source ref | §24.2 review | Notes |
|---|---|---|---|---|---|---|---|
| C1 mesh | (superseded by rigged GLB) | Tripo Studio (image→3D Smart Mesh + 4K texture, T-pose gen) | Starter plan, "Private Models · Commercial Use" (Shehab: paste exact ToS wording + link here) | 2026-07-17 | GPT-Image T-pose front view (styleboard) | topology ✔ scale ✔ | 17,212 tris; T-pose gen so no shield/sword baked; raw masters in D:\personal\abbasid-art\tripo\c1\ |
| C1 rig+anim | assets/characters/c1_defender/c1_defender_rigged.glb | Mixamo (auto-rig humanoid) + Blender 5.2 headless assembly | Mixamo: Adobe account, royalty-free per Mixamo ToS (Shehab: confirm) | 2026-07-17 | 10 Mixamo clips (sword-and-shield idle/walk/run/slash×2/block/roll/impact/drinking/death) | rig ✔ skin ✔ anim ✔ | Skeleton 65 bones; 10 clips renamed to RigAnimations.CANONICAL_CLIPS; idle/walk/run loop; Tripo textures transplanted; importer root_scale=2.0. Assembly gotcha logged in [[c1-defender-pipeline]]: apply ROTATION-only in Blender (scale-apply breaks skin), bind NLA action_slot (Blender 5.2), scale via Godot root_scale |
| C1 attack set (v8) | same GLB (rebuilt 2026-07-18) | Mixamo — **Pro Sword And Shield Pack** (51 anims, downloaded as one pack, "No Character") | same Mixamo terms as above | 2026-07-18 | attack(4)→swing, slash(5)→swing_2, slash(3)→swing_3, attack(3)→heavy_swing, slash(4)→heavy_swing_2 | anim ✔ motion-profiled ✔ | Replaces the v7 attack clips, which motion-profiling showed were deep crouching lunges (hips drop ~22, travel ~125) — the pack clips stay upright (drop 1–7, travel 4–26). One animator = the chain reads as one move set. Trims chosen so each clip's peak-motion contact frame lands on its AttackData hitbox window; every clip now plays within 4% of natural speed. **v10:** windows re-chosen YAW-NEUTRAL (net facing change ≤4 deg; the earlier windows cut mid-spin and left the pelvis up to 166 deg off), and the assembly now subtracts a first-to-last drift ramp from the Hips so no clip carries net horizontal root motion while its authored sway survives (GDD §20.3) |
| C1 variety clips | same GLB (rebuilt 2026-07-18) | Mixamo | same Mixamo terms as above | 2026-07-18 | 6 more clips: Sword And Shield Slash (74f→swing_2), Sword And Shield Attack (40f→heavy_swing_2), Standing Dodge Backward/Left/Right (→dodge_back/left/right), Sword And Shield Strafe with In Place (→block_walk) | anim ✔ motion-profiled ✔ | RigAnimations.OPTIONAL_CLIPS set; swing_2 trimmed 18–56, dodge_back 1–33; strafe exported In-Place (looping guard walk needs no root travel); left/right verified mirrored via hips-X profile |

## Style board (not shipped in the build, but log the generations that seed everything)

| Board # | Tool | Plan & license | Date | Prompt summary | Kept? |
|---|---|---|---|---|---|
| 01 | GPT Image (ChatGPT) | Shehab's plan (verify commercial terms) | 2026-07-17 | C1 v1 — civilian/wanderer look (rejected for C1; candidate for C8 civilians / C6) | yes |
| 02 | GPT Image (ChatGPT) | Shehab's plan (verify commercial terms) | 2026-07-17 | C1 v2 — mail+lamellar defender, helmet, shield w/ geometric motif (APPROVED C1 anchor) | yes |
