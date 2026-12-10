# Biome sheets: palette and identity contact sheets

`tools/biome_sheets/render.py` draws one PNG contact sheet per biome plus an overview and a similarity matrix,
and scores how distinct every pair of biomes is. It uses Pillow only (no Godot), reads `data/biomes/**`
and the reference `voxel_palette.gd`, and writes nothing inside the repo unless you point `--out` there
(`tools/biome_sheets/out/` is gitignored).

```
python3 -m pip install -r tools/biome_sheets/requirements.txt
python3 -m pytest -q tools/biome_sheets/tests
python3 tools/biome_sheets/render.py --data data/biomes --out /tmp/biome_sheets
```

Options: `--ref <voxel_palette.gd>` (default `<repo>/reference/game/world/voxel_palette.gd`),
`--only <id> ...` (draw some sheets; scores still use every biome), `--no-sheets` (report only).
A run over the 37 biomes takes about 8 s, almost all of it PNG encoding.

## Outputs

| File | Content |
|---|---|
| `<biome>.png` | The contact sheet (below). |
| `overview.png` | Every biome as a card: top ground ramp, then sub/cliff/accent, then flora colours, glow groups as badges. A red frame marks a biome in a flagged pair. |
| `similarity.png` | 37 x 37 matrix of the similarity score, stretched to the set's range; red dots mark flagged pairs. |
| `report.md` | Flagged pairs, contradicted `distinct_from` claims, wording to check, claims under pressure, palette housekeeping, per-biome look statistics. |
| `report.json` | The same, machine-readable, including every pair's per-channel distances. |

Files in `data/biomes` starting with `_` are shared tables (`_index.json`, `_pois.json`,
`_shared_palette.json`), not biomes.

## What a biome sheet shows

- **Header:** name, id, family, rollout, layer, overlay flag, tagline, `tone` whimsy/dread bars, mean L*/C* of the look.
- **Palette groups:** every group the biome uses, roles first (top, sub, deep, cliff, path, shore, accent), as
  swatch strips of the actual shades. Each row shows where the group comes from (`biome-local`, `shared palette`,
  or `ref:<kit>` for the reference palette), the surface kind, a sway badge when sway > 0, a GLOW badge, and
  where the biome uses it (roles, strata, cover, flora, walls, frame, roof). Inherited groups nothing uses
  say "inherited, not used"; local ones say "declared, not used". The water tint closes the list.
- **Flora** (species, op, density, the groups it paints with), **ground cover**, **POIs** as a weight bar chart
  (dark POIs in red, from `_pois.json`), **settlement** (materials, roof styles, special buildings, layout,
  tier), **quirks**.
- **distinct_from:** the claim, the result of every machine check on it, and the three nearest biomes with
  their palette distance, feature Jaccard, similarity and flags.

### Palette resolution

A group name resolves as the game does (BIOMES.md section 4 and art rule 7): biome-local group first (a local
group may override a reference name for that biome), then `_shared_palette.json`, then the reference
`voxel_palette.gd`. The reference is GDScript, so it is parsed from source like `tools/config_lint.py` does,
but per kit: `_add` calls before the first `if kit == ...` block are kit `common`, and a name defined in
several kits resolves in the order common, overworld, matter, dungeon, people, critters (biomes are
overworld content; `sand` differs between overworld and matter, for example). Groups a reference flora op
paints with are taken from `flora.gd` (oak: bark + oakleaf, pine: pinebark + pine, ...); a flora
`palette` override replaces them, and a `planned:` op uses any group its `recipe` names.

## Distinctness metric

### Palette distance (role-matched mean CIEDE2000)

Colours are converted sRGB -> CIELAB (D65) and compared with CIEDE2000 (Sharma, Wu & Dalal 2005; the tests
check the formula against 12 rows of their published test data). Two shade sets are compared with a
symmetric mean nearest-shade distance: each shade finds its closest shade on the other side, and the two
directional means are averaged.

