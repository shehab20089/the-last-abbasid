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
| W1 sword | assets/weapons/w1_sayf.glb | Hand-modelled in Blender 5.2 (parametric script, NOT AI-generated) | Original work — no third-party licence to clear | 2026-07-18 | Straight double-edged *sayf*, 96 cm overall / 80 cm blade, plain iron. Anchored on the Blacas Ewer (Mosul, signed and dated 1232), which shows infantry with straight blades 26 years before the sack | forms ✔ historical ✔ no-text ✔ | 2,936 tris (rework v2). Rejected as anachronistic or elite: curved sabre (Turkic mounted, not Arab foot, in 1258), watered steel, silver/gold inlay, 14th–15th c. Mamluk hilt finish. Every millimetre figure is reconstruction [R] — no securely provenanced Abbasid Baghdad kit survives |
| W2 shield | assets/weapons/w2_daraqa.glb | Hand-modelled in Blender 5.2 (parametric script, NOT AI-generated) | Original work — no third-party licence to clear | 2026-07-18 | Round *daraqa*, 52 cm, 4-ply hardened hide, conical iron boss, centre grip. Gorelik: 8th–13th c. Syrian/Iraqi shields were small, round, leather, reinforced with conical metal bosses | forms ✔ historical ✔ no-text ✔ | 2,544 tris (v2 rework). NO wooden core — so the damage state is delaminated hide, never split planks. No metal rim band, no radial studs (later Iranian). No calligraphy, no talismanic letter/number squares, no Seal of Solomon: the object is struck and dropped (§5.3) |
| E1/E2/E3/E9 architecture pack | assets/environment/abbasid_pack/ (17 GLB + 6 PNG) | Hand-modelled in Blender 5.2 (parametric script, NOT AI-generated geometry) | Original work — no third-party licence to clear | 2026-07-28 | Abbasid-era building concept sheet (user-supplied reference, 8 panels: palace, mosque, madrasa, market, caravanserai, watchtower, city wall + gate, house) | forms ✔ historical ✔ no-text ✔ perf ✔ | ~660k tris total, 45 MB. Flattened to 12–21 meshes per building from 300–2,400 source objects; box-projected UV1 at 4 m/tile; seamless tiling ashlar/brick/plaster at 1K. **No Draco** — Godot 4.7 rejects `KHR_draco_mesh_compression`, which is why it is 45 MB and not 6 MB. Curve resolution halved for the game build (every dome was 9,812 tris at render rate). **No Arabic text or calligraphy anywhere** (§5.2 — nothing to review); mosque is exterior-only background per §5.3. No colliders by design: level collision stays graybox boxes and the navmesh baker only parses the `navigation_geometry` group. Measured cost in district.tscn: **+212k primitives/frame (+166%) and +144 draw calls (+54%)**, from the district spawn at 720p on an RTX 3070. The fps delta is NOT measurable — the probe reported a flat 144 in every phase because it stayed vsync-capped (it even derives an impossible −1.0 fps for the buildings), so no frame-time claim is made here. **Not yet profiled at the §22.15 target (1080p, mid-range hardware), and sampled from one viewpoint only** |

## Style board (not shipped in the build, but log the generations that seed everything)

| Board # | Tool | Plan & license | Date | Prompt summary | Kept? |
|---|---|---|---|---|---|
| 01 | GPT Image (ChatGPT) | Shehab's plan (verify commercial terms) | 2026-07-17 | C1 v1 — civilian/wanderer look (rejected for C1; candidate for C8 civilians / C6) | yes |
| 02 | GPT Image (ChatGPT) | Shehab's plan (verify commercial terms) | 2026-07-17 | C1 v2 — mail+lamellar defender, helmet, shield w/ geometric motif (APPROVED C1 anchor) | yes |

### W1/W2 rework, v2 (2026-07-30)

Both weapons remodelled from the same researched spec — no design change, a
build-quality change. v1 was assembled from scaled primitives with flat colours.

| | v1 | v2 |
|---|---|---|
| Blade | ring loft, fuller faked by nudging verts | lofted real cross-section; fuller has floor, walls and shoulders; distal taper |
| Guard | scaled cube with its tips dragged down | bar swept along a drooping arc, superellipse section, flared tips |
| Grip | plain cylinder | waisted oval with a 9-turn cord wrap as real ridges, 5° cant |
| Pommel | UV sphere with a cos(3a) wobble | revolved trilobate profile seated into the grip + peen button |
| Shield | cone + separate flat flange | revolved dished profile with a rolled rim showing the laminate edge; one-piece riveted conical boss; slight out-of-round so it is not machined |
| Tris | 952 / 2,342 | 2,936 / 2,544 |

**Materials are per-part factors, not textures.** A baked PBR atlas was built
and rejected: `smart_project` packed the fittings as slivers into 38% of the
sheet and they baked black. Two real gotchas found on the way and worth keeping
written down — bake type `DIFFUSE` returns BLACK on a metallic surface (base
colour and metalness must both be baked through an Emission swap), and small
islands lose their content to bake margin. Three correct materials per weapon
(blade iron / fitting iron / leather; hide / iron / pad) carry correct colour,
metalness and roughness with no UV fragility, which is the right trade at
gameplay distance. A proper texture pass with hand-authored seams is follow-up
work, not a blocker.
