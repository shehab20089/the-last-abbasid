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
| C1 | assets/characters/c1_defender/c1_defender.glb | Tripo Studio (image→3D v3.1 Smart Mesh + segmentation + 4K texture) | Starter plan, "Private Models · Commercial Use" (Shehab: paste exact ToS wording + link here) | 2026-07-17 | GPT-Image-2 hero front view (styleboard) | topology ✔ scale ✔ rig pending | 17,212 tris; shield/sword/hilt removed via segmentation; importer root_scale=1.8; UNRIGGED — Mixamo pass next; raw masters in D:\personal\abbasid-art\tripo\c1\ |

## Style board (not shipped in the build, but log the generations that seed everything)

| Board # | Tool | Plan & license | Date | Prompt summary | Kept? |
|---|---|---|---|---|---|
| 01 | GPT Image (ChatGPT) | Shehab's plan (verify commercial terms) | 2026-07-17 | C1 v1 — civilian/wanderer look (rejected for C1; candidate for C8 civilians / C6) | yes |
| 02 | GPT Image (ChatGPT) | Shehab's plan (verify commercial terms) | 2026-07-17 | C1 v2 — mail+lamellar defender, helmet, shield w/ geometric motif (APPROVED C1 anchor) | yes |
