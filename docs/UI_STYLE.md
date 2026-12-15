# RealmGDX UI style

This is the visual language for every RealmGDX screen. It fills the "one visual language" part of GAPS G-28 (UI kit and screens spec). G-28's "whimsical" stands, refined by the owner's tone decision in §1: whimsical but never cartoony, with dark and regal registers. The screen list and behaviour stay in G-28 to G-34.

Mockups: `docs/ui-mockups/index.html` (static HTML and CSS, open in any browser). They use real repo content: culture names, proverbs, quest templates, item stats and magic schools. Some dialogue and ledger lines are sample text written in each culture's voice.

Status: proposal. The owner approved the look (third pass, 2026-12-13) and set the tone (§1). The skin-assignment choices in §2 and the open questions in §10 have not been decided.

## 1. The rule

Every screen is an object someone in the realm made, in their own material: a slate, a ledger, a satchel, a tapestry, a book.

- The layout skeleton, slot positions, tab order and keybinds never change between skins.
- Only the skin changes: ground, ink, accent, frame, corner ornament, title font and icon frame.
- Tone (owner decision, 2026-12-13): **whimsical, but never cartoony.** Serious and dark fantasy in some places, beautiful and regal in others, so it reads as a true immersive RPG. This matches GAME_PLAN §8 #3 and STYLE_RULES §7 (whimsical world, dark places and events in contrast) and adds a regal register. Character and humour live in the writing and in handmade detail, never in rounded, bouncy or comic art.

### 1.1 Three registers

Every skin sits in one register by default. A place or event can push a screen into another one (see §2: a dark place overrides the owner's skin).

| Register | Feel | Materials and finish | Cultures (default) | Screens and places |
|---|---|---|---|---|
| Whimsical | warm, handmade, lived-in storybook; never cute | vellum, oak, leather, wool, chalk; ink and brass | Hearthfolk, Hedgefolk, Canopy kin, Clanfolk, Steppe riders | inn, market, journal, inventory, cottages, fairs, festivals |
| Regal | beautiful, formal, gilded and calm; space around text | plaster, marble, tapestry, gilt, fine ruled lines, wax seals | Imperial, Wellfolk, Fjordfolk halls and sagas | main menu and title, settlement screen, council votes, temples and courts, banking, credits |
| Dark | serious, cold, quiet; low saturation, no gore in the frame | cold iron, wet stone, bone, hide, tar | Goblin warren, Forgefolk deep halls, Fenfolk mire | dungeons, crypts, gallows, plague pits, battlefields, rot magic, death and execution entries in the chronicle |

Rules for the registers:
1. The layout and type rules in §3 and §4 never change between registers. Only ground, ink, accent, frame and texture do.
2. Dark screens stay readable: contrast rules still apply, and gore is never part of the frame. Any gore shown follows `content.gore`.
3. Regal screens earn their weight with spacing and fine gilt rules, not with heavy ornament.
4. Whimsical screens get their charm from handmade detail (stitching, chalk, wear), not from rounded shapes, bright saturation or comic fonts.

## 2. Whose skin (proposal)

| Screen | Skin comes from |
|---|---|
| Dialogue | the speaker's culture |
| Shop, price board, settlement screen | the settlement's culture |
| Chronicle page, letter, notice, book | the writer's culture |
| Inventory, journal, map | the player's origin culture |
| Item card or tag | the maker's culture (from the item's CraftProfile) |
| HUD | `hud_iron`, dark forged iron, low and sharp (decided 2026-12-14, "mix by screen"): drawn metal with no panels, a crest with the origin sigil, enamel bars ending in spear points, diamond sockets with drawn icons, text on soft dark washes; the arrival digest stays a chalk slate in the place's culture |
| Pause, settings and the other menus | `menu_gilt`, the gilded storybook: carved gilt frames with pearls and corner scrollwork on dark velvet, gems, laurel sprigs on the chosen line, cloth pennants for tabs, carved plaques for buttons; book pages inside stay in the player's origin culture |
| Crafting and journal | crafting is `forge_iron`, the HUD's metal as a riveted plate lit from the hearth; journal, map and codex take `manuscript` illumination (gold-leaf initials on lapis and vermilion, painted vine bars in the margins) over the culture's page |
| Main menu | its own board: the painted dusk scene with the hanging menu panel (`mainmenu.html`) |
| Dungeon, gallows, rot site | the dark variant (corrupt and dark palette groups) |

## 3. Layout and legibility rules

These are hard rules. The third pass was built to them and every board was measured against them.