Each biome is split into visual channels, matched channel to channel between two biomes and averaged with
these weights:

| Channel | Groups | Weight |
|---|---|---|
| top | `roles.top` | 3 |
| canopy | every group its flora paints with | 2 |
| cliff | `roles.cliff` | 1.5 |
| accent, sub | `roles.accent`, `roles.sub` | 1 each |
| cover | ground cover groups with density > 0 | 0.75 |
| water, path, shore | `water.tint`, `roles.path`, `roles.shore` | 0.5 each |
| deep | `roles.deep` | 0.25 |

A channel one biome has and the other lacks (a biome with no flora) counts as dE 40, roughly "a different
colour family". Channels both lack are skipped.

### Feature Jaccard

Jaccard index over the union of flora species, POI ids and settlement special buildings
(`|shared| / |either|`), prefixed so a POI and a building with the same name don't collide.

### Similarity and flags

`similarity = 0.6 x max(0, 1 - dE/40) + 0.4 x Jaccard` ranks pairs. Flags:

| Flag | Rule |
|---|---|
| look-alike | palette dE < 15 **and** Jaccard >= 0.20 |
| palette-twin | palette dE < 8 |
| feature-twin | Jaccard >= 0.30 |

The thresholds were calibrated on the 37 biomes of December 2026. Across the 666 pairs the median palette
distance is 19.8, the 5th percentile 10.9, and below 8 sit 6 pairs (about 1%); the median Jaccard is 0.04 and the
95th percentile 0.18. The flags therefore pick out roughly the closest 2% of pairs, the ones worth a
reviewer's side-by-side look. They are constants at the top of `bsheets/metrics.py`.

## distinct_from checks

`distinct_from` is a free-text sentence, so only its checkable words are tested (`bsheets/claims.py`):

- **Colour words** (white, black, grey, silver, red, rust, orange, gold, yellow, ochre, green, teal/turquoise,
  blue, violet/purple, pink, rose, brown, pastel) must match at least one shade of a group the biome uses or
  its water tint, by CIELCh lightness/chroma/hue ranges. A colour word next to "glow"/"glowing" must match a
  **glow** group. A hyphen compound ("grey-white") passes if either colour is present. "glow" alone needs a
  glow group.
- **Phrase rules:** "no plants" (empty flora), "zero/no trees", "single-species" and "N tree species"
  (living tree flora), "tallest relief" (max `terrain.relief_m`), "flat" (relief at or below the median),
  "nothing burns" (`matter.fire_spread_mult` <= 0.1), "Nx trees" (largest tree `scale` >= N),
  "only painted-wall" (unique painted wall group), "only ... overlay / spreads" (overlays in `_index.json`),
  "brightest <x>" / "maximum colour" / "desaturated" (mean L* / C* of non-glow visible shades, 1.0 tolerance),
  "brighter/gentler than <biome>" (L* / `tone.dread`), "most alien surface" (top ground farthest from every
  other top ground).

Results are PASS, FAIL (the numbers contradict the claim) or CHECK (the data supports only part of a
uniqueness wording). Words no rule covers are left to the reviewer, who reads them against the sheet; the
report also lists every biome in a look-alike or palette-twin pair with its claim ("claims under pressure").

## Palette housekeeping

Two findings come out of the same data and are listed in the report: biome-local groups that no role,
strata, ground cover, flora or settlement field uses, and local ramps in two biomes that are identical or
closer than dE 1 (indistinguishable), which art rule 7 says belong in `_shared_palette.json`.

## Determinism

Text uses Pillow's bundled font, so a render depends only on the data and the Pillow version
(`requirements.txt` pins it). The tests render the fixture overview twice and compare pixel hashes, and with
the pinned Pillow also against a stored golden hash. After a deliberate drawing change, update
`GOLDEN_OVERVIEW_SHA256` in `tests/test_render.py`.

## Examples

`tools/biome_sheets/examples/` holds three small renders from the real data (quantised to save space):
the overview, the similarity matrix and one biome sheet.
