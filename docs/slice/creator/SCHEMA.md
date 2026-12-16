# Character creator: schema (P5 `creator` lane, read by Cloud B `b-classes` and Cloud A `prod-quest`)

Status: v1, 2026-12-16. Owner: P5 (`claude/prod-creator`). Changes after v1 go in the change log at the bottom, and
B is told through `requests/prod-creator.md`. Everything here is plain JSON (strings, ints, floats, arrays,
objects): no StringName, Color or Vector in the save, no `var_to_bytes`.

## 0. Who owns what

| Piece | Owner | Files |
|---|---|---|
| Appearance option tables (ids, labels, colour ramps) and the appearance -> rig pipeline | P5 | `game/people/data/creator/appearance.json`, `game/people/creator/hero_look.gd` (`HeroLook`), `hero_builder.gd` (`HeroBuilder`) |
| Creator UI, live preview, randomise/presets, New Journey steps | P5 | `game/scenes/menu/creator/*`, small hooks in `main_menu.gd` |
| Applying the appearance to the player rig in valley, inn, hamlet, dungeon | P5 | one-line spawn hooks per scene + `HeroLook.rig_desc_for(...)` |
| Lifepath and discipline data, their effects, validation, `resolve()`, applying the effects to a session, headless tests | Cloud B | `game/people/data/creator/lifepaths.json`, `disciplines.json`, `game/people/creator/creator_rules.gd` (`CreatorRules`), `game/people/creator/tests/*` |
| Orientation quest line flavour text per `orientation_flavour` | Cloud A | its own quest data, keyed by the ids in section 4 |

P5 ships **stub** versions of `lifepaths.json`, `disciplines.json` and `creator_rules.gd` that follow this schema so
the UI works before B lands. When B's branch lands, B's files replace the stubs wholesale (P5 takes B's side in the
merge). B must keep the function signatures in section 6.

## 1. Appearance (`creator.appearance`)

```json
{
  "version": 1,
  "body": "masc",            // "masc" | "fem"   (UI: "Body")
  "build": "average",        // "lean" | "average" | "broad" | "heavy"
  "height": "average",       // "short" | "average" | "tall"
  "skin": "fair",            // SKIN id, below
  "face": {
    "eyes": "level",         // "level" | "narrow" | "wide" | "heavy" | "deep"
    "eye_colour": "brown",   // "brown" | "hazel" | "green" | "blue" | "grey" | "dark"
    "brows": "soft",         // "soft" | "thin" | "thick" | "heavy" | "arched"
    "nose": "straight",      // "straight" | "button" | "broad" | "long" | "hooked"
    "mouth": "neutral"       // "neutral" | "thin" | "full" | "wide" | "stern"
  },
  "hair": {"style": "short", "colour": "brown"},
                             // style: "cropped" | "short" | "long" | "tied" | "braid" | "topknot" | "wild" | "bald"
                             // colour: HAIR id, below
  "beard": {"style": "none", "colour": ""},
                             // style: "none" | "stubble" | "moustache" | "short" | "full" | "long" | "forked"
                             // colour: "" = same as hair, else a HAIR id
  "marks": [],               // 0..2 distinct of "scar_cheek" | "scar_brow" | "scar_lip" | "freckles" | "woad" | "kohl"
  "voice": {"id": "warm", "pitch": 0},
                             // id: "deep" | "warm" | "rough" | "clear" | "bright" | "soft"; pitch: int -2..2
  "seed": 0                  // the randomiser seed that produced it (0 = hand-made); informational only
}
```

- `SKIN` ids (8, light to deep; each a 4-shade ramp in `appearance.json`): `porcelain`, `fair`, `rose`, `olive`,
  `tan`, `bronze`, `umber`, `ebony`.
- `HAIR` ids (9): `black`, `dark_brown`, `brown`, `auburn`, `ginger`, `blond`, `ash`, `grey`, `white`.
- Heights in voxels (1 voxel = 1/16 m): short = legs 8 + torso 10, average = 9 + 11 (the reference villager),
  tall = 10 + 12. Builds change the torso's depth and shoulders inside the 13 x 8 figure grid (no stretching).
