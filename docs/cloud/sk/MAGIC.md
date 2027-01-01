# Magic in the walked valley (cloud SK, milestone B4)

One page. Read with `docs/MAGIC.md` (the full design) and `docs/VISION.md` sections 2 and 2.1. Base:
`cloud-z-step34` 42ccc890 (Z's candidate) + `cloud-sk-all` d187dcf9.

**State, 2026-12-22 22:05 UTC:** all four parts are built and merged on `claude/cloud-sk-magic-all`. The two tables below are what was
found at the start. What is reachable now, what is proved and the photo lists: `docs/cloud/sk/reach/magic_core.md`, `magic_bodies.md`,
`magic_law.md`, `magic_foes.md`.

## What existed at the start

| Thing | Where | A player meets it? |
| --- | --- | --- |
| Flame, Tide, Storm as touch and bolt; a cottage burns and the deed is his | `valley_spell_caster.gd` `SPELLS`, `cast`; `living_valley.gd` `action_cast_spell` | yes: staff, Tab, G |
| 7 schools x 7 forms, runes, wards, backlash, surges, books, saves | `valley_m9_spell_bridge.gd`, `m9_spell_composer.gd` | no |
| Casting a made spell | `living_valley.gd` `action_cast_composed` | no: nothing calls it but a photo tool |
| The composer's page: choose, inscribe, ready | `spell_composer_model.gd`, `ledger_specs.gd` `_spells` | the page opens; inscribing gives nothing castable, teaches nothing and costs nothing |
| A ward turning a blow | `valley_spell_caster.gd` `evaluate_ward` | no: nobody calls it |
| The law on casting | `_is_cast_illegal`, `data/magic/legality.json`, `data/cultures/*.json` `magic_law` | no: judged only on a building's matter, and the culture's law is not read |
| Practice and perks | `elements`, `mysteries` in the skill trees | yes |
| Foes that cast | `data/magic/npc_casters.json` (data only) | no |

## What was missing

1. No key brings a made spell to the hand. 2. A made spell cast anywhere but on a cottage's matter does nothing, and
never touches a foe. 3. Everything is known from the start and free. 4. Rot and Sanctity are paint. 5. Nobody minds.
6. Nobody casts back.

## The design: few spells that feel different

**Know, write, carry, cast.** A spell is a school in a shape. Every staff-bearer knows three schools (heat, water,
charge) and two shapes (touch, bolt). The rest is learned in these places, each reached on foot, with coin, time and
some practice in Elements or Mysteries (the skill trees; there is no second skill system):

| Place | Teaches | Price |
| --- | --- | --- |
| the writing table by the wise-woman's bench | a plain staff (the default start has none); the shapes fan, wall, sigil, line, mantle; here spells are written | coin, an hour |
| a person: Matron Edyth Barrow (after her Sister Odile Vane), met in talk | cold; earth to one she thinks well of | coin by her regard, or a favour; an hour |
| a tome: a stall now and then, a deep chest, a barrow's grave goods, a story's pay | earth, sigil, mantle, at less practice than the table asks | the book's price or the finding; hours |
| the wayside shrine (88, -16), on its own card (cloud Y) | sanctity | an offering and a two-hour vigil |
| the alley behind the Flagon, after dark | rot | coin, and it is banned |

A written spell goes into a book of six (ink: a few coppers, half an hour). Tab brings it to the hand after the known
ones, the HUD names it, the cast key casts it, in both views. Data: `data/magic/walked.json`; words in the theme.

**What each school does to a body** (`SpellField`; MatterSim still does buildings):

| School | Only it can | Price |
| --- | --- | --- |
| heat | burns on after the hit; wet bodies do not burn | burns what stands near |
| cold | slows; a wet body is frozen fast for a moment | little hurt |
| charge | leaps to the next body, further through the wet | leaps to friends too |
| water | soaks (sets up cold and charge), puts out fire, shoves | hardly hurts |
| earth | throws off balance; its wall is real and stops arrows and feet | slow, dear |
| **rot** | eats armour for the rest of the fight and weakens the arm | takes a bite of the caster's own health; hated |
| **sanctity** | the dead fear it and do not rise again; mends the living | Will does not come back for a while; does not answer a hand that used rot today |

**Shapes**: touch (hard, close), bolt (one, far), fan (several, close), line (along the ground), sigil (a trap that
waits), wall (stands, stops, turns blows), mantle (about the caster, a few seconds).

**Law** (`MagicLaw`, with X's `ValleyLaw`): the settlement's culture decides per school: free, licensed, feared or
banned. It counts only inside the town and only when somebody sees it. The training yard is open ground for practice,
and a spell at a foe who is on you is defence. The first unlicensed cast earns a warning, the next a charge; a licence
is bought at the assize. Rot in sight of anyone is a crime at once. Fires, wounds and thefts stay the deeds they were.

**Foes by the same rules** (`FoeCaster`): a hedge-caster among the outlaws, and one boss with DB. A spell is shown for
at least a second (stance, light, sound), flies slowly enough to step aside, can be blocked at a cost, is turned by a
ward, and a hit during the wind-up breaks it. A foe pays Will too and runs dry.

**Not every man who can, will** (spec G121, `FoeCaster.of_band`). Each man of a band has eight traits of his own; the realm has a law
for each school. `npc_casters.json`'s willingness, reckoned by `M9CasterLawMorph`, says for each of his spells whether he throws it
unprovoked, holds it back until he is hurt (he warns: one line), or refuses it (he says so and comes with the staff). The willing
is likelier the one who bears the staff, and likelier has the pair he dares. In a licensed realm (Belorgard) about a quarter cast first,
half hold back, a quarter refuse; where magic is feared most refuse, where it is banned all do. `magic.npc_casters` "anyone": all cast.

**Past his Will** (spec G118, `Overcast`). A spell he has too little Will for still answers, down to half his pool in debt; every
point over takes a quarter of a point of health (3 at least, never his last) and the school turns on him for a moment. The screen says so.
`magic.backlash` scales it, Elements' `backlash_mult` softens it.

**Tide, then Storm** (spec G110). A Tide bolt soaks whoever stands within 3 m of the one it strikes; Storm runs from soaked body to soaked
body (5 m at most between two, four after the first). Rain alone still gives one long leap.

**A spell bound to a blade** (`SpellBinding`, spec P27 and A113). At the writing table, from level 15, a written Touch is
bound to the weapon in the hand: iron, herbs, two hours, and 16 of his Will kept back while a blow is left in it. Twelve
blows, each laying the school's touch on the body struck through `SpellField.blow`, then it is filled again for herbs. Two
bindings a hand, one a weapon. A blade answers only the hand that holds its seal. Storm cannot be bound. Rot bites the hand
(half a Touch's bite) with each blow, Sanctity is only for the dead. A feared or banned school on a drawn blade is `MagicLaw`'s, once a day.
A bow, a thrown weapon and a staff take none. What it is worth: `test_sk_magic_binding_balance`.

**The places of magic outside** (`game/magic/place_magic.gd`, `data/magic/places.json`; the other kinds are the old rites', `MAGIC_PLACES.md`):

| Place | What he does | What he wins | Price | What stays |
| --- | --- | --- | --- | --- |
| the hanging tree, by night | cuts the hanged man down and beats the two or three who hanged him | the next blow that would fell him leaves him a third of his health; once, then the debt is paid | the fight; beaten or gone from there, it is as it was | the tree stands empty |
| the sacrificial altar | bleeds into the bowl | each foe who falls to him gives him 14 Will | a sixth of his health is gone and Sanctity is shut, until a two-hour vigil at any shrine | the altar was bled on (`bled`) |
| the same | breaks it, an hour | the next day a knotted cloth with 30 copper lies there; if his own blood was in this bowl, he is free of it | nobody bleeds here again | broken, for good (`broken`) |
| the witch's hut | gives her one school or shape he was taught | any other, at no practice and no coin | what he gave is forgotten, and the written spells that need it; an hour; seven days between two trades | her jar |

**What a spell leaves in the country** (`game/magic/spell_traces.gd`, `reach/magic_traces.md`): Flame burns the grass off for days, Frost makes a ford, Flame on a hilltop is a watch-fire seen from the
roads. People come by, and speak of it.

A body may show what was done: `PoiBody.marked(spec, "cut" | "bled" | "broken")`.

## Contracts between the parts

- `SpellCraft.of(session)`: PLYR subsystem `spell_craft`. `knows(slot, "schools"|"forms", id)`, `check(slot, kind, id)`,
  `learn(...)`, `write(slot, school, form, mods)`, `forget(slot, i)`, `licensed(slot)`, `note_rot(slot)`,
  `rot_today(slot)`. The bridge asks it before anything enters the book (`ValleyM9SpellBridge.book_gate`).
- `SpellField.of(lv)`: `strike(slot, recipe, from, to)` for a player's cast; `statuses`; `ward_turns(point, school, damage, from)`
  -> {final, turned, ward} for anything that would hurt a body behind a ward. Free runes and wards live in the bridge with site id `"world"`.
- `MagicLaw.on_cast(lv, slot, recipe, pos, hit)`: called once for every spell that leaves a player's hand.
- `FoeCaster`: wind-up, bolt and Will of a foe; its bolt lands through `RigActor.receive_hit` after `ward_turns`.

## Order of work (branch `claude/cloud-sk-magic-<part>`)

1. **core**: learn, write, carry, cast, from New Journey by keys; save and load.
2. **bodies**: `SpellField`, the seven schools on foes, rot and sanctity, free runes and wards.
3. **law**: `MagicLaw`, licence, warning, charge, what people say.
4. **foes**: `FoeCaster`, the hedge-caster on the road, a boss (DB's rules).
5. All on `claude/cloud-sk-magic-all`, with a planted fault each and the PC's photo list.
