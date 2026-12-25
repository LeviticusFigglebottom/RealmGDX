# Magic, part bodies: what a spell does to a foe (cloud SK, branch `claude/cloud-sk-magic-bodies`)

Design: `docs/cloud/sk/MAGIC.md`. Code: `game/magic/spell_field.gd` (`SpellField.of(lv)`), numbers in the block `bodies` of
`data/magic/walked.json`, words in `data/themes/fantasy/magic/walked.json`.

## What works

- Every spell that leaves a player's hand reaches `SpellField.strike` through `ValleyMagicLife.left_hand`: the valley's
  encounters, the lairs of the open country, the barrow and the site dungeons. Damage goes through each host's own path
  (`_apply_damage_to_target`, `_damage_occupant`), so armour, poise, kills, loot and `combat_hit` are theirs.
- Palm: one body close by. Dart: flies at 24 m/s, takes the first body, stops at a wall. Fan: all before him, not through
  walls. Tide-line: goes along the ground through bodies. Mantle: pulses about him for six seconds (Sanctity's mends his own within 3.8 m, `mend.aura_m`: with
  its 2.4 m it reached none of a band that follows about 3 m behind him). Sigil and Wall below.
- Flame burns on (a soaked body does not take fire). Frost slows, and freezes a soaked body fast. Storm leaps to the next
  body, further through the wet. Tide soaks, shoves and puts out. Stone breaks poise and a raised guard and keeps the
  poise low. Rot eats armour (three casts deep) and weakens the arm until the fight is over, and takes 6 health of the
  caster, never his last. Sanctity strikes the dead far harder than the living, drives them back, keeps them and their
  bones down, mends the caster and his band, holds his Will back for 12 s, and is refused before Will is paid to a hand that
  used rot today. The known bolts lay the same statuses; their own projectile still deals their damage.
- Sigils and walls stand on open ground (`site_id` "world" in `ValleyM9SpellBridge`; four sigils and two walls a slot), are
  saved with the bridge, run out, and are drawn by `_sync_form_vfx`. A sigil goes off under a hostile foot only. A Stone
  or Frost wall is a body in the world: arrows, bolts and feet stop at it, the hero's too. Other walls take 60 % (90 % of
  what they counter) off a blow or arrow that crosses them and wear down; they burn or soak a foe who walks through. A
  Sanctity wall is hallowed ground: the dead stay out, the living in it are mended.
- `ward_turns(point, school, damage, from = INF) -> {final, turned, ward}`. With `from` only a wall that lies between
  turns it; without it any wall within 2.6 m of the point does. The hero's body asks it for blows and arrows itself
  (`RigActor.ward_judge`); a sender that has already asked sets `warded = true` in the hit's info, or uses a `kind` other
  than swing, shove or arrow.
- Friends and the band are never struck by an area; a neutral (Ser Aldric outside a spar) only when he is aimed at.
  Townspeople cannot be hit by any blow in this game, so there is no deed to file here; matter's own deeds are unchanged.

## Tests

| Test | Result |
| --- | --- |
| `test_sk_magic_bodies_keys` (no valley) | 17 of 17 |
| `test_sk_magic_bodies` (New Journey, keys and cards) | 10 of 10; earlier runs failed on the test's own stands (see below) |
| `test_sk_magic_town` (New Journey: defence in town, the band mended) | 5 of 5, twice |
| `test_sk_magic_wilds` (New Journey, country on: a lair on foot) | 6 of 6, twice |
| `test_sk_magic_seat` (New Journey from the second seat) | 6 of 6, twice |
| `test_valley_spell_matter` / `_barrow` / `_hud` | 24/24, 6/6, 14/14 |
| `test_valley_m9_spell_composer_backend` | 16 checks, 0 failed |
| `test_ws8b_ranged_spells` | 8/8 |
| `test_sk_lore_keys`, `test_sk_might_keys` | 16/16, 12/12 |
| `test_sk_magic_core`, `test_sk_magic_places` | 9/9, 5/5 |
| `test_overhaul_p6b_live_combat` | 10/10 |
| theme lint, save audit, l10n lint, raw rng lint | 12978 (baseline), OK, 0, 0 |

Planted faults (`SK_MAGIC_FAULT`, rules taken out of the data): in the keys test each of the 16 gates fails with the rule
named for it in the header; in the live test MB1, MB4, MB5, MB6, MB7 and MB9 fail with their five rules out (MB7 because it
asks for the wall's body), and MB0, MB2, MB3, MB8 have no planted fault of their own there.

What the live test helps with is in its header: levels 12, purse 400, all schools and shapes known, the hour set to ten,
the hero stood near his foes, his Will filled and (at the crag) his health kept up, two bandits and later the archer put
down by hand, and the day of the rot stain cleared before the barrow. The final live pass is one full run on the final
rules; the archer and the wandering bandits make it the least steady of the tests.

## Not proved

- No picture and no sound has been judged: everything was run headless.
- Will after Sanctity was not tried live (it is proved in the keys test).
- Played live since: a wild lair (`test_sk_magic_wilds`), a band member mended by Mantle and Wall (`test_sk_magic_town`),
  the second seat (`test_sk_magic_seat`). Two players side by side in the walked valley cannot be played: it seats one.
  The launcher has one `slot` (`game/scenes/launcher.gd`, `--slot N`), `living_valley.gd` boots with
  `player_slots = [local_slot]`, stands one `player_actor` and answers `fight_actor(_slot)` with him for any slot; the
  co-op lobby of the menu never opens a valley. Two seats in one field are proved without a valley (BK17).
- Balance: the numbers are first guesses.

## Known faults

- After the quick load the first press of the cast key sometimes does nothing (staff in hand, body idle); the second casts.
  Seen in several runs; the cause was not found, nor whether it is older than this part. The live test presses again and
  prints "INFO no cast" when it happens.

- A sigil or wall that fell on an awake matter site (within 14 m of a cottage) is the site's own. SpellField springs such
  a sigil under a hostile foot too, but then only the bodies are struck, not the matter.
- A sigil laid in one site dungeon lies at a place in the world that the next dungeon in the same slot also uses; it could
  be found there for the rest of its ten minutes.
- Statuses are not saved: a load clears nothing worse than a few seconds of burning, and rot on a foe.
- A burning body is shown by a small flame each half second; there is no lasting look for soaked, chilled or rotted, only
  the word on the target's bar.

## For the PC to photograph

1. Training yard, 3.8 m south of the middle post (34.0, 13.3), Flame Fan, both views: the fan covers the three posts, all
   three burn for five seconds, "Alight" on the target's bar.
2. The crag (-34, 172): Tide at the cleaver, then Frost Fan close up: "Frozen fast", and does he read as frozen?
3. The crag: Rot Dart at the cleaver: the dart's flight, "Armour eaten", the caster's health bar dropping.
4. The crag: a Flame Sigil on the slope before the skirmisher: does it lie on the ground, does it spring under him?
5. The crag: a Stone Wall between the hero and the marksman (-48, 178): arrows standing in it; walk into it; the camera
   behind it in third person.
6. Two foes a few metres apart, Storm at one: the arc to the second.
7. A Flame Wall with an arrow coming through: the ring over its plates.
8. The barrow: Sanctity Palm at one of the dead: the recoil, "Recoils", and the words over bones that stay down.
9. Quick save and quick load beside a standing sigil and wall: both drawn again within a second.
10. The Sanctity Mantle with a band member beside him; and Sanctity after Rot on one day: the refusal's words.