- Unknown or missing keys fall back to the defaults above (`HeroLook.normalize`). A save with an unknown id loads
  with the default for that key and is not an error.
- The appearance is cosmetic except `voice` (barks and grunts) and `body` (which pronoun the Opening and quest text
  may use: `masc` -> he, `fem` -> she; B exposes it as `derived.pronoun`).

## 2. Lifepath (`creator.lifepath`)

Four stages, picked in order. Each is one option id.

```json
{"raised": "raised.farmstead", "youth": "youth.drover", "became": "became.sellsword", "drive": "drive.debt"}
```

| stage | prompt | options (id: title) |
|---|---|---|
| `raised` | Where were you raised? | `raised.farmstead`: A farmstead at the lane's end · `raised.market_town`: Over a shop in a market town · `raised.march_fort`: In the shadow of a border fort · `raised.cloister`: Among the cloister bells |
| `youth` | What filled your youth? | `youth.drover`: Driving cattle on the old roads · `youth.poacher`: Snares in the lord's wood · `youth.apprentice`: Apprenticed at the forge · `youth.scribe`: Copying ledgers for a hedge-scholar |
| `became` | What did you become? | `became.sellsword`: A sword for hire · `became.hunter`: A hunter and tracker · `became.hedge_witch`: A hedge-witch · `became.smuggler`: A runner of untaxed goods |
| `drive` | What drove you to the road? | `drive.debt`: A debt you could not pay · `drive.kin`: A letter from kin you barely know · `drive.vow`: A vow made at a graveside · `drive.rival`: An old rival's name in the wrong mouth · `drive.heirloom`: Your grandfather's compass, stolen |

Each option in `lifepaths.json`:

```json
{
  "id": "raised.farmstead",
  "stage": "raised",
  "title": "A farmstead at the lane's end",
  "text": "Two to four sentences in the game's voice. No second-person melodrama, no modern idiom.",
  "grants_line": "Vigor, athletics, craft, a heel of bread",     // one short line the card shows
  "attributes": {"vigor": 5},                                    // deltas on the 5 attributes
  "skills": {"athletics": 10, "craft": 5},                       // deltas on the 19 skills
  "kit": ["bread"],                                              // item ids added to the pack
  "coin_cp": 10,                                                 // delta on the starting purse, copper pennies
  "opening": {}                                                  // drive stage only, below
}
```

- **Attributes** (SIM_CONTRACT row `attributes u8[5]`, this order): `might`, `grace`, `wits`, `presence`, `vigor`.
  Base 50 each; the sum of all stages' and the discipline's deltas is clamped to 20..80.
- **Skills**: the 19 ids of SIM_CONTRACT (lead decision 1), in index order, spelled as `game/people/data/backgrounds.json`
  and `test_opening.gd` spell them: `blade`, `short`, `heavy`, `polearm`, `ranged`, `unarmed`, `skill.magic.heat`,
  `skill.magic.cold`, `skill.magic.charge`, `skill.magic.water`, `skill.magic.earth`, `skill.magic.sanctity`,
  `athletics`, `stealth`, `speech`, `trade`, `craft`, `lore`, `riding`. Base 0; sums clamped to 0..40 (a start is
  never a master).
- **Coin**: the valley purse is copper pennies; the base is 120 cp (`ValleySession.join_slot` default). Sum clamped to
  0..600.
- **Opening** (only the `drive` stage carries it): picks the OPENING preset (`game/people/data/backgrounds.json`)
  and so the personal tie kind, and the spawn-picker background family the wizard joins with:

| drive | `opening.preset` | tie kind | wizard background `archetype` |
|---|---|---|---|
| `drive.debt` | `sellsword` | `debt_owed` | `market_craft` |
| `drive.kin` | `hedge_witch` | `kin` | `culture_kin` |
| `drive.vow` | `pilgrim` | `mentor` | `history_forged` |
| `drive.rival` | `smuggler` | `rival` (+ a learned secret) | `local_calling` |
| `drive.heirloom` | `nobody` | `heirloom` | `adopt_notable` when offered, else `history_forged` |

  The partner is still resolved by `JourneyStart.resolve_opening_tie` (no change there). The preset's own skills, kit
  and coin are **not** added on top: the lifepath replaces them.

