# REALM combat design (`COMBAT.md`)

*Status: v1 draft, 2026-12-10. Implements GAME_PLAN §4.6 (combat and fighting styles) under owner decisions 2 (both cameras), 3 (whimsical visuals, dark places, `content.gore`), 5 (no permadeath by default; defeat becomes a situation) and 6 (`combat.style` = `simple` | `directional`). The data lives in `data/combat/` (core: tags, role tokens, numbers) and `data/themes/fantasy/combat/` (nouns, names, barks). The rig spike (`docs/RIG.md`, `spikes/rig/`) is the starting point: its FSM, timings, damage numbers and zone multipliers are kept, so this design extends the spike rather than replacing it.*

---

## 0. What combat is for

Combat should be close and physical. The environment kills as often as the blade, and opponents fight like who they are (GAME_PLAN §4.6). Four rules follow from the pillars:

| Pillar | What it means for combat |
|---|---|
| **P1** physics → deed → world | Every weapon has a physics verb: cut the rope, chop the door, shatter the ice, pin the cloak, light the arrow, shove them into the fire. Every combat op stamps the actor's MatterSim blame slot, so the burned granary is your arson and the man you shoved off the bridge is your kill. |
| **P3** every number is visible | Each pool, state and modifier has a tell in both cameras (`feedback.json → ledger`). Stance is readable at 20 m, stamina shows as panting and a drooping weapon tip, armour condition shows as dents and rust, and lasting wounds stay on the body. |
| **P4** nobody is the same | NPC behaviour comes from the 8 traits and the quirk effect tags. A Timid, Fickle guard and a Bold, Hot one using the same spear are different fights. |
| **P5** personal scale | Up to about 20 per side, 3 shouted orders, and a few attackers at a time with the rest in a ring. There is no tactical map. |

Variety comes from **families × materials × personalities × places**, not from stat depth. A fight in a burning hall, a frozen river or a flooded crypt plays differently because MatterSim changes what armour and weapons do there.

## 1. Files

| File | Content |
|---|---|
| `data/combat/_index.json` | manifest, units, core-token requests, RNG summary |
| `families.json` | the 8 families: verbs, physics, how the player perceives them, counters |
| `movesets.json` | per-family attacks (timings, multipliers, chains, specials), heavy modifiers, shove, dodge |
| `weapons.json` | 31 melee bases (incl. fists and gauntlet), 4 ranged, 6 thrown, 8 ammo types; quality and durability states |
| `shields.json` | 6 shields, including a barrel lid and a whole door |
| `improvised.json` | 23 grabbable kit pieces: chairs, bottles, pans, torches, lanterns, a fish |
| `stances.json` | Guard / Flow / Press and the 24 family × stance styles |
| `input_modes.json` | `simple` / `directional` mappings, direction bias, NPC reading, assist |
| `vitals.json` | health, stamina, poise, guard, parry, load, the damage types and the damage formula |
| `hit_zones.json` | 4 zones with one side-effect each; the 16 lasting-wound bits |
| `gear_materials.json` | 13 gear material classes with MatterSim props; treatments, states and the 10 physics rules |
| `armour_pieces.json` | 8 constructions, 27 pieces over 7 slots and 4 layers, example kits |
| `destruction.json` | voxel damage formula, per-type × class table, staged targets, environmental kills |
| `personalities.json` | 26 trait-driven behaviour parameters, 15 quirk hooks, 12 archetypes |
| `group_fights.json` | roles, formations, orders, morale and rout, friendly fire, scale |
| `defeat.json` | downed vs dead, yield, sparing, victor-kind outcome tables, outcome scenes, wounds, brawls, duels |
| `gore.json` | 14 combat events × `off` / `low` / `full` |
| `feedback.json` | hit-stop, shake, knockback, sound pairs, and the P3 ledger |
| `perks.json` | 32 perks (8 × 25/50/75/100), each one a new verb |
| `loadouts.json` | who carries what: role × wealth × arms level × culture/biome × traits |
| `data/themes/fantasy/combat/*.json` | nouns and cultural variants (`weapons`, `armour`), style/perk/archetype names (`styles`), bark grammar and defeat narration (`barks`), wound names (`wounds`) |

Schema tags: core files use `realm-combat/1` and theme files use `realm-theme-combat/1`. Every file parses with `python -I`.

**Theme boundary.** Core files use role tokens (`wpn.blade.arming`, `gear.ferrous`, `con.mail`, `arm.great_helm`, `kit.chair`). Their English is a mnemonic in the same way `farmer` is a role in SIM_CONTRACT §14.2. Materials are named by physics class (`ferrous`, `alloy_soft`, `noble`), not as "iron, bronze, silver". The theme pack supplies "sabre", "shamshir" and "byrnie". Doc strings in core files use English for readability, and no code keys on them.

## 2. Weapon families (8)

