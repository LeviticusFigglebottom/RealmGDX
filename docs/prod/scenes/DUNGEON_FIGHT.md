# One dungeon fight for the valley's barrow and the Sunken Vault (design, round four)

Status: a design to agree with the combat-feel lane before any code moves. Their round five edits the same
functions in `scenes/valley/living_valley.gd`, so nothing here moves until that round is merged.

## Why

The valley's Hollowbone Barrow already has a fair, tuned fight: `DungeonBestiary` (occupants with MonsterAI
brains, lairs, loot, saves) plus the hero's side, which lives inside `living_valley.gd`. The Sunken Vault
(`scenes/dungeon/dungeon.gd`) has the hero, the weapon and the HUD, but nothing answers a swing. Copying the
valley's hero side into the vault would give two fights that drift apart. The plan is one component that both
scenes mount.

## The component: `DungeonFight` (new, `combat/dungeon_fight.gd`, a Node)

One per scene, and per player slot inside it (a `rows` array, as `DungeonBestiary.tick_combat` takes now). No
singletons, RealmRng only, no raw keys.

```gdscript
class_name DungeonFight extends Node

signal hit_landed(slot: int, info: Dictionary)       # a player's blow resolved (what _land_melee_swing reports)
signal player_hit(slot: int, info: Dictionary)       # an occupant's blow on a player (enemy_attack_resolved)
signal player_downed(slot: int)
signal player_revived(slot: int)
signal notice(slot: int, text: String)               # the bestiary's notices, for the HUD toast

## foes: anything that answers get_lock_on_candidates / apply_player_melee_hit / tick_combat /
## is_player_in_combat (DungeonBestiary today; ValleyCombatEncounters answers the first two the same way).
func setup(foes: Node, host: DungeonFightHost) -> void
func add_player(slot: int, actor: RigActor, ctrl: PlayerController, loadout: WeaponLoadoutController) -> void
func remove_player(slot: int) -> void
func tick(dt: float, frozen: bool) -> void            # one combat frame: foes, downed/revive, feedback
func swing(slot: int, heavy: bool) -> Dictionary      # was _begin_melee_swing + _on_hero_strike + _land_melee_swing
func lock_on_candidates(slot: int) -> Array           # was _lock_on_candidates (dungeon branch)
func is_in_combat(slot: int) -> bool
```

`DungeonFightHost` is a small interface the scene supplies (the vault and the valley each implement it):

| host call | valley | vault |
|---|---|---|
| `aim_ray(slot) -> {origin, forward}` | `_player_aim_ray` | the hero's PlayerController camera |
| `shot_exclude(slot) -> Array[RID]` | `_player_shot_exclude` | the hero's body and the proxy walker |
| `combat_feel(slot) -> CombatFeel` (may be null) | its `combat_feel` | combat-feel's instance, or null |
| `trail_vfx(slot)`, `weapon_nodes(slot)` | its trail and equipped weapon nodes | the vault's equip nodes (`_vault_equip_active`) |
| `on_downed(slot)`, `on_revived(slot)` | the valley's existing downed/revive flow | the vault: fade, stand at the last seal, full health |

## What moves out of `living_valley.gd`

Moved, behaviour unchanged, the valley calling the component in its dungeon branch:
- `_pick_melee_target`, `_begin_melee_swing`, `_on_hero_strike`, `_land_melee_swing` (the dungeon path only;
  the open-world encounters keep calling the same functions through the component with
  `ValleyCombatEncounters` as `foes`, if combat-feel agrees to fold both paths. Otherwise only the dungeon path).
- `_tick_dungeon_foes` and the dungeon part of `_downed_t` / `_revive_grace_t`.
- `_on_enemy_attack_resolved`'s per-hit bookkeeping (the HUD and VFX reactions stay in the valley, behind the
  signals).

Stays in the valley: the HUD, sound, deeds and chronicle reactions (connected to the signals), the bow and spell
paths (projectiles already go through `DungeonBestiary.projectile_sweep`), and everything outside the dungeon.

## What the vault supplies

- **Foes:** a `DungeonBestiary` set up on the vault's own volume. `DungeonOccupants.plan` takes a DungeonGrammar
  `built`: the vault gives a small `built` with one room, its hall
  (`{volume, origin, entrance_pos, rooms = {hall = {lo, hi, floor_y, kind = "hero_room"}}}`), and a `reach` from
  the walk flood of the hall floor. The roster for the vault is **2 or 3 skeletons only**
  (`DungeonOccupants.ROSTER` gains an optional per-scene roster argument; the barrow keeps its own).
- **The encounter rule:** the skeletons lie as bones until **the first seal is set** on the reliquary altar
  (`dungeon_reliquary_bridge`'s seal signal). Then they rise (the bestiary's `reassembles` hook, `RISE_ANIM_S`)
  between the hero and the altar, never within 3 m of the hero.
- **Fairness and settings:** the count (2 or 3) and their stand cells are RealmRng draws keyed by the vault seed
  (STREAM_MON_SPAWN), so the same seed gives the same fight. Their damage and the number that may strike at once
  follow `combat.difficulty` (`CombatRules` v, `CombatBrain.new_token_pool(difficulty)`), as in the barrow.
  `EncounterTuning` numbers for `skeleton` are reused unchanged.
- **Camera:** combat-feel's shared `InteriorView` (`game/world/interior_view.gd`): one per vault, the hall drawn
  with `v.material()` / `v.glow_material()`, `v.furnish(...)`, `player_ctrl.enter_interior(v)` on arrival and
  `enter_interior(null)` on leaving, the skeletons on `InteriorView.BODY_LAYER` for the rim light. The vault hall
  is smaller than the 9 x 9 m the view wants, so boom and side angle are set for it.

## Saves

- The barrow keeps `DungeonBarrowSave` (sub `barrow`, chunk `DUNG`).
- The vault gets its own sub on the same adapter pattern: `vault_fight` with shared state (per skeleton:
  risen, alive, hp, coarse position; the seal that woke them) and per slot (kills). Whole numbers only, no
  var_to_bytes. Rows in `docs/SAVES.md`. A vault without a save starts calm.

## Per player slot

Every call takes `slot`. `rows` carries one entry per joined player (actor, untouchable flag). Lock-on, downed
state, revive grace and combo step live per slot in the component. Nothing reads a "local player" global.

## Tests (when the code moves)

- The valley's barrow suites unchanged (ws8, ws8b, ws8c, combat-feel's fight tests): the refactor must be
  behaviour-neutral there.
- `test_vault_fight` (new): no foes before the first seal; 2 or 3 risen after it on a fixed seed, the same
  count and cells on a second run; a swing in reach kills one in the expected number of blows on normal; on
  hard they hit harder (CombatRules v); a downed hero is revived; save and load in the middle of the fight
  restore who is up.
