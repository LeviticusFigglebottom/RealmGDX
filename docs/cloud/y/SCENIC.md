# Scenic places and their stories, by biome (cloud Y, INBOX_Y 2026-12-22 evening, SLICE_PLAN row 3)

74 places, two for each of the 37 biomes, each with a title, a sight, a tale, two acts of its own and a form. No two share a
line, a tale, a form or an outcome (`test_wild_scenic` SC1).

- **Words**: `tools/scenic/places_a.txt`, `places_b.txt`; `build_scenic.py` writes `data/surfacing/scenic.json` from them (`--check` in SC5).
- **Where**: only with the country on (`REALM_REGION=1`). `WildCountry.add_scenic` sets both places of each biome the country has
  once, on that biome's own ground, last of all, so that the roads' rhythm and the dens stay exactly as they were. They
  lie off the roads: a detour. A country shows only the biomes it has.
- **What he does there**: the look tells the tale and marks the nearest place he has not found. One act gives rest, a boon or
  care (a place looked after is spoken of in town); the other is often a taking, with a price: an ill omen, a hurt, or the
  place bare for days. The effects are those the wild places had; nothing new to learn.

## What the lanes must build

**Nothing of these forms is built.** Until then a plain stone cairn (`waycairn`) stands at each. The forms are written for
look and nature: size, material, light, motion and the one thing the eye goes to. In the file: `places.<id>.form`.
First, because they carry the most: `sc:one_tree`, `sc:door_in_sand`, `sc:the_waltz`, `sc:blue_nave`, `sc:lamp_trees`,
`sc:rain_from_below`, `sc:gourd_council`, `sc:white_hand`, `sc:ship_of_birds`, `sc:drowned_light`.
Sounds wanted (AU): bells (`bell_field`), the blowhole's note, the booming dune, frogs that begin one by one, the harp.

## The table: each place in one line

Seventeen of the first 74 were too near to something we have or to each other, and were written anew on 2026-12-23: a second lone
door, three rows of ribs, two drowned churches, two bird parliaments, two pairs of stones that nearly touch, two things held in clear
matter, three rows of lamps, two mirrors, and ten that a POI kind already was (chalk hill figure, ice cave, cliff dwellings, sinkhole,
mausoleum row, upward falls, drowned village, dragon's bones, fairy ring, tor). "Nearest kin" names what is closest now: (1) a cousin, (2) mind it when
building: another outline, another act. `make_doc.py --check` fails when two are seen alike from afar.

<!-- LIST -->
<!-- /LIST -->

## The forms

<!-- FORMS -->
<!-- /FORMS -->
## Not proved

- Seen by nobody: no frames, no forms.
- Played by keys: see STATUS_Y for which place, on which seed. The others are proved by rule: that they stand, on fit ground
  of their own biome, and that each act does what its data says.
- `underdeep` and `warscar` have places, but no country page is of those biomes today, so they are not met yet; the same holds for
  any biome a region does not lay out.
