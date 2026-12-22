# Items lane: what a person owns, and what he does with it

Owner, 2026-12-21: more weapons than the playtest's four; nobody spawns with a weapon that is not theirs; a whole inventory with
quick bars. Branch `claude/prod-items`.

## One truth
`ItemLedger` (save chunk LDGR, per player slot) holds every item, what is worn (25 equipment slots), the quick bar (7 cells),
the home chest and what was laid on the ground. Everything else reads it:

| File (game/items) | What it is |
|---|---|
| `player_gear.gd` | the rules: wear, wield, two hands and the shield, quick keys, stacks, use, lay down, take up |
| `gear_catalog.gd` | what an item is: slots, stance archetype, model, finish, worth, the numbers on the card |
| `gear_maker.gd` | makes any weapon, shield, armour, garment, tool or food as an ItemModel, by RealmRng |
| `start_gear.gd`, `data/start_gear.json` | who owns what on the first morning |
| `item_sources.gd`, `data/sources.json` | racks and stalls by size of place and country, foes, hoards, dungeon chests |
| `item_trade.gd` | buying and selling at a keeper's boards; one purse; boards change weekly and remember what was sold |
| `loot_body.gd` | the fallen, a dungeon chest, the player's chest |
| `worn_look.gd`, `data/items.json` | clothes and armour as the figure sculptor's kit: seen on the body in both views |
| `valley_gear.gd` | the Living Valley's side: ledger revision -> hands, body, HUD; eating; wear and breaking; heaps; chests; shops |
| `item_models.gd` | a weapon by its own model: long hafts stand, cord hangs, each bow its own draw (VoxelGear itself is unchanged) |
| `scene_gear.gd` | the same person's things in the hamlet, vault and inn scenes |
| `quick_bar.gd`, `gear_icon.gd` | cells and pictures for every HUD and page |

`WeaponLoadoutController` is a view: `PlayerGear.sync_loadout` writes it, a new one is empty-handed (archetype `unarmed`).
Pages: `game/ui/screens/inventory_screen.gd`, `game/ui/items/` (socket, card, doll, exchange window). Icons:
`tools/ui_art/gear_icons.py`.

## Decisions
- A made or ready-made character has exactly the discipline's two arms, its clothes and the life's kit. A person taken over has
  their role's clothes and tools, a weapon only if someone of that role would carry one (`role_weapon`; beggars, scholars and
  gravediggers never do), and their own purse. A traveller nobody described has a bread knife.
- Pressing the key of the weapon in hand puts it away: empty hands are a choice. Fists have their own profile and moves.
- Archetype (stance, moves, grip) and model (the thing in the hand) are separate: a pitchfork is fought with as a spear.
- A plain staff is a polearm; only a focus casts.
- Old saves: their four loadout weapons become real items once (`PlayerGear.adopt_old_loadout`).
- Ser Aldric lends a pupil what he lacks for the yard's lessons and takes it back.
- The smithy's rack sells; it used to hand out every weapon for nothing.
- Dungeon reward chests held nothing; they now hold arms, armour, coin and things by depth.
- Seven quick cells on the seven keys there were (1 to 7), no key taken from the stances (8, 9, 0). One new action,
  `use_quick_item` (=, pad D-Up), so a pad can eat and bind: 131 actions, `--check-boot` prints `input=131/131`.
- Spells sit on the bar like things do; only a hero with a focus sees them. Composed spells are not on it yet.
- A crossbow is wound for its `reload` (2.4 s) between shots; the card's shots a minute count the draw and the winding.
- No fallback anywhere names a sword: an unknown or missing weapon is bare hands.

## Tests
`game/items/tests/test_start_gear.gd`, `test_item_loop.gd`; `test_items_valley_live.gd` plays the loop in the real valley by
key and pad events (fists, a search, the quick bar, the page, armour on the body, drop, shop, quick save and load); `arms_for_tests.gd` gives tests and films a known rack.

## Pictures
`docs/prod/items/frames/` (items_frames.gd, Vulkan, 2026-12-21); the new gear: `docs/gear-grids/armoury_*.jpg`.

## Not done
- The doll's shield touches the frame's right edge. The guests' chest is only seen in part, behind the quest card.
- Bare hands: nothing is drawn in first person, the punch is an open hand, the guard hangs (weapons lane asked).
- Crossbow, sling and thrown weapons borrow other stances; the flail's chain is rigid.
- Spells put on the bar stay there when the staff is gone. Composed spells cannot be put on it.