## 3. Starter discipline (`creator.discipline`)

One of `blade`, `bow`, `staff`, `hybrid`. Each in `disciplines.json`:

```json
{
  "id": "blade",
  "title": "Blade and shield",
  "tagline": "Stand your ground. Turn the blow, then answer it.",
  "gives": ["Arming sword and heater shield (steel)", "Blade 15, Athletics 5", "Might +5", "A padded gambeson"],
  "attributes": {"might": 5},
  "skills": {"blade": 15, "athletics": 5},
  "kit": ["gambeson"],
  "loadout": [["arming_sword", "steel", "heater_shield"], ["rondel_dagger", "iron", ""]],
  "spells": [],
  "dress": "man_at_arms",
  "orientation_flavour": "blade"
}
```

| id | title | loadout (slot 1 first, active at start) | skills | spells | dress |
|---|---|---|---|---|---|
| `blade` | Blade and shield | arming sword + heater (steel), rondel dagger | blade 15, athletics 5 | none | `man_at_arms` |
| `bow` | The hunter's bow | recurve bow (steel), rondel dagger | ranged 15, stealth 5 | none | `ranger` |
| `staff` | The hedge-staff | spell staff (steel), rondel dagger | skill.magic.heat 10, skill.magic.water 10, lore 5 | Flame, Tide | `hedge_mage` |
| `hybrid` | Sword and spark | arming sword (steel), spell staff (iron) | blade 10, skill.magic.heat 8 | Flame | `spellblade` |

- `loadout` rows are `[archetype, material_tier, shield]` for `WeaponLoadoutController.equip_slot` (12 archetypes,
  `docs` in that file). Slots the discipline does not list are filled from the game's default set
  (`reset_default_loadout` order, skipping archetypes already placed) in `iron`, so no slot is ever empty and nothing
  downstream breaks; the discipline decides what you hold first and what is good.
