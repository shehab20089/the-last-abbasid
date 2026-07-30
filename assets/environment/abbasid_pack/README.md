# Abbasid Architecture Pack

Procedural Abbasid-era (8th–13th c.) architecture, hand-built from a parametric
Blender script. Original work — **not** AI-generated geometry, no third-party
licence to clear. Source lives outside the repo at `D:\Blender\abbasid_city\`.

Covers ART_ASSET_LIST **E1/E2** (wall segments), **E3** (grand arch / gate),
**E9** (distant vista: rooftops, domes, minarets), and feeds **P1** (market
stalls) / **P8** (cart, crates) via the market piece.

## Contents

| File | Tris | Notes |
|---|---|---|
| `mosque.glb` | 118,636 | Domed prayer hall + 36.9 m minaret + arcaded sahn. **Exterior only** |
| `palace.glb` | 173,650 | Two storeys on a plinth, 5 domes, pishtaq, full arcades |
| `madrasa.glb` | 125,542 | Courtyard college, two-level arcades, tiled iwan |
| `caravanserai.glb` | 81,690 | Fortified courtyard inn, camel-height portal |
| `market.glb` | 71,222 | Arcaded hall + awning stalls, carts, crates, jars |
| `watchtower.glb` | 9,098 | Battered tower on a rock knoll, timber lookout |
| `city_gate.glb` | 13,360 | Pointed arch, portcullis, banners, flanking bastions |
| `wall_segment_20m.glb` | 3,928 | Tiles end-to-end; stepped merlons, wall-walk |
| `wall_tower.glb` | 7,048 | Square curtain-wall tower |
| `house_a..d.glb` | ~12,700 ea. | Four genuinely different residential massings |
| `palm_tree` / `cypress_tree` / `shrub` / `rock` | 108–2,564 | Scatter set |

Total ~660k triangles, ~45 MB.

## Conventions

- **Metres, 1 unit = 1 m.** Bases sit on `y = 0`, footprints centred on origin.
- **Front faces +Z** after the glTF Y-up conversion. So rotate `0` for a piece
  north of the viewer, `180` south, `+90` west, `-90` east.
- Flattened to **one mesh per material** (12–21 surfaces per building, down from
  hundreds of source objects) and triangulated. All transforms are baked in.
- UV1 is a **box projection at 4 m per UV tile**, matching `textures/`.

## Textures

`textures/` holds seamless tiling PBR at 1024²: `ashlar`, `brick`, `plaster`,
each with `_albedo` + `_normal`. They tile perfectly by construction (drawn
procedurally, not baked — the source shader layers 3D noise, which can never
tile). Regenerate at any size:

```bash
blender.exe -b --factory-startup --python D:/Blender/abbasid_city/make_tiling_textures.py -- <outdir> 2048
```

Roughness is a scalar per material, not a map — stone barely varies.

## Collision — there is none, deliberately

No piece ships a collider. Level collision in this project is hand-placed
graybox boxes (`Geometry/*` StaticBody3D), and the navmesh baker only parses
static colliders in the `navigation_geometry` group, so art with baked collision
would fight both. To add collision to a piece, use Godot's glTF node-name
suffixes (`-col` trimesh, `-convcol` convex, `-colonly`) or generate it in the
editor. **Background vista pieces should stay collider-free.**

## Known limits

- **No Draco.** Godot 4.7 rejects `KHR_draco_mesh_compression` outright, so the
  files are uncompressed glTF. This is why the pack is 45 MB, not 6 MB.
- Curve resolution is halved vs the render source (`DETAIL = 0.5` in
  `export_asset_pack.py`) — every dome was 9,812 tris at full rate.
- Tile fields are flat colour + normal; there is **no geometric arabesque** and
  no calligraphy anywhere (see policy note below).
- Landscaping is baked into `palace` and `mosque` (cypresses, palms). Fine for
  background; less flexible if you want a bare building.
- Buildings are exteriors — no interiors, no enterable volumes.

## Content policy

Per GDD §5.3 / §5.2 and ART_ASSET_LIST §0:

- **No Arabic text, calligraphy, Quranic inscription or invented script appears
  anywhere in this pack.** Ornament is geometric and architectural only. Nothing
  needs human text review.
- The mosque is **exterior only** and is intended as respectful background /
  skyline. It is not an arena and has no interior.
- Historical framing is reconstruction: generic Abbasid civic architecture, not
  a portrait of a specific surviving monument.

## Verifying

```bash
godot.exe --headless --path . --script res://tools/verify_abbasid_pack.gd
```

Checks every piece loads, has surfaces, has UV1, and falls inside its expected
world-space span. Exit 0 = pass.