| Family | Token | Pitch | Signature verbs | Physics tie-in |
|---|---|---|---|---|
| Blades | `blade` | fast chains, parry/riposte, the all-rounder | chain cuts, parry, riposte, cut free | cuts rope/cloth/vines/webs; dropped lanterns light fires; notches on stone |
| Short | `short` | quiet, close, final | backstab ×3, finish, slip inside reach, pickpocket | silent kills, cuts bonds, pries locks |
| Heavy (axes, picks) | `heavy` | committed swings that stagger and break guards | hyper-armour, guard break, hook shields, fell | doors, crates, timber walls, trees fall as bodies, shields split |
| Blunt | `blunt` **(new token)** | crush through plate, knock out, take prisoners | dent, knock out (never kills outright), daze, shatter | shatters ice, glass, bone armour; ground slam; dents |
| Polearms | `polearm` | reach and control | reach, brace (×2.5 vs charges; live: `game/combat/brace.gd`, `data/combat/brace.json`), hook-trip, sweep 3 | holds doorways and bridges; pokes down lanterns and hives |
| Bows / crossbows / slings | `ranged` | aim, arc, light, pin | draw, ballistic arcs with wind, light arrows at any flame, pin cloth to wood | fire arrows ignite fuel; arrows stick and stay; sling stones break glass |
| Thrown | `thrown` **(new token)** | throw anything, including liquids | flick, overhand, lob, entangle | flasks paint oil, water, acid or holy water; thrown lanterns start fires; rocks are free |
| Unarmed and shields | `unarmed` | the environment is the weapon | shove, bash, grapple (throw, choke out, human shield, disarm), kick | into fire, water, lava, off ledges; kick doors; shields catch arrows and burn |

**Token change requested.** SIM_CONTRACT §14.2 lists six families. Append `blunt` and `thrown` (the list is append-only). Maces and mauls move from `heavy` to `blunt`, and throwing moves from `ranged` to `thrown`. This also changes the §4.9 skill count from 6 to 8 weapon skills (~20 skills in total). If the lead wants to keep 18, the fallback is that `thrown` uses the `ranged` skill and `blunt` uses the `heavy` skill, with the families and verbs unchanged.

## 3. Action FSM and movesets

There is one FSM for every actor (already built in the spike): `idle → windup → active → recover`, plus block, dodge, shove, hitstun, stagger and dead. Cancels into block or dodge are allowed only during windup. `movesets.json` gives each family four light attacks keyed by direction (`right`, `left`, `overhead`, `thrust`) with windup, active and recover times, damage multiplier, the weapon profile used (`swing` / `thrust` / `bash`), stamina, poise, reach, arc and maximum targets.