- `spells` are display names of the valley spell bar entries (`Flame`, `Tide`, `Storm`); the staff and hybrid start
  with these known, the others learn them later (B: if the spell bar has no "known" notion yet, record it in
  `derived.spells` and leave the bar as is; say so in B's README).
- `dress` names the voxel clothing P5 paints on the hero (`HeroLook`): `man_at_arms` (gambeson, mail at collar and
  sleeves, madder surcoat, bare head), `ranger` (hose, hide boots, leather jerkin, moss mantle with hood back),
  `hedge_mage` (undyed robe-tunic, ochre mantle, cord belt), `spellblade` (leather jack, madder sash, mail sleeves).

## 4. Orientation flavour (`creator.orientation_flavour`)

`orientation_flavour` = the discipline id (`blade` | `bow` | `staff` | `hybrid`). Cloud A's orientation quest line
keys its per-step flavour on it (Ser Aldric's yard teaches the guard to `blade`, the butts to `bow`, the ward and the
spark to `staff`, both to `hybrid`). A also may read `creator.lifepath.drive` for one line of the arrival (why you
came) and `derived.pronoun`.

## 5. The save chunk

The New Journey session config carries `creator` (below). The valley keeps it in `ValleySession.journey.creator`,
saved in TRVL as part of `journey` (so it is written only when present; older saves load unchanged). The launcher
adds `creator` to `RealmLauncher.JOURNEY_KEYS`, so realm travel hands it to the inn, hamlet and dungeon configs as
`creator`.

```json
"creator": {
  "format": "realm-creator/1",
  "name": "Wynn Ashby",                // the character's name (1..32 chars after strip; replaces the background's)
  "appearance": { ...section 1... },
  "lifepath": { ...section 2... },
  "discipline": "blade",
  "orientation_flavour": "blade",
  "derived": {                         // CreatorRules.resolve(creator); stored so a reader never needs the rules
    "attributes": {"might": 55, "grace": 50, "wits": 50, "presence": 50, "vigor": 60},
    "skills": {"blade": 25, "athletics": 15, "craft": 5},        // only non-zero skills
    "kit": ["bread", "gambeson"],
    "coin_cp": 130,
    "loadout": [["arming_sword", "steel", "heater_shield"], ["rondel_dagger", "iron", ""],
                ["great_dane_axe", "iron", ""], ["recurve_bow", "iron", ""]],
    "spells": [],
    "opening_preset": "sellsword",
    "tie_kind": "debt_owed",
    "background_archetype": "market_craft",
    "look_phrase": "a farm-broad stranger with a notched sword",
    "pronoun": "he",
    "dress": "man_at_arms"
  },
  "digest": "9f2c4a1e7b3d5c60"        // hex of a stable hash of name+appearance+lifepath+discipline (MenuFormat.hex_digest of the canonical JSON)
}
```

- `derived` is recomputed on load when `CreatorRules` is present; if it differs, the recomputed one wins and nothing
  fails (data may have been retuned).
- **Where the effects land** (B implements, P5 calls): starting purse = `derived.coin_cp` (passed to
  `ValleySession.join_slot` as `starting_coin`); skills and attributes into the slot's progression
  (`ValleySession.progression` / `WeaponSkills` seed XP for the weapon skills; the rest where the session keeps them);
  `derived.kit` into the slot's pack; `derived.loadout` into the slot's `WeaponLoadoutController`;
  `derived.opening_preset` replaces the background-derived preset in `journey.opening`; `name` replaces
  `background.character_name` everywhere it is shown.
- Appearance: every scene that spawns the local player builds its body with
  `HeroLook.rig_desc_for(creator, slot)` (falls back to today's hero when `creator` is empty), first and third person.

## 6. API (stubbed by P5, owned by B)

`game/people/creator/creator_rules.gd`, `class_name CreatorRules`, `extends RefCounted`, all static, no RNG except
through `RealmRng` with a seed argument:

| function | returns |
|---|---|
| `data() -> Dictionary` | `{stages: [{id, prompt, options: [option...]}...], disciplines: [discipline...]}` (cached) |
| `stage_ids() -> Array[String]` | `["raised", "youth", "became", "drive"]` |
| `option(id: String) -> Dictionary` | a lifepath option or `{}` |
| `discipline(id: String) -> Dictionary` | a discipline or `{}` |
| `default_creator() -> Dictionary` | a complete valid creator chunk (first option of each stage, `blade`, default look) |
| `random_choices(seed: int) -> Dictionary` | `{lifepath, discipline}` drawn with `RealmRng` |
| `resolve(creator: Dictionary) -> Dictionary` | the `derived` block |
| `validate(creator: Dictionary) -> Array[String]` | error strings; empty = valid |
| `finalize(creator: Dictionary) -> Dictionary` | a copy with `format`, `orientation_flavour`, `derived` and `digest` filled |
| `apply_to_session(session: Object, slot: int, creator: Dictionary) -> Dictionary` | `{ok, applied: [...]}`; applies purse, skills, attributes, kit, loadout, opening preset to a booted `ValleySession` |

`game/people/creator/hero_look.gd`, `class_name HeroLook` (P5):

| function | returns |
|---|---|
| `options() -> Dictionary` | the appearance tables from `appearance.json` |
| `default_appearance() -> Dictionary`, `normalize(a) -> Dictionary`, `random_appearance(seed) -> Dictionary`, `presets() -> Array` | |
| `to_npc_look(appearance) -> NpcLook` | |
| `rig_desc(appearance, dress := "") -> Dictionary` | a RigParts description of the dressed hero |
| `rig_desc_for(creator: Dictionary, slot: int) -> Dictionary` | the body every scene spawns |

## Change log

- v1 (2026-12-16): first version.
- v1.1 (2026-12-16): magic skill ids spelled `skill.magic.<school>` (as backgrounds.json and test_opening do).
