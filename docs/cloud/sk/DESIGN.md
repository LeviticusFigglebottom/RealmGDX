# Cloud SK: skill trees (design and the contract every part follows)

The shape is Bannerlord's (attributes over skills, focus, learning by doing, a learning limit, a choice between two
perks every 25 levels); the names, words and perks are this game's own.

## 1. The shape

| Attribute (fantasy / prehistoric) | Skills (ids) |
| --- | --- |
| Might / Strength | `blade`, `heavy`, `polearm` |
| Finesse / Quickness | `short`, `ranged`, `riding` |
| Grit / Hardiness | `unarmed`, `athletics`, `smithing` |
| Wits / Cunning | `roguery`, `scouting`, `tactics`, `engineering` |
| Presence / Standing | `charm`, `leadership`, `trade` |
| Lore / Old Knowing | `medicine`, `stewardship`, `elements` (heat, cold, charge, air), `mysteries` (water, earth, rot, sanctity, mind) |

- **Levels** 0..300.
- **Learning limit** = `25 + 20 x attribute + 30 x focus` (x the `limit_scale` setting), at most 300. It is the
  mean a skill settles at: within 10 levels of it learning tapers (down to 10%), at it learning stops. The limit is
  shown on every card; reaching it is told once ("more focus or a stronger <attribute> would take it further").
- **Rate** = `(0.4 + 0.15 x attribute) x (1 + 0.25 x focus) x taper x skill_speed`, doubled below level 25 (a novice
  learns fast). Attributes start at 2 (1..10), focus at 0 (0..5). `skill_speed` is the New Journey setting
  `player.skill_rate` (0.25..4, the knob WeaponSkills already read); `limit_scale` (0.5..1.5) is `SkillBook.configure`'s.
- **Steps**: a level step costs `30 + 3 x level + 0.05 x level^2` XP (tuned by the bots, `CURVES.md`).
- **Character level** comes from all the XP earned: level n costs `1000 + 600 x (n - 1)`. Each level gives one focus
  point, every third an attribute point.
- **Perks**: every 25 levels a tier opens (10 tiers) with two perks, side a and side b. The player chooses by the
  fire (after a rest a card offers the waiting choices; "decide later" keeps them). A choice is kept until a
  teacher unpicks it (`SkillBook.unchoose`; price `40 + 30 x tier` copper and a day of practice, rules `unpick`).
- **Rule P8**: companions and notables get `SkillBook.npc_tree(archetype, level_hint, person_id)` (pure function,
  no state) and `npc_fx(tree, key, scope)`.

All rules are data: `data/progression/skill_trees/rules.json` (curves, archetypes, attributes, shared keys) and one
file per skill `data/progression/skill_trees/<skill>.json`. Words: `data/themes/<theme>/progression/skill_trees/`
(`rules.json` for attributes and lines; `<skill>.json` for the skill and its perks). Mods override any file through
DataPacks. Engine: `game/progression/skill_book.gd` (`SkillBook`, GameSession subsystem `skill_book`, PLYR per slot).

## 2. A skill file

```json
{
  "schema": "realm-skill-tree/1",
  "skill": {"kind": "weapon|body|craft|social|mind|magic"},
  "sources": {
    "<source id>": {"skill": "<this skill>", "xp": 12, "max_per_use": 200, "hook": "game/scenes/valley/sk/hooks/sk_hooks_<attr>.gd", "doc": "what the player does"}
  },
  "effect_keys": {
    "<skill>.<what>": {"op": "mul|add", "min": 0.7, "max": 1.0, "min_step": 0.1, "scopes": ["self", "band"],
                       "consumer": "game/path/that/reads_it.gd", "token": "<text the consumer contains; default the key>",
                       "doc": "what the number changes in play"}
  },
  "perks": [
    {"id": "<skill>_<tier><a|b>", "tier": 1, "side": "a", "kind": "act|number", "legacy": "<optional WeaponSkills perk id>",
     "effects": [{"key": "<skill>.<what>", "value": 0.85, "scope": "self"}]}
  ]
}
```

Theme words, `data/themes/fantasy/progression/skill_trees/<skill>.json`:
`{"skill": {"name", "doc", "work"}, "perks": {"<id>": {"name", "doc"}}}` (`work` is how a toast names the practice:
"blade work", "haggling"). The prehistoric theme names every skill (and may rename perks).

## 3. Rules every perk keeps (checked by `tools/skill_trees/skill_trees_lint.py`, planted faults in its tests)

1. **Wired**: every effect key names the file that reads it (`consumer`, `token`), and the consumer exists. The key
   is read where it acts in play with `SkillBook.fx(slot, key, scope)` (through `SkillBook.of(session)`), never in a
   side table nobody reads.
2. **Bounded**: every key has `min`/`max`; `fx` clamps to them whatever perks stack.
3. **Worth choosing**: no token bonus (`min_step`, default 10%); the two perks of a tier carry different keys (a
   different way to play, not the same thing bigger). Prefer verbs and changed rules over percentages.
4. **Learned by doing**: every skill has at least one source, and the hook file names it.
5. **Personal and leader's versions**: scope `self` (you), `party` (companions with you), `band` (your war band),
   `town` (a town you hold or a house you own). Use them where they make sense.
6. **An act by level 50**: a perk that lets him do something new is `kind: "act"`; it carries a key whose registry entry
   has `act`: the input action it is done by, or `card:<where>`. Every skill has one by tier 2 (`ACTS.md`; lint ST13).
7. **Tested with a planted fault**: each part's headless test proves, per key, that choosing the perk changes the
   live number at the consumer and that choosing the other side (the planted fault) does not.

## 4. Where the valley teaches (sources) and where perks act (consumers)

Each attribute has one hook module, `game/scenes/valley/sk/hooks/sk_hooks_<attribute>.gd` (extends `SkHooks`):
`on_command(op, fn)` for applied ValleySurfaces ops, `on_sim(op, fn)` for SIM commands after they ran, signals
connected in `_on_bind` (and dropped in `_on_unbind`), `tick(lv, dt)` for polling. The weapon skills learn from
`WeaponSkills.use_recorded` (the bridge, `weapon_hit:<family>` sources) so the anti-cheese rules hold.

See `docs/cloud/sk/REACH.md` for each skill's path from New Journey, its sources and its consumers.

## 5. Old saves and starts

A slot is seeded once (`ValleySkillBookLife.seed_start`): creator attributes (20..80 -> 1..4) and skills (0..40,
mapped: stealth -> roguery, speech -> charm, craft -> smithing, lore -> stewardship, magic schools -> elements or
mysteries), the WeaponSkills family levels (same number) and ItemLedger smithing; one focus point in each of the
three strongest skills; a weapon perk an older save already had is kept as that tier's choice.

WeaponSkills keeps computing a hit's XP (anti-cheese) and the felt numbers; with the tree bound, its 24 older perks
count only when the tree chose the perk carrying them (`legacy`, `WeaponSkills.perk_gate`), and the tree's weapon
keys fold into the felt numbers under `FELT_CAPS` (`ValleySkillBookLife.weapon_felt`).
