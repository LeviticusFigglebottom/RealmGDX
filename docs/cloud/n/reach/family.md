# Lane N reach: family (courtship, heirs, pets, tavern games, performing)

Part `family` of cloud lane N (brief item 4). Branch `claude/cloud-n-family`. Base: `origin/claude/trial-stage3`.

## Before this part (traced from Title -> New Journey -> the Living Valley)

| system | sim | reachable in the walked world? |
|---|---|---|
| courtship, marriage, children, heir | `FamilyHeirPetsSim` (`game/livelihoods/family_heir_pets.gd:226` register_suitor, `:252` court_interact, `:296` propose_marriage, `:325` welcome_child, `:376` execute_heir_succession) | **panel only**: the ledger book's "pursuits / homestead" page (`game/ui/ledger/ledger_specs.gd:56`, `:119`, `:615`; model `game/ui/models/homestead_family_model.gd:482-761`) submits `family_*` / `heir_succeed` ops. No resident, place or prompt in the valley offers them; nobody to court is named; no wedding, no child arrives by itself. |
| heir on death | ripple `ValleyCausalRipples.on_life_event` 6D (`game/scenes/valley/valley_causal_ripples.gd:1100`) | **missing**: nothing in the valley calls it for the player. The valley's hero never dies: `RigActor._fall` reads `combat.permadeath` from its own combat defaults (`game/actors/player/rig_actor.gd:1609`), which the valley never fills, so a fall is always "downed" and `LivingValley` stands him up after 2.5 s (`game/scenes/valley/living_valley.gd:3811`). `combat.permadeath` only makes the save ironman (`game/scenes/valley/valley_session.gd:691`). |
| pets | `adopt_pet` / `feed_pet` / `tick_pets_day` (`family_heir_pets.gd:474-530`) | **panel only** (the same ledger page); no animal in the world. The daily hunger tick does run (`livelihoods_session.gd:328` from `ValleySession.advance_world_days`). |
| tavern dice | `play_bone_dice` (`family_heir_pets.gd:557`) | **panel only** in the valley. The Sunken Flagon *interior* (inn scene) has its own knucklebones table (`game/scenes/inn/inn_hearth_activities.gd:103`), a separate system with its own silver. |
| performing | `perform_act` (`family_heir_pets.gd:686`) | **panel only** (ledger page `ledger_specs.gd:634`). |
| saving | `livelihoods_json` in the valley's TRVL section (`valley_session.gd:3527`, restored `:3062`) | yes: the family sim saves with the journey. Family coin is a mirror of the one purse (`game/scenes/valley/valley_purse.gd:73`, `:157`). |

## Now (this part)

One node, `ValleyFamily` (`game/scenes/valley/n/valley_family.gd`), built from one line in
`ValleyEconomyBinding.after_world_ready` (`valley_economy_binding.gd:340`). Words and bounds in data:
`data/ai/valley_family.json`. Every change goes through `ValleySession.submit_sim_command` (the bus, the one-purse
reconcile, the causal ripples).

- **Courting** (talk): `ValleyTalk._decorate` -> `ValleyFamily.decorate_talk` (`valley_talk.gd:208`), choices
  through `ValleyTalk._scene_choice` -> `ValleyFamily.talk_choice` (`valley_talk.gd:328`). A grown resident who is
  not wed to another and not set against the player (store opinion >= -150 permille) shows **Court <first name>**.
  Inside: walk out together (once a day), give one of three gifts for copper (once a day; their favourite by role
  is loved, a greedy-poled resident dislikes one), ask to marry at approval 80. Traits (kind, loyal, greedy poles)
  shift each step; some folk (20 %, RealmRng by world and resident) are simply not looking and say so.
- **Wedding**: the day after a yes, 07:00-20:00, the interact key on the green (`anchors.green_centre`, 4 m) opens
  "The wedding on the green"; the vows marry them in the sim, set the store's spouse field and spouse bond, push a
  notice, and the spouse moves in where the player lives: the Flagon (`sunken_flagon_tavern` home lot). Part `home`'s
  `ValleyHomestead` (branch `claude/cloud-n-home`) is read at runtime: once `house_ready(slot)` the toast says "your
  house"; a `resident_home_lot(slot)` naming a lot the residents can walk to (BelorgardPlaces) would move the spouse
  there (the homestead is not such a lot yet, so the spouse sleeps at the Flagon).