- **Heavy = held light** (rig spike): hold for more than 0.22 s, then windup ×1.8, active ×1.15, recover ×1.35, damage ×1.75, stamina ×2.2, poise ×2.2, plus stagger-on-hit. Heavy and blunt heavies break guards and have hyper-armour (×1.5 / ×1.4 poise during active frames).
- Timings are for the family's reference weapon. A weapon's `speed` divides them. Blade timings (0.20 / 0.14 / 0.24) and heavy timings (0.32 / 0.18 / 0.40) are the spike's clip numbers.
- Every actor can shove (2 crush, 3.4 m/s knockback) and dodge (18 stamina; how long it protects and how far it goes is the weapon's, `profiles.json`).
- **The view is a matter of taste, never of advantage.** Parry window, guard (its price, what it lets through, 120 degrees) and the protected frames and price of a dodge are the weapon's and the same in first and third person; they stand in `profiles.json` under `tp` alone. First person keeps its own step (length, break-off, cooldown) and pace of blows. Foes parry by the same table (`RigActor.parry_sec`).
- **Specials** carry the family verbs: riposte, half-sword, backstab, finish, throat hold, hook, chop, ground slam, brace, hook-trip, butt-shove, light arrow, volley, quick draw, grapple (throw / choke / human shield / disarm / bucket on the head), shield bash.

**Weapons** (`weapons.json`). Each base has hands, mass, reach, speed, a `swing` and `thrust` damage profile per type, armour penetration `ap`, poise and stamina multipliers, `block_eff`, a parry multiplier, durability, `voxel_power`, allowed head materials, tags (`tool`, `concealable`, `hooked`, `improvised_ok`, `nonlethal_pref`…) and a relative value. Examples of the range:

- the **arming sword** is the reference (cut 18, as in the spike);
- the **rapier** has the best parry and finds mail gaps, but breaks if it blocks a heavy;
- the **war pick** has ap 0.5 against plate and also digs;
- the **flail** wraps around shields: 30–50 % of the damage gets past a block, and 3 % of swings are a comic self-bonk;
- the **staff** is also a spell focus;
- the **pitchfork** pins people against walls;
- the **chopper** (machete) clears jungle three times faster.

Quality (crude/common/fine/masterwork) and durability states (sound → worn → damaged → broken) are visible: notches, chips, and a snapped blade that becomes an improvised weapon.

**Improvised weapons** (`improvised.json`) make tavern brawls a showcase:

- a chair breaks into chair legs;
- a bottle breaks into a broken bottle, and drawing that escalates the brawl into an assault;
- a lantern thrown becomes an oil fire;
- a pan goes "bong" and always dazes;
- a broken-off door becomes a tower shield;
- a fish does 1 damage and insults Hot targets into escalating.

## 4. `combat.style`: simple and directional

| | `simple` (default) | `directional` |
|---|---|---|
| Attack | tap = next light in the family chain; hold = family heavy; E = thrust | the mouse direction in the 0.15 s before the click picks right / left / overhead / thrust; hold = heavy in that direction |
| Block | omnidirectional, stamina ×1.25, no chip | must match the incoming direction; ×1.0; no chip; a mismatch is a clean hit |
| Parry | block inside the weapon's parry window (`profiles.json`, x stance) | the same, but the direction must match; perk `blade_100` adds the M&B **chamber** |
| Feint | windup-cancel into block | change direction during windup, or RMB-cancel (+6 stamina) |
| Damage by direction | the chain order sets it | per-family `direction_bias` (overhead chops hit harder, axe thrusts are haft jabs) |
| NPC blocking | any block works | NPCs pick a block direction after a **read delay** (0.38 − 0.20·skill − 0.06·Calm + 0.08·Hot s); if your windup is faster, they guess |

`combat.directional_assist` (0..1) blends in automatic block-matching (×1.15 cost) and attack snapping. `arcade` stays reserved. Families, stances, timings and damage are identical in both modes, so only the input layer changes (owner decision 6). Both cameras are first-class: first person uses the spike's low-right viewmodel and the great helm's **vision slit**; third person is where postures read best.

## 5. Stances and fighting styles

Fighting style = **stance × family × perk** (GAME_PLAN §4.6). Switching takes 0.3 s and is visible on the rig.

| Stance | Damage | Speed | Attack stamina | Block stamina | Regen | Parry window | Poise | Move | Follow-up |
|---|---|---|---|---|---|---|---|---|---|
| **Guard** | ×0.9 | ×0.95 | ×1.0 | ×0.8 | ×1.2 | 0.18 s | ×1.25 | ×0.9 | after a block, next windup ×0.6 |
| **Flow** | ×0.95 | ×1.1 | ×0.85 | ×1.0 | ×1.0 | 0.12 s | ×0.9 | ×1.05 | chains survive a dodge; dodges cost ×0.7 |
| **Press** | ×1.15 | ×1.0 | ×1.0 | ×1.3 | ×0.85 | 0.08 s | ×1.1 | ×1.1 forward | hits push the target back 0.3 m and you step in |

Each family adds one signature per stance, which gives **24 named styles** (theme names in `styles.json`), for example:

- **the Iron Gate** (blade/guard): long riposte window;
- **the Eel** (short/flow): dodge through a swing and end up behind the attacker;
- **the Red Swing** (heavy/press): damage grows as you are hurt, but you cannot block;
- **the Bell-Ringer** (blunt/press): every third hit dazes;
- **the Hedgehog** (polearm/guard): automatic brace;
- **the Hail** (ranged/press): half-draw rapid fire;
- **the Juggler** (thrown/flow): two flicks per windup;
- **the Shieldwall** (unarmed/guard): adjacent shields share blocks.

Style names double as dialogue topics: "old Marta teaches the Heron".

## 6. Stamina, poise, guard break and damage

All of this is in `vitals.json`.

- **Health**: 100 hp for an unarmoured adult at Vigor 50, from 70 to 130 by Vigor. Person.health (Lvl) maps to this pool on Bubble entry and back on exit.
  - **Bleed**: a cut of ≥ 10 on a zone with coverage < 0.5 gives 1 hp/s for 6 s, stacking ×3. It is shown by a hand clutched to the wound at every gore level.
  - **Bandage**: 2 s, +10 % hp, up to a 70 % cap.
- **Stamina**: 100; regenerates 24/s after a 0.6 s pause, scaled by stance, load, wounds and climate.
  - At 0 the actor is **winded** for 1.2 s: no attacks, and the next hit on their block is a guard break.
  - NPC tell: panting, and the weapon tip drops.
- **Poise**: 30 + 0.4 × body mass + armour poise (mass × construction poise/kg).
  - A landed hit interrupts a windup unless the attacker is hyper-armoured.
  - At 0 the actor **staggers** for 0.6 s. One hit worth more than 60 % of max poise, or a knockdown-flagged hit on a staggered actor, causes a **knockdown** of 1.4 s.
- **Guard**:
  - A block costs `blocked × 0.9 × shield stability × stance × mode`, and `(1 − block_eff)` of the damage passes.
  - A **guard break** happens when the cost exceeds the stamina left, when a guard-break heavy hits a weapon block, or when a heavy-family attack hits a shield (double cost). It leaves a 0.9 s opening with the arm flung wide.
- **Parry**: the window is stance window × weapon parry × skill × Wits. A parry recoils the attacker for 0.45 s, costs nothing, and opens a 0.6 s riposte at ×1.5.
- **Load**: armour mass / (20 + 0.3·Might) slows movement, the dodge, stamina regen and climbing.

**Damage types:**

| Class | Types | Notes |
|---|---|---|
| physical | cut, pierce, crush | cut makes bleeds; pierce leaves stuck projectiles; crush dazes, dents and knocks out |
| matter | heat, cold, charge, rot, sanctity | the MatterSim substance tokens. Heat ignites gear, cold chills, charge stuns and chains, rot corrodes, sanctity harms only the undead and the cursed |

**Formula:**

```
raw   = weapon[profile][type] × material × quality × attack × heavy × stance × direction × chain × Might × skill × perks
armour per type: r = 1 − Π over pieces on the zone (1 − construction.reduce × material.armour_mult × coverage × condition)
dmg   = Σ raw × zone × (1 − r × (1 − ap)) × difficulty × variance(0.92–1.08, combat.local)
difficulty v: damage to the player × v; damage by the player × 1/√v
```

*Worked example.* An arming-sword cut on mail over a gambeson does 5.4. The same cut on a farmer does 18. A mace on the same mail does 14.5. The player sees why: the sword sparks and the mace thuds.

## 7. Hit zones and lasting wounds

The zones keep the spike's multipliers and contact-point picking. Each zone adds **one readable side-effect**:

| Zone | Multiplier | Side-effect |
|---|---|---|
| head | ×1.5 | **daze** (crush or heavy) and **hat_fly**: hats, hoods and caps tumble off as props at every gore level. Great helms never fly. |
| torso | ×1.0 | **winded** (crush heavy: −25 stamina); back hits ×1.25 |
| arms | ×0.7 | **disarm** (12 % at ≥ 15 damage: the weapon spins away); shield arm numbs |
| legs | ×0.75 | **limp** (≥ 12 damage: move ×0.8 for 4 s); a crush heavy or hook-trip sweeps the target |

**Lasting wounds** fill the 16 bits of `Person.wounds`:

- **Bits 0–13:** face scar, lost eye, broken nose, torn ear, lost fingers, broken arm, lame leg, broken ribs, concussion, burn scars, frostbite, chest scar, lost teeth, shaky hands.
- **Bit 14, brand:** reserved for justice, not combat.
- **Bit 15, lost hand:** only at `combat.wounds = harsh`. A hook prosthetic becomes a short weapon.

Every wound bumps `look_rev`, so it shows on the body. Most also change one verb:

- a lost eye adds a first-person vignette on one side;
- lost teeth add a whistle tag to the dialogue grammar;
- a lame leg removes sprint-jumping.

Wounds come from the defeat roll (sim) or from a downing blow with overkill ≥ 25 (a Wound deed with the bit in its payload).

## 8. Armour as MatterSim material

GAME_PLAN §4.6 says "one material table serves both the world and gear". `gear_materials.json` gives each of 13 classes `matter_props` using `MatterSim.define_material` field names. The ferrous class reuses the harness's iron exactly: electric 1.0, conductivity 8, corrodes to rust, resist 0.2. Each class also has combat columns: weapon damage and durability multipliers, armour multiplier, mass, value and noise. These props are a **proposal to the materials registry** (`data/themes/fantasy/materials/`, owned by another agent). Where that registry defines a class, its values win.

Gear is not made of voxel cells. Every 0.25 s the Bubble probes the cells within 0.5 m of the wearer and applies ten rules:

| Rule | Mechanic | What the player sees |
|---|---|---|
| charge | metal or soaked armour multiplies Storm damage by up to ×1.8, and arcs jump between metal wearers within 1.5 m | lightning racing across a shield wall |
| heat | metal armour heats toward nearby fire; damage = (T − 60)/15 per s; soak boils off first | knights cooking in a burning hall; wet cloaks steaming |
| ignite | fibre, fur and hide pieces catch fire when dry; put it out by rolling, water or dropping the cloak | burning cloaks flung off, people running for the well |
| soak | porosity fills in rain or water; soaked gear adds weight and cannot burn | heavier swimmers in leather |
| corrosion | oozes, acid and Rot add corrosion steps (−10 % reduction each) | rust blooming after an ooze fight |
| sanctity | blessed or silver gear repels the undead; cursed bone makes them ignore you | skeletons ignoring the cultist, whom the priest hates on sight |
| cold | metal below −10 °C slows stamina regen without a fur or padded layer underneath | northerners wearing furs over mail |
| hot climate | plate or padding above 30 °C slows regen | desert guards in light scale |
| swim | more than 15 kg of metal sinks you; the fen's `sinking_ground` quirk reads total armour mass | knights refusing to ford |
| brittle | bone, chitin and glass can shatter under heavy crush | bone armour bursting into fragments |

**Treatments:** blessed, oiled (rust-proof but burns), waxed, tarred, cursed. **States:** soaked, burning, hot, frozen, corroded, dented. Each has a shade or effect you can see.

**Constructions:**

| Construction | cut | pierce | crush | Note |
|---|---|---|---|---|
| padded | 0.30 | 0.25 | 0.30 | the best crush absorber per kg |
| mail | 0.70 | 0.35 | 0.15 | crush passing it ×1.3 without padding underneath |
| plate | 0.80 | 0.60 | 0.35 | dents |

The other constructions are leather, hardened, lamellar, scale and brigandine. There are 27 pieces over head, torso, arms, hands, legs, feet and cloak, in the layers under, mid, over and cloak. Notable pieces:

- **great helm**: FOV ×0.55, drawn as a vision slit in first person, hearing −50 %;
- **cloak**: can be pinned, grabbed, burned or dropped;
- **tabard**: shows heraldry readable at 30 m, and works as a disguise if you wear the enemy's.

## 9. Voxel destruction

Integrity loss per hit = `voxel_power × attack.dmg × vs[type][class] × 40 / max(hardness, 0.05)`. This is the same shape as MatterSim's corrosion damage. Cells touched per hit are capped (cut 6, chop 9, crush 12, thrust 2, slam 32). `combat.destruction`:

- **off**: only projectiles stick;
- **light**: rope, cloth, vegetation, doors, crates, barrels, furniture, shields;
- **full** (default): adds timber walls, thin stone (≤ 4 voxels), ice, glass and felling trees.

Never: thick or structural masonry, collapse, or digging without tools.

Targets break in visible stages:

| Target | Stages | Consequence |
|---|---|---|
| door | intact → cracked → splintered → unhinged | an unhinged door can be lifted as a shield |
| crate | intact → broken | spills its contents, including MatterSim powders |
| barrel | intact → holed → staved | **leaks its liquid**: an oil barrel plus a torch is P1 in one shot |
| rope | intact → cut | hanging lanterns, signs and bridges fall |
| tree | intact → notched → felled | the trunk falls as a body: it bridges a stream or crushes whoever is under it |
| ice | intact → cracked → shattered | people fall into the river |

**Environmental kills:** a shove, throw or knockback into a hazard (ledge, fire, lava, deep water in armour, spikes, a falling trunk, a trampling rout) attributes the death to the shover for 5 s. Attribution uses the DamageShare and Direct rules (SIM_CONTRACT §10.2), and the actor's blame slot is stamped on every op (§10.3). Vandalism, Trespass and BuildingDamaged follow §10.4.

## 10. NPC combat personalities

`personalities.json` defines 26 parameters, each a base plus trait terms. Traits are t/100, with `x+` meaning max(x, 0) and `x−` meaning max(−x, 0). Examples:

| Parameter | Formula | Effect |
|---|---|---|
| stance weights | Guard 1 + 1.5·Timid + 0.8·Calm + 0.5·Loyal; Press 1 + 1.5·Bold + 1.0·Hot + 0.5·Ambitious; Flow 1 + 1.0·Calm + 0.8·Deceitful + 0.6·skill | which stance they fight in (live: `game/ai/foe_temper.gd`, `data/ai/foe_tempers.json`) |
| `flee_hp` | 0.15 + 0.30·Timid − 0.10·Loyal + 0.10·Greedy | the health fraction at which they run |
| `mercy` | 0.5 + 0.45·Kind − 0.15·Hot (× requested `combat.npc_mercy`) | whether they spare a downed or yielded foe |
| `execute` | 0.45·Cruel + 0.2·Hot | whether they finish the downed |
| `dirty_tricks` | 0.4·Deceitful + 0.3·Cruel | sand in the eyes, kicking the downed, stabbing during a parley |
| `false_yield` | 0.25·Deceitful + 0.1·Cruel | yields, then attacks; a Lie deed if witnessed |
| `distracted_by_coin` | 0.8·Greedy − 0.2·Loyal | **toss a purse** and the greedy break off for 2 s |
| targeting | `glory_target` (Ambitious), `prey_target` (Cruel), `rich_target` (Greedy), `zeal_target` (Pious) | who they go for |
| `defect` | 0.3·Fickle + 0.1·Greedy | changes sides when morale < 25 and opinion of the other leader > 300 |
| `escalate` | 0.4·Hot + 0.1·Cruel | draws a knife in a brawl |
| `talk_down` | 0.2 + 0.4·Calm + 0.3·Kind | how easily words can end the fight |
| `announce` | 0.8·Honest | gives a fair warning before the first strike |
| `holy_ground_restraint` | 1.0·Pious | won't start a fight on sanctified ground |
| `rage_gain` | Hot | gets stronger and sloppier as they are hurt |

**Quirk hooks** use the SIM_CONTRACT §7.2 effect tags:

- `fear(fire)`: holds back from a wall of flame;
- `vice(drink)`: drunk brawlers sway and take more hits;
- `vanity`: no face-hiding helm, guards the face, flees after a scar;
- `curious`: stares at your spell, giving you an opening;
- `oath(peace)`: the monk who only shoves;
- `collector(bones)`: loots skulls mid-fight;
- 9 more in the file.

**12 archetypes** label the result for barks and the 30-second read: brawler, duellist, shield-brother, coward, butcher, trickster, zealot, sellsword, glory-hound, peacemaker, old soldier, berserker. The archetype is the largest dot product of the actor's traits with each signature. Behaviour still comes from the parameters, so two "brawlers" differ.

## 11. Group fights (up to ~20 per side)

- **Attack tokens:** the number of melee attackers allowed on one target at once is 1 / 2 / 3 / 4 / 5 by difficulty (requested knob `combat.max_attackers` can override). Ranged attackers get 2 tokens. The rest wait in a **ring** at 2.5–4.5 m: they circle, taunt, throw improvised items, pick up weapons, bandage, or loot.
- **Roles** come from loadout and traits: front, striker, flanker, shooter, support, leader.
- **Formations** form automatically:
  - line;
  - **shield wall**: 3+ shields share blocks;
  - **hedge**: 3+ polearms, all braced;
  - **ring**: back to back;
  - **rabble**: untrained, no formation.
- **Orders** (GAME_PLAN §4.9): hold, follow, charge. Obedience is 0.7 + 0.3·Loyal − 0.2·Hot, so Hot ones charge on their own.
- **Morale** (0–100 per side) moves with events:
  - ally down −8 (more for Loyal observers), leader down −25, enemy leader down +20;
  - fire nearby −10, undead −10 (cancelled by Pious);
  - a monster bigger than the door −12.

  Thresholds: waver at 30 (the Timid flee), rout at 15 (each fleeing ally −4: a cascade), surrender at 5. A leader with Presence > 60 can rally once (+15).
- **Friendly fire** (`combat.friendly_fire`): off 0, reduced 0.35, full 1.0. Sweeps, heavy arcs and thrown flasks hit allies, so formation matters.
- **Scale:**
  - 20 per side run full Focus AI;
  - beyond that, a 4 Hz "skirmish brain";
  - outside the Bubble, fights autoresolve (`combat.autoresolve`).

  Only token holders run hit sweeps each frame.
- **Crowds and children:**
  - Bystanders flee or watch and bet.
  - Guards come when they hear "Guards!" within 30 m.
  - **Children never fight and cannot be harmed.**
  - Brawls form a cheering ring.

## 12. Defeat becomes a situation

`defeat.json` follows owner decision 5.

**Downed or dead:**

- **The player (permadeath off):**
  - 0 hp means **downed**, never dead. This includes lava, drowning and falls, which become "rescued".
  - You can crawl, or yield (hold Y). Yielding before you are downed halves the wound chance and the share robbed.
- **NPCs:**
  - They die only on a cut, pierce, heat or charge killing blow with overkill ≥ 30, or a head hit with overkill ≥ 15.
  - Blunt weapons, fists, blunt arrows and nets always **knock out**. Taking prisoners is a real choice.

**Sparing** an NPC (player options):

| Option | Deed | Result |
|---|---|---|
| spare | Spared | Honest or Loyal NPCs may take a life-debt bond |
| bind | Imprison | rope them and march them to the guards for a bounty |
| finish | Kill | the short family's finish |
| rob | Theft | their unique items become a `lost_item` for them |
| heal | Heal | they recover |
| recruit | — | if their opinion of you is high and they are Fickle or Greedy |

**Resolution.** The Bubble journals a **Defeat** deed (requested kind) naming the victor's kind. The sim draws the outcome on `combat.defeat` (TRV_Defeat), filtered by `combat.defeat_outcomes`. Victor personality shifts the weights: Greedy ×1.5 robbed, Kind ×2 rescued, Cruel ×1.3 captured and ×2 wounds. The weights by victor kind:

| Victor | robbed | debt | captured | rescued | none |
|---|---|---|---|---|---|
| bandit | 6 | 0 | 2 | 1 | – |
| law | 0 | 1 | 9 | 0 | – |
| soldier | 3 | 0 | 5 | 1 | – |
| beast | 0 | 1 | 2 | 6 | – |
| intelligent monster | 4 | 0 | 5 | 1 | – |
| undead | 0 | 1 | 2 | 7 | – |
| cultist | 1 | 0 | 8 | 1 | – |
| brawl | 3 | 3 | 0 | 0 | 4 |
| environment | 2 | 0 | 0 | 8 | – |
| duel | set by the agreed terms ||||| 
| rival notable | 2 | 1 | 3 | 1 | – |

**Outcomes play as content, not a penalty screen:**

| Outcome | What happens | Situation it creates | Ways out |
|---|---|---|---|
| robbed | the bandit party takes your gear; you later **see the bandit wearing your helmet**, and your named sword turns up at a fence | `lost_item`, with the holder a real World-tier Party | track them, buy it back, steal it back |
| debt | a healer, temple or innkeeper wants payment for healing or damages | `debt` with a clock | pay, work it off, skip town |
| captured | you wake in a jail, camp, lair larder or crypt cell, and **your gear is in a stash you can see** | `missing_person` with subject = you (there is no captive kind), plus `missing_person` for captured friends and companions; the captor's intent clock (ransom, trial, sacrifice (1–2 days) or the cooking pot) is the Situation clock | lockpick, bribe, charm, dig, pay; friends with opinion > 400 actually come to rescue you |
| rescued | a real passer-by carried you home | a life-debt Bond (no Situation unless the rescuer is a healer: then `debt`) and a rumour ("found half-dead on the road"); **guaranteed callback** in 2–20 days | they ask a favour or need saving; repay it and they can join (the M4/M5 proto-companion path) |
| none (brawls) | a moustache is drawn on your face | none | a rematch |

`data/combat/defeat.json` is the **only** definition of these outcomes (reconciled 2026-12-10); quests read `outcomes[].situation_kind` from it. `none` is not a member of `combat.defeat_outcomes`: it is the fixed result of brawl rules, so no schema change is needed.

**Wounds:** requested knob `combat.wounds` (off / rare / normal / harsh). The roll and severity are drawn on `combat.defeat`. Formal **duels** (first blood, yield or death by agreement) and **brawls** (fists only; a drawn blade escalates to Assault) are defined in the same file, with requested event kinds `Duel` and `Brawl`.

## 13. Gore levels

`gore.json` covers 14 combat events, following STYLE_RULES §7.2 (binding). The setting is display-only: the sim never reads it.

| Level | Behaviour |
|---|---|
| `off` | bloodless cloth and wood chip puffs; corpses fade to shrouded mounds; the finishing blow cuts away |
| `low` (default) | the spike's dark puff with nothing persisting; corpses are shrouded and carried off by NPCs; the camera cuts at the finishing blow |
| `full` | a gore-ramp puff and gib burst (≤ 12 voxels, never more: no dismemberment props); pools that dry to `stain` over days; a blood shade on the blade until wiped or rained off |

At every level:

- hats fly off;
- knockouts get little orbiting stars when `content.whimsy` ≥ 1;
- **never** on children, never saturated red, and never in the cosy layer except as an event that NPCs then clean on screen (`content.gore_decay_days`).

## 14. Feedback and the P3 ledger

`feedback.json` gives hit-stop per event (×`combat.hit_stop`): light 45 ms, heavy 85, parry 110, guard break 120. It also gives camera shake, knockback, and the sound pattern `<weapon material>_on_<target material>` (clang, thock, bonk, rip, bong, slap, thunk). The **ledger** lists 22 combat variables and how each is perceived. Nothing in combat is hidden: difficulty shows as how many come at you at once.

## 15. Perks

`perks.json` defines 32 perks, at 25/50/75/100 per family. Each one is a new verb:

| Family | Perks |
|---|---|
| blade | bind, half-sword, chamber |
| short | throat hold (hostage), shadow step, last breath |
| heavy | shield-splitter, hook and pull, cleave |
| blunt | lights out (take prisoners), bell-ringer shockwave, earthshaker |
| polearm | hook item, hold the line (shared brace), **vault**, skewer |
| ranged | pinning shot, ember nock, called shot |
| thrown | ricochet, catch anything, rain of steel |
| unarmed | dirty boxing (throw dirt), disarm, catch the blade, **into the fire** |

## 16. Loadouts

`loadouts.json` decides who carries what:

- **Roles** (guard, soldier, noble, criminal, laborer, farmer, herder, fisher, miner, priest, executioner, gravedigger, entertainer, merchant, healer) have weighted weapon, off-hand, ranged and kit pools.
- **Wealth tier** picks the material and quality.
- **Culture and biome tags** reweight the pools:
  - steppe: sabres and bows;
  - northern: axes and fur;
  - jungle: machetes;
  - volcanic: obsidian;
  - desert: scale, no plate.
- **Traits** nudge the choice:
  - Deceitful: concealable weapons and a hidden second knife;
  - Pious: blunt weapons and blessed gear;
  - Kind: non-lethal weapons;
  - vanity: masterwork gear and no face-hiding helm.

The baker always carries the same knife because the draw comes from a plan seed.

## 17. RNG streams and knobs

**Used as they stand:**

| Stream | Side | Knobs | Used for |
|---|---|---|---|
| `combat.local` | local (LocalRng) | `combat.difficulty`, `combat.style` | hit variance, AI stance/feint/target picks, zone side-effects (disarm, hat_fly), the assist roll, disarm on parry. It reaches the sim only through Deeds. |
| `combat.defeat` (TRV_Defeat) | sim | `combat.defeat_outcomes`, `combat.permadeath` | defeat outcome, robbed share, wound roll. Requested: add `combat.wounds` and `combat.npc_mercy` to its knobs. |
| `combat.autoresolve` (POL_Battle) | sim | `combat.autoresolve_variance` | off-screen battles (unchanged) |
| `bubble.local` | local | `content.whimsy`, `content.variety` | bark choice |

**Requested (not added here):**

| Kind | Name | Spec | Why |
|---|---|---|---|
| stream | `combat.loadout`, new constant **CNT_Loadout** (0x0B 0C, append-only; renumbered — 0x0B0B is CNT_Text, see DESIGN_DATA_INDEX) | side `planner`; knobs `combat.arms_level`, `content.variety` | an NPC's weapons and armour are their own decision, separate from CNT_NpcLook (SIM_CONTRACT §4.4) |
| knob | `combat.arms_level` | float 0–2, default 1.0, advanced, read_by content.npc, combat | how armed commoners are (frontier and Dark Age presets ≈ 1.5) |
| knob | `combat.wounds` | enum off / rare / normal / harsh = 0 / 0.1 / 0.25 / 0.45, default normal, advanced, read_by player, chronicle.people | lasting-injury chance on defeat; `harsh` enables lost hands |
| knob | `combat.npc_mercy` | float 0–2, default 1.0, advanced, read_by combat, chronicle.quests | scales NPC sparing; a lever for how often fights end in situations |
| knob | `combat.max_attackers` | int 0–8, default 0 (= from difficulty), advanced, read_by combat | attack tokens per target |
| knob | `combat.durability` | enum off / light / full, default full, advanced, read_by combat | weapon and armour wear |
| knob | `combat.helmet_vision` | bool, default true, advanced, **live**, read_by combat, player | the first-person great-helm slit (combat feel, float-safe) |

## 18. Requests to other owners

1. **SIM_CONTRACT §14.2**: append weapon families `blunt` and `thrown`; DeedKinds `Defeat` and `Yield`; EventKinds `Duel`, `Brawl` and `Rout`. Acknowledge the 16 wound bits in `hit_zones.json` as the meaning of `Person.wounds`.
2. **SIM_CONTRACT §4.3 and §13.3 plus `schema.json`**: the `combat.loadout` stream (CNT_Loadout) and the six knobs above, and extend `combat.defeat`'s knobs with `combat.wounds` and `combat.npc_mercy`.
3. **GAME_PLAN §4.6 and §4.9**: the family table becomes 8 (maces and mauls move to blunt, throwing to thrown); the skill list becomes 8 weapon skills, or use the fallback in §2.
4. **Materials registry (`data/themes/fantasy/materials/`)**: adopt or override `gear_materials.json → matter_props`. It needs `verdigris` (alloy_soft corrosion product) and possibly `bone_chips` as material names.
5. **Bestiary owner**: map body-plan parts to the 4 zones; use the damage types and the `charge`, `sanctity` and `corrosion` rules for monster hooks (oozes rust armour; undead respect blessed gear).
6. **Content (`NpcAssembler`)**: wounds, armour state shades (rust, dent, soaked, char) and the tabard heraldry are look inputs (`look_rev`).

## 19. Fun checks (scenes every milestone demo should be able to show)

1. **Tavern brawl.**
   - A Hot drunk starts it; a ring forms and bets.
   - A chair breaks into legs, and someone draws a broken bottle: guards arrive and it becomes an assault.
   - You wake on the floor with a moustache and a bar-tab debt.
2. **Bandit road.**
   - You lose. Two days later the bandit at the camp is wearing your helmet. You track the real party and get your sword back, or find it at a fence.
3. **Burning hall.**
   - A fire arrow lights the thatch.
   - The plate-wearer cooks, and the man in the soaked cloak doesn't.
   - You shove the captain into the flames, and the kill and the arson are both yours (blame slots).
4. **Frozen river.**
   - You lead pursuers onto ice and shatter it with a maul.
   - The knight in plate sinks; the leather-clad swim out shivering.
5. **Shield wall vs Storm.**
   - Five metal-shielded guards hold a line. Tide soaks them and Storm arcs through the whole wall.
6. **Mercy.**
   - You knock out a bandit with a club, bind him and spare him.
   - He is Honest and Loyal, so he owes you a life-debt and later turns up to help.
7. **Purse trick.**
   - Toss coins at three Greedy bandits: two dive for them, and the Loyal one doesn't.
8. **Crypt.**
   - The cultist in bone armour walks past the skeletons, and the priest hates him on sight.
   - Your silver candlestick does what your steel sword can't.

## 20. Open questions (for the lead or owner)

- **Skill count.** Should there be 8 weapon skills, or the fallback that keeps 18 skills in total (§2)?
- **`lost_hand` at `harsh`.** It is dark fantasy, but it's a body change that can't be undone. The default is `normal`, which never produces it.
- **Directional mode and archery.** Directional mode leaves archery untouched. Should M&B-style directional blocking of arrows with shields (cover cone) be part of it? It currently applies to both modes.
- **Mounted combat** is out of scope here. `mounted_ok` tags and the polearm hook-trip ("pull riders") are placeholders for when riding lands.

## Reconciliation notes (2026-12-10)

- **Defeat** is defined only in `defeat.json`; each outcome names its contract Situation kind (`situation_kind`). Captivity is `missing_person` with you as subject. `rescued` is a life-debt Bond with a guaranteed callback (the proto-companion path before M7). `none` is the brawl result and is not a member of `combat.defeat_outcomes`.
- **Judgement:** yield, sparing and finishing produce Deeds (`Yield`, `Spared`, `Defeat`, `Kill` with flag `dishonour`) judged through the canonical table in `data/dialogue/deed_surfacing.json`; this file keeps no trait weights.
- **Monsters** key `weak`/`resist` on damage types (`cut`, `pierce`, `crush`) from each weapon's own types (`weapons.json` swing, thrust, bash), so the `blunt` split works as intended (request 5 above is done).
- **Ids:** `wpn.heavy.bearded_axe` → `wpn.heavy.axe` (the display name stays in the theme). The other weapon ids name generic shapes and stay.
- **Skill count:** see the consolidated recommendation in `docs/DESIGN_DATA_INDEX.md` (8 families, 6 weapon skills via the §2 fallback).
- **Readable styles (P3):** the 24 named styles only matter if a player can read them on an enemy. Stance silhouettes must be exaggerated in first person: Guard = weapon high and shield square, Press = forward lean with the weapon cocked back past the shoulder, Flow = side-on with the weapon low and moving. Each style also gets one signature idle (a blade twirl, a shield tap, a spit) and a bark on entering the stance. Add this to the M5 contact sheet.
- `CNT_Loadout` is constant 0x0B0C (0x0B0B is `CNT_Text`).