1. **Text is always upright.** No rotated panels or tilted text. Only ornaments, patterns and corner pieces may turn.
2. **Decals never cover text.** Seals, ribbons, nails, glyphs and portraits sit in their own reserved slot in the layout (a flex or grid cell), never on top of a text column.
3. **Text never touches a frame.** Keep at least 26 px (at 1080p) between a frame rule or corner ornament and the nearest text.
4. **Text never clips.** Every column must fit its panel at the largest text-size setting (G-33). Panels grow or scroll; they never cut a line.
5. **Body text contrast is at least 4.5:1** on its ground, chalk and woven grounds included.
6. **Colour is never the only signal.** Price states, awareness and danger also carry a word, shape or icon (G-33).

## 4. Type

- **Body (one font for everything you must read):** EB Garamond, regular, italic and semibold. 17 to 23 px at 1080p. In Godot, keep today's scaling: body `vs.y / 48`, dialogue `vs.y / 40`.
- **Labels:** the skin's title face in mixed case, 15 to 18 px, no wide letter spacing. Spaced capitals in a generic serif read as a form, not as something made in the realm.
- **Titles:** one font per culture, for names, headers and seals only.

| Skin | Title font |
|---|---|
| HUD, pause, settings frame | IM Fell English SC (the hand of the realm's scribes) |
| Hearthfolk | IM Fell English SC |
| Fjordfolk | Pirata One (with Noto Sans Runic for rune bands) |
| Imperial | Cinzel |
| Clanfolk | Uncial Antiqua |
| Fenfolk | Grenze |
| Hedgefolk | Almendra |
| Forgefolk | Germania One |
| Wellfolk | Reem Kufi |
| Steppe riders | Kelly Slab |
| Canopy kin | Aboreto |
| Goblin warren | Grenze Gotisch |

All of these are Google Fonts under the SIL Open Font License, so they can ship inside the game. Check each licence when you bundle the files, and add them to the provenance ledger (G-42).

Dropped from earlier passes for looking too cartoonish: Creepster, Henny Penny and Cinzel Decorative.

## 5. Colour

Pick every colour from `game/world/voxel_palette.gd` groups and each culture's `requested_palette` (`data/cultures/_shared.json`), so a Fjordfolk menu and a Fjordfolk hall share one madder red. The mockups' hex values are stand-ins for those group names. Magic glyph colours come from `data/magic/schools.json` and never change with the skin.

## 6. Materials per board

| Board (mockup file) | Material | Skin |
|---|---|---|
| Main menu (`mainmenu.html`) | painted dusk scene, dark leather menu panel with brass rules, vellum world card | neutral |
| Dialogue (`dialogue.html`) | vellum speech column, engraved portrait in a gilt oval, brass name plaque; second panel in tarred Fjordfolk plank with a knotwork band | speaker |
| Inventory (`inventory.html`) | stitched leather satchel with recessed slots; maker's tag on ruled Fenfolk paper | origin, plus the maker for the tag |
| Market (`market.html`) | chalk slate in an oak frame for daily prices; plaster forum office with a gilt licence seal | town |
| Journal (`journal.html`) | open leather-bound book, page stack, ribbon, cloth tabs for hint level (Full, Light, None) | origin |
| Chronicle (`chronicle.html`) | carved runestone (Fjordfolk), ruled ledger with a wax seal (Fenfolk), torn scrap with a tally (goblin) | writer |
| Settlement (`settlement.html`) | woven tapestry on an iron pole, stepped border, woven hammer emblem | town |
| Magic and dark (`magicdark.html`) | engraved glyph roundels on dark board; cold iron and stone for the dark variant | shared; dark variant |
| Skins sheet (`skins.html`) | one plate per culture in its own material | all |
| Gameplay HUD (`hud.html`) | `hud_iron`, dark forged iron: a crest with the origin sigil, enamel bars with spear points and engraved glyph studs, diamond sockets on an iron rail with drawn icons (sword, shield, bow, draught), a blade-shaped compass with a gilt notch, notices and captions as text on dark washes with iron ring sigils, the place name in big gilt letters between flourishes, a boss bar with iron horns | `hud_iron`; digest and card take the place; dark variant in dark places |
| Pause and settings (`pause.html`) | pause: a carved gilt arch on velvet, the settlement's medallion in a laurel wreath and its name on a cloth ribbon, the chosen line in gilt with laurel sprigs; settings: a chamfered gilt frame, cloth pennants on a gilt rod for tabs, a ruby slider handle, emerald switches with On and Off written | `menu_gilt` |
| New Journey and Load (`journey.html`) | New Journey: a gilt-framed velvet case with origin charters pinned in it, each in its people's material, the chosen one sealed in red wax; the summary a letter of passage with a green seal; steps as pressed seals. Load: the player's chronicle page in a gilt frame with a ribbon | `menu_gilt`; charters by culture |
| Character (`character.html`) | gilt frame on velvet with the name in gilt; two parchment leaves; cloth tabs sewn to the frame's edge; mastery as notched tally sticks; perks as wax-seal, pen-ring and iron tokens; standing on a red cloth banner with a rank seal | `menu_gilt`; leaves by origin |
| Crafting (`crafting.html`) | `forge_iron`: a riveted forged plate with iron spurs, lit from the hearth; patterns on smoked parchment; the recipe chalked on the smith's slate; maker's tag a real tag on twine, on ruled Fenfolk paper | `forge_iron`; contents by origin, the tag by maker |
| Map and waypost (`map.html`) | full-bleed vellum chart with sepia ink and a compass rose; cartouche as a scroll with rolled ends and a gold-leaf initial; legend slip and place inspector with painted vine margins and an illuminated initial; waypost as an oak post with painted finger boards pointing each road's way | origin with `manuscript` illumination; waypost by the settlement |
| Codex (`codex.html`) | a bestiary bound in plum leather with iron corners and a gilt-tooled title, open on two parchment pages; contents with rubricated numerals and a ribbon; entry with an illuminated gold-leaf initial, painted vine bars in the margins and a woodcut | `manuscript`; entries by writer |

Texture is made from noise (grain, fibre, mottle, stone) at low opacity, never from a busy picture behind text. In Godot, use a small tiling noise texture per material inside a `StyleBoxTexture`.

## 7. Icons

Fine single-weight line icons on a 48 px grid, light ink on a dark recess. No pixel-art icons inside framed panels. The world's voxel look stays in the world.

## 8. Data and implementation sketch

One file per culture: `data/themes/fantasy/ui/<culture>.json`.

```json
{
  "ground": "palette_group_name",
  "ink": "palette_group_name",
  "accent": "palette_group_name",
  "metal": "palette_group_name",
  "material": "vellum | leather | plank | slate | plaster | weave | stone | ledger",
  "frame": "double_rule | knotwork | meander | stitched | stepped",
  "title_font": "res://fonts/....ttf"
}
```

A small `UiSkin` helper builds a Godot `Theme` from it (`StyleBoxTexture` nine-slice frames, fonts and colours), so the code-built panels keep working and only swap their theme. Choosing a skin per screen follows §2.

## 9. Boards mapped to today's Godot screens, and a suggested order

| Order | Board | Replaces or adds | Today's code |
|---|---|---|---|
| 1 | Skin system and fonts | new `UiSkin` helper, `data/themes/fantasy/ui/*.json`, bundled fonts | none yet; panels use `StyleBoxFlat` |
| 2 | Dialogue | restyle | `game/dialogue/ui/dialogue_panel.gd` |
| 3 | Pause and settings, HUD | restyle in `hud_iron` and `menu_gilt` (§2) | `game/scenes/inn/pause_menu.gd`, `game/scenes/inn/inn_hud.gd` |
| 4 | Main menu | new screen; hands off to the M6 new-game UI | none in `game/`; new-game UI is in `spikes/m6_new_game` |
| 5 | Journal | new screen (G-31) | none |
| 6 | Inventory and item card | new screen (G-30) | none |
| 7 | Market board and trade | new screen (G-55); the voxel price board stays the diegetic first surface | none |
| 8 | Settlement | new screen | none |
| 9 | Chronicle | restyle the viewer | `spikes/chronicle_view` |
| 10 | Magic glyphs and the dark variant | shared glyph set and a dark theme | `game/magic` (data only) |

Dialogue and the HUD come first because they are the only framed screens players see today.

## 10. Open questions

1. Should the skin follow the speaker or the place when they differ (a Fjordfolk trader in an Imperial forum)? This proposal says the speaker.
2. One skin per culture (12), or one per style group first (Anglo, Norse, Latin, Fey...) as Age of Empires 2 does, with per-culture overrides later?
3. Goblin screens: build them from mismatched frames taken from other cultures, or give goblins one plain skin of their own?

## 11. References and what each one lends

- **Pentiment:** a script for every hand. The model for one title font per culture.
- **Kingdom Come: Deliverance:** the codex and journal as a real manuscript.
- **Disco Elysium:** a tall, readable dialogue column beside the portrait.
- **Darkest Dungeon:** inked, weighty frames and restraint in colour.
- **Inscryption:** real objects on a table as the interface (the chronicle board).
- **Baldur's Gate 3:** ornate framing kept thin so it never crowds the text.
- **Hades:** bold, confident title type over plain body text.
- **Dark Souls:** quiet menus that leave room for the world.
- **Crusader Kings 3:** art and heraldry that change with culture and faith.
- **Age of Empires 2:** regional UI sets shared by related cultures.