- **Children**: the first after 2 days of marriage, then every 3, at most 3 (bounded), each a Person row in the town's
  store (parent = the player's Person, kin bonds), with a notice. The eldest is heir; the spouse's **Our family**
  topic names another heir or hands the road on ("retirement", by choice).
- **The heir plays on**: `ValleyFamily.hand_on` submits `heir_succeed` (the sim's atomic succession: purse less 10 %
  tax, half the renown, standing x0.65, deeds and heirlooms; the ripple moves items and property). The slot's Person
  takes the heir's name; the parent stays in the store as their own Person (dead under permadeath). A notice says the
  town remembers the parent; each resident says one remembrance line to the heir in their next talk. The horse
  (ValleyMounts, per slot) and the goods stay with the slot.
- **Death**: with `combat.permadeath` (the journey is ironman) a fall with an heir to follow is that death: 2.7 s after
  the fall the heir takes up the road, standing by the Flagon's door. Without permadeath, or without an heir, a fall is
  what it was (getting up).
- **Pets**: a stray hound and a stray cat wait on the Flagon's forecourt. Interact: take them home (`pet_adopt`).
  Beside your pet: feed (2 copper, `pet_feed`), stay / follow. They follow at the player's heel (behind him; until 31 December they ran before him, out of the key's reach), wait when he stands or steps up to them, keep the spot they were told to stay at over a load, sulk (stay put) when
  hunger reaches 90, and the whistle (`call_horse` action, the same key that calls the horse) calls them back.
- **Dice table** (Flagon forecourt): stakes 5 / 10 / 25 copper (max wager 25 passed as the sim's table rule), four
  calls (high, low, seven, duel); a house limit of 100 copper and 8 rounds a night (round ids carry the valley day);
  the nearest resident remarks on a win or a loss.
- **Performer's barrel** (Flagon forecourt): play a tune, sing a ballad, tell a tale, once a day; the crowd is the
  residents out within 20 m plus 2, more in the evening (17:00-23:30), at most 30; skill grows with performances
  (1 + performances/2, max 5); tips into the purse; a remark by quality band; a good turn raises the opinion of those
  who heard it and posts a notice.

## Saves

No new save section. Everything rides in the family sim's records inside `livelihoods_json` (TRVL): extra keys in
a suitor (`key`, `last_walk`, `last_gift`, `betrothed_day`), the spouse (`wed_day`, `key`), a child (`born_day`,
`person`) and a pet (`mode`) survive `FamilyHeirPetsSim.to_dict/from_dict` (they copy those records whole). The
children's and the parent's Person rows save with the town's people (`ValleyPeopleSave`). Proven by the e2e SAVE gate.

## Still missing / limits

- Ironman saves only at a night's rest and at most one a minute (AutosaveManager min gap): a rest inside the gap is
  saved a little later by the valley's own flush (the e2e waits for it).

- The child is not drawn as a body in the world (a Person row only); the spouse's move is their schedule's home lot.
- Pets are boxes in the windowed game (no animal kit hook yet); headless draws nothing.
- No ageing: "old age" is by choice through the spouse's topic; no natural death.
- The Flagon interior's own knucklebones table is untouched and separate (its silver is the inn's).

## Tests

- `game/scenes/valley/n/tests/test_n_family_e2e.gd`: Title -> permadeath world rule -> New Journey -> court over days
  -> wedding on the green -> pet -> dice -> barrel -> child -> death in the bandit camp -> the heir -> rest (ironman
  autosave) -> Return to Title -> Continue -> the same family.
- `game/scenes/valley/n/tests/test_n_family_unit.gd`: the rules, retirement through the spouse's talk, no hand-on
  without permadeath, the house limit and the sim's fairness guard, and a planted over-limit night the check catches.

## For the PC to photograph (llvmpipe / NOT GPU-verified here)

1. Belorgard, the Flagon's forecourt, evening (18:00-21:00): the dice table and the barrel either side of the door
   (6 m out, 4 m to each side), the strays 9 m along the front.
2. A resident in talk with the **Court** row; then the green at 07:00-10:00 the day after a proposal, the wedding card.
3. The hound at the player's heel on the road; press the whistle 25 m away.
