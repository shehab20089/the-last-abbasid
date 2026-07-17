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

## Style board (not shipped in the build, but log the generations that seed everything)

| Board # | Tool | Plan & license | Date | Prompt summary | Kept? |
|---|---|---|---|---|---|
| 01 | GPT Image (ChatGPT) | Shehab's plan (verify commercial terms) | 2026-07-17 | C1 v1 — civilian/wanderer look (rejected for C1; candidate for C8 civilians / C6) | yes |
| 02 | GPT Image (ChatGPT) | Shehab's plan (verify commercial terms) | 2026-07-17 | C1 v2 — mail+lamellar defender, helmet, shield w/ geometric motif (APPROVED C1 anchor) | yes |
