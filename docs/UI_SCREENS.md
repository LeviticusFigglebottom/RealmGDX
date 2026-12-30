# RealmGDX UI Screens Specification

*JOB-036 (`ui-screens-spec`), 2026-12-13. Implementation specification for every PC Godot screen in RealmGDX, paired with the 13 culture/UI skin data files under `data/themes/fantasy/ui/*.json` and the skin linter `tools/ui_skin_lint/ui_skin_lint.py`.*

**Companion documents:**
- Visual language & hard legibility rules: `docs/UI_STYLE.md` (mockups in `docs/ui-mockups/*.html`)
- Surfacing contract & single notice feed: `docs/SURFACING.md` and `data/surfacing/channels.json`
- Integration sequence: `docs/INTEGRATION_PLAN.md`
- Gap references covered: `docs/GAPS.md` **G-10, G-28, G-29, G-30, G-31, G-33, G-34, G-35, G-55, G-56**
- Multiplayer architecture: `docs/MULTIPLAYER_READY.md` (zero player singletons; every mutation via `CommandBus`)

---

## 1. Binding Architecture & Visual Rules

### 1.1 Binding Owner & Lead Decisions (PR #25)

1. **Tone (`UI_STYLE.md` §1):** Whimsical, never cartoony, with three registers — `whimsical`, `regal`, and `dark`. Corner radius stays restrained (`0..4 px`); dropped comic fonts (`Creepster`, `Henny Penny`, `Cinzel Decorative`) are forbidden by `ui_skin_lint`.
2. **All 13 skins ship as data (`data/themes/fantasy/ui/*.json`):** One skin for each of the 11 cultures in `data/cultures/` (`canopy_kin`, `clanfolk`, `fenfolk`, `fjordfolk`, `forgefolk`, `goblin_warren`, `hearthfolk`, `hedgefolk`, `imperial`, `steppe_riders`, `wellfolk`), plus `neutral` (Realm neutral) and `dark` (dark-place override).
3. **Dialogue follows the speaker's culture** whenever speaker and location differ (e.g., a Fjordfolk trader in an Imperial forum renders in `fjordfolk`).
4. **Goblin warren skin (`goblin_warren.json`):** Uses `frame_kind: "scavenged"` with `scavenged_frames` corner metadata citing stolen frame motifs from other cultures (`imperial` meander, `fjordfolk` knotwork, `hearthfolk` double rule, `steppe_riders` stitched) while strictly preserving upright text (`text_column_rotation_deg: 0`), `>= 26 px` margin, and `>= 4.5:1` WCAG 2.1 contrast.
5. **Fonts live under `game/fonts/` (`res://fonts/<file>.ttf`):** Body text is always **EB Garamond** (`res://fonts/EBGaramond-Regular.ttf`, italic/semibold variants); uppercase labels are always **Cinzel** (`res://fonts/Cinzel-Regular.ttf`); display headings use each skin's `display_font` (plus `rune_font: res://fonts/NotoSansRunic-Regular.ttf` for `fjordfolk`).
6. **Hard legibility invariants (`UI_STYLE.md` §3):**
   - Text is always upright (no rotated panels or tilted text columns).
   - Decals (wax seals, portraits, ribbons, glyphs) occupy their own grid/flex cell and never overlap text.
   - Inner margin between frame rule/ornament and nearest text is **`>= 26 px` at 1080p** (all 13 shipped skins use `28..30 px`).
   - Panels grow or scroll at the largest text-size setting (`1.5x`, G-33); text never clips.
   - Body (`ink`) and secondary (`ink_muted`) contrast on `ground` (and `dark.rot_ground`) is **`>= 4.5:1`** WCAG 2.1.
   - Colour is never the sole signal: price states, awareness, quest status, and legality also carry a word, shape, or icon.
   - Diegetic surfaces come first (world price board, notice board, inn Chronicle Book); framed screens inspect or extend them.

### 1.2 Skin Ownership Table (`UI_STYLE.md` §2)

| Screen / Surface | Skin Resolver Rule | Fallback |
|---|---|---|
| Main Menu, Pause, Settings, HUD, Toasts | `neutral` | `neutral` |
| Dialogue | `speaker.culture_id` | `neutral` |
| Shop, Price Board, Market, Settlement, Counting House, Court Trial | `settlement.culture_id` | `neutral` |
| Chronicle Book, Book Reader, Letter, Notice Board sheet | `document.writer_culture_id` | `settlement.culture_id` → `neutral` |
| Inventory satchel, Journal, Local/World Map, Character sheet | `player_slot.origin_culture_id` | `hearthfolk` → `neutral` |
| Item Card / Hanging Maker's Tag | `item.craft_spec["culture"]` (maker's culture) | `player_slot.origin_culture_id` → `neutral` |
| Arrival News Digest | `destination_settlement.culture_id` | `neutral` |
| Dungeon, Crypt, Gallows, Plague Pit, Rot Site override | `dark` (swapping `ground` → `rot_ground` in rot/blight sites) | `dark` |
| Magic School Glyphs | Shared glyph colours from `data/themes/fantasy/magic/schools.json` (never recoloured by skin) | — |

### 1.3 Cross-Cutting Contracts (All Screens)

- **Multiplayer per-slot isolation (`MULTIPLAYER_READY.md`):**
  - Every screen node stores `var player_slot: int = 0` and binds to one local player slot; there are zero global `Player` singletons.
  - Screens **read** via read-only view APIs (`chronicle.view()`, `ItemLedger.slot_state(slot)`, `PlayerQuestLog.get_slot_state(slot)`, `ValleySurfaces.player_state(slot)`, `TravelSim.get_slot_state(slot)`).
  - Screens **mutate** exclusively by emitting a `GameCommand` onto `CommandBus` (`actor_id`, `op`, `args`, `player_slot`, monotonic `client_seq`), or updating local-only client prefs (`player_prefs.gd`).
  - Actions that compress shared world time (sleep, day labour clock skip, fast travel) auto-apply in single-player and open a per-slot agreement banner (`agree_compression`) when 2+ slots are active (`MULTIPLAYER_READY.md` Rule 8).
- **InputMap actions (stubbed to reconcile with `JOB-031` `data/input/actions.json`):**
  - Every screen listens to named `InputMap` actions (never raw `KEY_*` checks outside the input layer). Action IDs below marked `[stub: JOB-031]` reconcile cleanly once `data/input/actions.json` lands.
  - Every framed modal closes on `ui_cancel` (`Esc`) or its own toggle action, releases mouse capture while open, hides 3D world prompts and floating barks behind it (`inn_hud.gd` `world_prompts(false)`), and supports full keyboard/gamepad focus traversal (`Tab` / D-pad / L1-R1 tabs, `Enter` / South button confirm, `Esc` / East button back).
- **Accessibility & text scaling (G-33):**
  - All font sizes scale from viewport height (`body = clamp(vs.y / 48, 13, 34)` and `dialogue = clamp(vs.y / 40, 15, 42)`) multiplied by the per-player `ui.text_scale` preference (`1.0`..`1.5`).
  - Every scrollable list/body sits inside a `ScrollContainer` with mouse-wheel and stick/PageUp/PageDown support so text never clips at `1.5x`.
  - When `accessibility.colourblind_cues` is on, every status tint also renders a high-contrast badge glyph (`▲ Dear`, `▼ Cheap`, `● Fair`, `✓ Done`, `✕ Failed`, `⊘ Moot`, `◉ Seen`).
- **Localisation string keys (G-35):**
  - Every static UI heading, column label, button, tab, and empty/error message resolves through a key table `ui.<screen>.<token>` (English defaults shipped in v1; grammar tokens for generated text stay in `data/themes/fantasy/`).

---

## 2. Skin Data Contract & Palette Matrix

### 2.1 Skin JSON Schema (`data/themes/fantasy/ui/<skin>.json`)

Every skin file uses `format: "realm-ui-skin/1"`, UTF-8 without BOM, and structured `material` objects (`{kind, grain, noise_opacity}`) so `UiSkin` gets its Godot `StyleBoxTexture` noise parameters directly while keeping `tools/datalint/datalint.py` at 0 warnings (avoiding R104's MatterSim string check on bare `"material"` strings).

Required fields:
- `id` (`string`, matches filename stem), `display_name` (`string`), `scope` (`"culture" | "neutral" | "dark"`), `register` (`"whimsical" | "regal" | "dark"`).
- Colour slots `ground`, `ink`, `ink_muted`, `accent`, `metal` (plus `rot_ground` on `dark.json`): each `{ "group": "<palette_group>", "shade_index": <int>, "hex": "#rrggbb" }`, verified against `game/world/voxel_palette.gd` and `data/cultures/_shared.json -> requested_palette.groups`.
- `material`: `{ "kind": "vellum|leather|plank|slate|plaster|weave|stone|ledger", "grain": "grain|fibre|mottle|stone|chalk", "noise_opacity": 0.0..0.25 }`.
- `frame_kind`: `"double_rule" | "knotwork" | "meander" | "stitched" | "stepped" | "scavenged"`, `corner_ornament` (`string`), `radius` (`0..4` int px), `margin_px` (`>= 26` int px), `upright_text` (`true`).
- Fonts: `display_font`, `body_font` (`res://fonts/EBGaramond-Regular.ttf`), `body_font_italic`, `body_font_semibold`, `label_font` (`res://fonts/Cinzel-Regular.ttf`), plus `rune_font` (required on `fjordfolk`) and `scavenged_frames` (required on `goblin_warren`).

### 2.2 Godot `UiSkin` Helper Contract (PC Implementation Target: `game/ui/ui_skin.gd`)

```gdscript
class_name UiSkin
extends RefCounted

static func load_skin(skin_id: String) -> Dictionary       # loads data/themes/fantasy/ui/<skin_id>.json; falls back to "neutral"
static func resolve_skin_id(context: Dictionary) -> String # applies §1.2 ownership table & dark-place override
static func build_theme(skin_id: String, text_scale := 1.0, rot_site := false) -> Theme
```

- `build_theme()` constructs a cached Godot `Theme` using `StyleBoxTexture` (nine-slice frame matching `frame_kind` + low-opacity tiling noise matching `material.grain` / `noise_opacity`, content margins `>= margin_px`, `corner_radius <= radius`), `FontFile` resources from `res://fonts/`, and exact sRGB colours from the JSON.
- Switching screens or speakers swaps only the `Control.theme` (never layout geometry, focus order, or keybinds).

### 2.3 Verified 13-Skin Palette & WCAG 2.1 Contrast Matrix

All 13 skins pass `tools/ui_skin_lint/ui_skin_lint.py --strict` with **0 errors, 0 warnings** (every `ink`, `ink_muted`, and `accent` exceeds 4.5:1 AA; all 11 culture skins draw exclusively from their own `data/cultures/<id>.json` palette groups):

| Skin ID | Register | Material (`grain`) | Frame | Ground | Ink | Ink CR | Muted CR | Accent CR | Display Font |
|---|---|---|---|---|---|---:|---:|---:|---|
| `neutral` | regal | leather (`mottle`) | `double_rule` | `char[2]` `#120e0b` | `white[0]` `#ece4d4` | **15.20:1** | 9.91:1 | 10.15:1 | Cinzel |
| `dark` | dark | stone (`stone`) | `double_rule` | `dwater[0]` `#1a2a28` *(rot: `corrupt[2]` `#2a1430`)* | `chalk[0]` `#d8d4c8` | **10.08:1** *(rot: 11.42:1)* | 6.83:1 *(rot: 7.73:1)* | 12.06:1 *(rot: 13.66:1)* | Cinzel |
| `canopy_kin` | whimsical | weave (`fibre`) | `stepped` | `undyed[0]` `#cfc2a4` | `indigo[3]` `#141a36` | **9.67:1** | 8.29:1 | 5.39:1 | Aboreto |
| `clanfolk` | whimsical | weave (`fibre`) | `knotwork` | `moss_dye[3]` `#30381c` | `linen[0]` `#e2d6ba` | **8.52:1** | 6.97:1 | 6.50:1 | Uncial Antiqua |
| `fenfolk` | dark | ledger (`fibre`) | `double_rule` | `linen[0]` `#e2d6ba` | `black[2]` `#171412` | **12.71:1** | 6.85:1 | 5.16:1 | Grenze |
| `fjordfolk` | regal | plank (`grain`) | `knotwork` | `tar[1]` `#221e1a` | `linen[0]` `#e2d6ba` | **11.48:1** | 9.38:1 | 5.13:1 | Pirata One *(+ Noto Sans Runic)* |
| `forgefolk` | dark | stone (`stone`) | `stepped` | `black[2]` `#171412` | `fur[0]` `#e8dccc` | **13.57:1** | 7.16:1 | 5.29:1 | Germania One |
| `goblin_warren` | dark | leather (`grain`) | `scavenged` | `rag[3]` `#24221a` | `gold[3]` `#f8e08a` | **12.15:1** | 8.44:1 | 8.42:1 | Grenze Gotisch |
| `hearthfolk` | whimsical | vellum (`fibre`) | `double_rule` | `linen[0]` `#e2d6ba` | `black[1]` `#221e1a` | **11.48:1** | 10.69:1 | 6.67:1 | IM Fell English SC |
| `hedgefolk` | whimsical | vellum (`mottle`) | `stitched` | `plum[3]` `#341c30` | `linen[0]` `#e2d6ba` | **10.75:1** | 8.00:1 | 5.98:1 | Almendra |
| `imperial` | regal | plaster (`mottle`) | `meander` | `whitewash[0]` `#ece4d2` | `black[1]` `#221e1a` | **13.08:1** | 12.18:1 | 5.47:1 | Cinzel |
| `steppe_riders` | whimsical | weave (`fibre`) | `stitched` | `undyed[0]` `#cfc2a4` | `black[2]` `#171412` | **10.40:1** | 8.74:1 | 6.16:1 | Kelly Slab |
| `wellfolk` | regal | plaster (`mottle`) | `stepped` | `indigo[2]` `#1e264c` | `linen[0]` `#e2d6ba` | **10.13:1** | 8.29:1 | 7.68:1 | Reem Kufi |

---

## 3. Primary Player Screens (Full Implementation Specs)

### 3.1 Inventory & Equipment (`G-30`)

- **Mockup reference:** `docs/ui-mockups/inventory.html`
- **Skin owner:** Left satchel & equipment rack wear **`player_slot.origin_culture_id`**; right-hand hanging **Maker's Tag (Item Card)** wears **`item.craft_spec["culture"]`** (maker's culture, falling back to origin culture for uncrafted/commodity items).
- **Godot target:** `game/ui/inventory_screen.gd` (replaces no existing screen; lands in Integration Step 3/5).

#### Layout Skeleton (1080p baseline, `>= 28 px` frame margins)

```text
+---------------------------------------------------+  +-------------------------------+
| [SATCHEL & EQUIPMENT — Origin Skin]               |  | [MAKER'S TAG — Maker Skin]    |
| Header: "Satchel and Belt" | Coin (wt) | Load bar |  | Eyelet + Maker Culture Label  |
| Tabs: [ Pack | Equipped (Body Zones) | Stash/Bags]|  | Item Display Name (display)   |
|---------------------------------------------------|  | Process / Provenance italic   |
| Pack tab: Container selector (Pack / Pouch /      |  |-------------------------------|
|   Salt Box / Saddlebag) + Vol (L) & Cap (kg) bars |  | Material Axes Bars (4 rows):  |
|   6-col recessed icon grid (48 px line icons,     |  |  Hardness / Toughness / Edge  |
|   stack badge, condition pip, stolen tag icon)    |  |  / Sanctity or Flavour/Potency|
| Equipped tab: Body-zone paper-doll list           |  | Stats 2x2: Damage / Weight    |
|   Hands (main/off), Back (2), Belt (2),           |  |  Durability / Quality band    |
|   Head/Torso/Arms/Hands/Legs/Feet (under/mid/over)|  | Quirks (bold name + italic)   |
|   Cloak (2), Rings (2), Neck                      |  | Provenance History (scroll)   |
|---------------------------------------------------|  | Wax Seal (maker initials) +   |
| Belt Quick-Bar (4 recessed slots, keys 1-4 quick) |  |  Condition badge (Sound/Worn) |
| Footer Actions: Equip | Store | Use | Drop | Name |  | [Stolen / Promoted badges]    |
+---------------------------------------------------+  +-------------------------------+
```

#### Data Fields & Model Sources

| UI Slot | Field / Expression | Source Script & Path |
|---|---|---|
| Purse & Letters of Credit | `slot_state["coin"]` (coin weight per G-56) + `M8EconomySiege.letters_of_credit` (weightless items) | `spikes/m5_crafting/crafting/item_ledger.gd`, `spikes/m8_scale_travel/civic/m8_economy_siege.gd` |
| Encumbrance & Load | `slot_state["encumbrance_kg"]`, `slot_state["load_frac"]`, `CARRY_CAPACITY_KG` (40.0 kg base + mount `saddlebag_cap_kg`) | `item_ledger.gd` (`_recompute_encumbrance`), `spikes/m8_scale_travel/travel/travel_sim.gd` |
| Containers | `slot_state["containers"][cid]` (`type_id`, `volume_l`, `max_kg`, `flags`, `depth` <= 2, `item_ids[]`) | `item_ledger.gd` (`MAX_CONTAINER_DEPTH = 2`), `data/crafting/inventory.json` |
| Equipment slots | `slot_state["equipment"]` across all 25 `EQUIP_SLOTS` (`main_hand`, `off_hand`, `back_0..1`, `belt_0..1`, `ring_0..1`, `neck`, `head/torso/arms/hands/legs/feet/cloak` layers) | `item_ledger.gd` lines 15–41 |
| Commodity stacks | `slot_state["commodities"][stack_key]` (`id`, `count`, `freshness_state`, `quality_band`, `unit_kg`) | `item_ledger.gd` |
| Item Card header | `item.display_name`, `item.custom_name`, `item.process_summary`, `item.maker_name`, `item.origin_settlement`, `item.crafted_year`, maker skin `item.craft_spec["culture"]` | `spikes/m5_crafting/crafting/item_model.gd` |
| Item Card stats | `item.craft_profile["stats"]` (`quality`, `band`, damage, `durability_hits`), `item.effective_weight_kg()` (wet soak increase via `matter_props.porosity`), `item.volume_l`, `item.bulky` (> 1.2 m) | `item_model.gd`, `spikes/m5_crafting/crafting/craft_profile.gd` |
| Item Condition & Flags | `item.condition` (`state`: `sound|worn|damaged|broken`, `durability_hits`/`max_durability_hits`, `corrosion_steps`, `corrosion_material`, `soak`, `burned`, `freshness`), `item.is_stolen()`, `item.promoted`, `item.quirks[]`, `item.history[]` | `item_model.gd` |

- **Commands emitted (`CommandBus` / `ItemLedger.submit_command`):** `equip_item`, `unequip_item`, `store_in_container`, `remove_from_container`, `add_container`, `name_item`, `transfer_item`, `drop_item` *(note: reconcile `equip_item` vs `equip` in Integration Step 3 per `docs/INTEGRATION_PLAN.md` §3)*.
- **Default keys `[stub: JOB-031]`:** `ui_inventory` (`I` / `Tab`), `ui_accept` (`Enter` / `E` equip/use), `ui_secondary` (`R` store/move), `ui_drop` (`X` drop with confirm if `promoted`), `ui_rename` (`N` name item), `ui_cancel` (`Esc`), quick-belt slots `1..4` in world context.
- **Multiplayer rule:** Strictly keyed by `player_slot`. Giving an item to another player or companion emits `transfer_item(from_slot, to_slot, item_id, price_cp)`; transferring a `fine`/`masterwork`/quirked item triggers bounded promotion (`promoted_cap = 64` per slot).
- **Accessibility, Empty & Error States:**
  - Empty satchel: `"Your satchel holds nothing but lint and road dust."` (`ui.inv.empty_pack`); Maker's Tag shows resting prompt `"Select an item to read its mark and history."` (`ui.inv.empty_tag`).
  - Over-encumbrance (`load_frac > 1.0`): bar turns accent-warn + explicit label `"Overloaded — movement slowed"` (never colour-only).
  - Wet load shift: displays `"1.42 kg (soaked +0.22 kg)"` when `condition.soak > 0`.
  - Bulky error (`item.bulky == true` dragged into pack/pouch): inline toast `"Too long for a pack (>1.2 m) — sling on Back slot."` (`ui.inv.err_bulky`).
  - Volume/weight exceeded or nesting depth >= 2: inline error citing exact `used / max` numbers from `ItemLedger` error payload.
  - Stolen item (`is_stolen() == true`): explicit tag icon + word `"Stolen"` (warns before selling to honest merchants).
  - Broken item (`state == "broken"`): explicit cracked icon + `"Broken — must be reforged, cannot be repaired."`

#### String Keys (G-35)

`ui.inv.title`, `ui.inv.tab_pack`, `ui.inv.tab_equipped`, `ui.inv.tab_stash`, `ui.inv.belt_heading`, `ui.inv.load_label`, `ui.inv.coin_label`, `ui.inv.tag_heading`, `ui.inv.stat_damage`, `ui.inv.stat_weight`, `ui.inv.stat_durability`, `ui.inv.stat_quality`, `ui.inv.condition_sound`, `ui.inv.condition_worn`, `ui.inv.condition_damaged`, `ui.inv.condition_broken`, `ui.inv.badge_stolen`, `ui.inv.badge_promoted`, `ui.inv.badge_bulky`, `ui.inv.btn_equip`, `ui.inv.btn_unequip`, `ui.inv.btn_store`, `ui.inv.btn_drop`, `ui.inv.btn_name`, `ui.inv.empty_pack`, `ui.inv.empty_tag`, `ui.inv.err_bulky`, `ui.inv.err_full`, `ui.inv.err_nest_depth`.

---

### 3.2 Journal, Quest Log, Rumours & Legend (`G-31`)

- **Mockup reference:** `docs/ui-mockups/journal.html`
- **Skin owner:** **`player_slot.origin_culture_id`** (open two-page bound book with leather cover edge, silk bookmark ribbon, and cloth hint-level tabs protruding from the right edge).
- **Godot target:** `game/ui/journal_screen.gd` (lands in Integration Step 2/3).

#### Layout Skeleton (Open Book Spread, `>= 28 px` page margins)

```text
+-----------------------------------+-----------------------------------+-----+
| [LEFT PAGE — List & Sections]     | [RIGHT PAGE — Selected Entry]     |TABS |
| Drop-cap Title: "Things Owed"     | [Ribbon in reserved top-right]    |[Full|
| Subtabs: [Quests|Rumours|Notices  | Entry Title (display font)        |     |
|           |Legend]                | Giver & Place italic subtitle     |[Lght|
|-----------------------------------|-----------------------------------|     |
| ACTIVE SITUATIONS (pinned first): | Drop-cap plea / opening line      |[None|
|  [Pin] Title · Place · N days     |                                   |     |
|        Urgency badge (Calm/Press/ | "WHAT YOU KNOW" (filtered by      |     |
|        Urgent) + clock bar        |   hint level: Full / Light / None)|     |
|-----------------------------------|  - Facts with source & confidence |     |
| SETTLED, ONE WAY OR ANOTHER:      |  - Active complication callout    |     |
|  [✓] Completed title              |  - Moot / Failed closure line     |     |
|  [⊘] Moot (resolved without you)  |-----------------------------------|     |
|  [✕] Failed (struck through)      | Wax Seal + "Why?" causal chain    |     |
|                                   |   button + [Pin] / [Show on Map]  |     |
+-----------------------------------+-----------------------------------+-----+
```

#### Hint-Level Behaviour (`quests.journal_hints` / Right-Edge Cloth Tabs)

| Tab | What Right Page Shows | Map Pin Behaviour |
|---|---|---|
| **Full** | Plea, clock (`days_remaining`), giver, every known Fact, active complication, explicit objective summary, and map target pin. | Shows exact settlement/POI pin for known target. |
| **Light** | Plea, clock, and **only** Facts someone actually told you or you witnessed (with source attribution); no synthetic objective arrow. | Shows approximate rumour pin with `?` + confidence %. |
| **None** | Only the giver's plea, settlement name, and days remaining on the clock. | No automatic quest pins (player places manual pins). |

#### Data Fields & Model Sources

| UI Slot | Field / Expression | Source Script & Path |
|---|---|---|
| Active & Settled Quests | `PlayerQuestLog.get_entries(slot)` (`quest_id`, `situation_id`, `quest_kind`, `situation_kind`, `settlement_name`, `title`, `objective`, `giver_name`, `status` [`active\|completed\|failed\|moot`], `days_remaining`, `urgency_tier`, `clock_kind`, `complication_note`, `moot_cause`, `moot_line`, `outcome_note`, `why[]`, `player_linked`, `resolved_by_slot`, `notes[]`) | `spikes/m4_quests/quests/player_quest_log.gd`, `spikes/m4_quests/quests/quest_director.gd` |
| Pinned Quest | `PlayerQuestLog.get_pinned_quest_id(slot)` / `pin_quest(slot, quest_id)` | `player_quest_log.gd` |
| Rumours Subtab | `PlayerQuestLog.get_rumors(slot)` (`rumor_id`, `situation_id`, `settlement_id`, `tick`, `text`) + hop/certainty metadata | `player_quest_log.gd`, `data/surfacing/channels.json` |
| Notices & Deeds Log | Seen `now` and `next_visit` feed items + `ValleySurfaces.player_state(slot)["journal"]` (`tick`, `hour`, `kind`, `title`, `body`) | `spikes/m4_dungeon/surfaces/valley_surfaces.gd`, `docs/SURFACING.md` §6 |
| Legend & Why? Subtab | `ChronicleView.worldline(event_id)` (all player-linked deeds & ripples) + `ChronicleView.why(event_id)` causal ancestor chain | `spikes/m4_quests/ui/chronicle_book.gd`, `ChronicleView` |

- **Commands emitted:** `pin_quest` (per-slot UI command), `set_journal_hints` (local per-player pref), `add_journal` (manual player note via `ValleySurfaces`).
- **Default keys `[stub: JOB-031]`:** `ui_journal` (`J`), `ui_tab_prev`/`ui_tab_next` (`[` / `]`, `LB`/`RB`), `ui_pin` (`P`), `ui_why` (`W` expand Why? tree), `ui_map_jump` (`M` centre map on selected settlement), `ui_cancel` (`Esc`).
- **Multiplayer rule:** Every quest subscription, pin, rumour list, notice history, and Legend page is strictly per `player_slot`. When Slot 0 resolves a shared Situation without `shared_party_credit`, Slot 1's entry cleanly transitions to `moot` (`"Resolved by <actor> (Slot 0)"`, `player_quest_log.gd` lines 234–239).
- **Accessibility, Empty & Error States:**
  - Status never relies on colour alone: Active uses clock hourglass + `"N days left"`, Completed uses `✓` + `"Settled"`, Moot uses `⊘` + `"Resolved without you"`, Failed uses `✕` + strikethrough + `"Too late"`.
  - Empty active list: `"Nothing is owed of you yet. Listen at the hearth or check the gate board."` (`ui.journal.empty_active`).
  - Empty rumours: `"No whispers have reached your ears."` (`ui.journal.empty_rumours`).
  - Empty Legend: `"Your name is not yet in the realm's memory."` (`ui.journal.empty_legend`).
  - Missing `why()` chain (early tick): hides arrow subtree and prints `"First link in the chain."` (`ui.journal.why_root`).

#### String Keys (G-35)

`ui.journal.title`, `ui.journal.tab_quests`, `ui.journal.tab_rumours`, `ui.journal.tab_notices`, `ui.journal.tab_legend`, `ui.journal.hint_full`, `ui.journal.hint_light`, `ui.journal.hint_none`, `ui.journal.sec_active`, `ui.journal.sec_settled`, `ui.journal.sec_what_you_know`, `ui.journal.status_active`, `ui.journal.status_completed`, `ui.journal.status_moot`, `ui.journal.status_failed`, `ui.journal.btn_pin`, `ui.journal.btn_unpin`, `ui.journal.btn_why`, `ui.journal.btn_show_map`, `ui.journal.empty_active`, `ui.journal.empty_rumours`, `ui.journal.empty_legend`, `ui.journal.why_root`.

---

### 3.3 Local & World Map, Discovery, Fast Travel & Ferries (`G-10`, `G-29`)

- **Skin owner:** **`player_slot.origin_culture_id`** cartographic frame for overworld/settlement maps; switches to **`dark`** skin when inspecting a dungeon/crypt local map.
- **Godot target:** `game/ui/map_screen.gd` (Local Map in Integration Step 2; World Map & Fast Travel in Step 6).

#### Layout Skeleton

```text
+--------------------------------------------------+  +----------------------------+
| [CARTOGRAPHIC CANVAS — Origin / Dark Skin]       |  | [INSPECTOR & TRAVEL PANEL] |
| Mode bar: [ Local | World ]                      |  | Selected Place / Pin Name  |
| Layer toggles (World): [Political|Terrain|Prov.] |  | Biome, Realm, Culture,     |
|--------------------------------------------------|  |  Latest Known Fact Date    |
|  Fog-of-war Parchment Canvas                     |  |----------------------------|
|  - Discovered tiles & road edges (inked)         |  | ROUTE & FAST TRAVEL CARD:  |
|  - Settlements (tier icon + culture silhouette)  |  |  Distance (km) & Hops      |
|  - Ferry piers (anchor icon + open/closed badge) |  |  ETA (days / hours)        |
|  - Player marker (slot colour + compass needle)  |  |  Mode: Foot / Mount (breed,|
|  - Fact/Rumour pins ("? Lair — 60% sure")        |  |   gait, stamina) + Escort  |
|  - Manual player pins                            |  |  Ferry Fare (coin)         |
|                                                  |  |  Road Danger (word+icon)   |
|  [Compass Rose in reserved bottom-left cell]     |  |  [Travel Here] [Board Ferry|
|  [Scale Bar in reserved bottom-right cell]       |  |  [Add / Remove Pin]        |
+--------------------------------------------------+  +----------------------------+
```

#### Data Fields & Model Sources

| UI Slot | Field / Expression | Source Script & Path |
|---|---|---|
| Local discovered tiles | `ValleySurfaces.player_state(slot)["map_discovered"]` (`Vector2i -> tile_kind`) | `spikes/m4_dungeon/surfaces/valley_surfaces.gd` |
| Manual & Fact Pins | `ValleySurfaces.player_state(slot)["map_pins"]` (`pos`, `label`, `confidence` 0..100) + Chronicle Fact knowledge | `valley_surfaces.gd`, `docs/GAPS.md` G-29 |
| World Grid & Settlements | `WorldSilhouettes` (`world_size_m = 4000.0`, `map_width/height = 256`, `realms`, `provinces`, `settlements[id]` `{name, biome_id, biome_name, tier, archetype, has_walls, has_counting_house}`, `road_edges[]`) | `spikes/m8_scale_travel/scale/world_silhouettes.gd` |
| Map Layer Modes | `M6WatchMode.MAP_MODE_POLITICAL` (0), `TERRAIN` (1), `PROVINCES` (2) | `spikes/m6_new_game/new_game/watch_mode.gd` |
| Route, Mount & Speed | `WorldSilhouettes.find_route(origin, dest, allow_ferry, closed_ferries)` (`road_distance_m`, `ferry_distance_m`, `total_distance_m`, `total_fare_coin`, `hops`, `ferry_ids`); `TravelSim.get_slot_state(slot)` (`mounted_id`, `owned_mounts`, `gait`, `current_speed_mps(slot)`) | `world_silhouettes.gd`, `spikes/m8_scale_travel/travel/travel_sim.gd` |
| Ferry Status & Closures | `TravelSim.ferries[fid]` (`waterway_name`, `fare_coin`, `open_hour = 6`, `close_hour = 20`, `crossing_minutes`, `weather`, `siege_closed`) + `is_ferry_open()` + `M8EconomySiege.get_besieged_settlement_map()` | `travel_sim.gd`, `spikes/m8_scale_travel/civic/m8_economy_siege.gd` |
| Fast Travel Mode & Result | World knob `travel.fast_travel` (`off | roads | anywhere`); `TravelSim.fast_travel()` returning `travel_ticks`, `encounter` (`kind`, `outcome`, `coin_delta`, `delay_min`, `summary`), and `news_on_arrival` | `data/config/schema.json`, `travel_sim.gd` |

- **Commands emitted:** `discover_tile`, `add_map_pin`, `remove_map_pin`, `fast_travel`, `board_ferry`, `mount_up`, `dismount`, `set_gait`, `agree_compression` (multiplayer Rule 8).
- **Default keys `[stub: JOB-031]`:** `ui_map` (`M`), pan `WASD`/arrows/drag, zoom scroll/`+`/`-`, `ui_map_pin` (`P`), `ui_map_layer` (`L`), `ui_travel_confirm` (`Enter`), `ui_cancel` (`Esc`).
- **Multiplayer rule:** Fog-of-war, discovered tiles, rumour pins, and bought maps are strictly per `player_slot` (G-29 / MULTIPLAYER_READY Rule 9). When 2+ slots are active, `fast_travel` opens a time-compression agreement banner (`agree_compression`) before advancing shared `Chronicle` ticks; in single-player it advances immediately and opens the Encounter summary (if interrupted) followed by the Arrival News Digest (§3.6).
- **Accessibility, Empty & Error States:**
  - Unexplored area: quiet parchment/ink crosshatch with `"Uncharted — travel, ask for rumours, or buy a chart."` (`ui.map.uncharted`).
  - Rumour pin (`confidence < 100`): dashed ring + `?` icon + `"Rumuored (~60%)"`; stale bought map pin shows `"Charted Yr 208 — may be outdated."`
  - Fast travel disabled (`travel.fast_travel == "off"`): button disabled with reason `"Fast travel is off in this world's rules."` (`ui.map.err_ft_off`).
  - Already at destination: `"You are already here."` (`ui.map.err_same_place`).
  - Insufficient coin for ferry fares: `"Need %d copper for ferry fares (purse: %d)."` (`ui.map.err_fare`).
  - Ferry closed: explicit icon + reason (`storm_closure`: `"Ferry halted by storm"`, `siege_closure`: `"Crossing shut under siege"`, `outside_schedule_hours`: `"Ferries run 06:00–20:00"`).
  - Unreachable destination (e.g. island with all ferries closed): `"No open road or ferry route."` (`ui.map.err_unreachable`).
  - Road encounter interrupt card: shows encounter summary, mount/escort effect, and choice buttons (e.g., avoid/outrun check vs pay/confront) before completing arrival.

#### String Keys (G-35)

`ui.map.title_local`, `ui.map.title_world`, `ui.map.layer_political`, `ui.map.layer_terrain`, `ui.map.layer_provinces`, `ui.map.uncharted`, `ui.map.route_distance`, `ui.map.route_eta`, `ui.map.route_fare`, `ui.map.route_danger`, `ui.map.ferry_open`, `ui.map.ferry_storm`, `ui.map.ferry_siege`, `ui.map.ferry_night`, `ui.map.btn_travel`, `ui.map.btn_ferry`, `ui.map.btn_add_pin`, `ui.map.btn_del_pin`, `ui.map.err_ft_off`, `ui.map.err_same_place`, `ui.map.err_fare`, `ui.map.err_unreachable`, `ui.map.mp_vote_wait`.

---

### 3.4 Shop, Market & Price Board (`G-55`)

- **Mockup reference:** `docs/ui-mockups/market.html`
- **Skin owner:** **`settlement.culture_id`** — left board uses the **chalk-on-slate** treatment in a framed border for daily fluctuating prices (`material.kind = "slate"` sub-surface inside the town frame); right panel uses the town's culture skin (`plaster` / `plank` / `vellum` etc.) for the Merchant Licence, Trader voice, and Buy/Sell/Haggle ledger.
- **Godot target:** `game/ui/market_screen.gd` (M4 basic market in Integration Step 2; full merchant stock, stolen refusal & fence in Step 5).

#### Layout Skeleton

```text
+----------------------------------------------------+  +-----------------------------+
| [PRICE BOARD — Chalk Slate in Settlement Frame]    |  | [MERCHANT OFFICE — Town]    |
| Subtitle: "Market board · <Culture>"               |  | Licence Wax Seal + Realm    |
| Heading: "<Settlement Market Name>"                |  |  Policy badge (Open Market  |
| Date + Market Day banner (if is_market_day)        |  |  / Tolls / Guild Charter)   |
|----------------------------------------------------|  | Trader Quote & Proverb      |
| Columns: Good | Price | vs Usual | Why             |  | Merchant Purse: N copper    |
|  Grain         ▲ DEAR  [========|=== ] "Empty..."  |  | Player Purse:   N copper    |
|  Meat & fish   ● FAIR  [=====|      ]              |  |-----------------------------|
|  Timber        ● FAIR  [=====|      ]              |  | [Buy / Sell Basket]         |
|  Stone         ● FAIR  [==== |      ]              |  |  Mode: [Buy] [Sell]         |
|  Iron          ▲ DEAR  [=======|==  ] "Carts..."   |  |  Qty stepper (- 1 + Max)    |
|  Tools & arms  ● FAIR  [=====|      ]              |  |  Unit price & Total         |
|  Cloth         ▼ CHEAP [==   |      ] "Weavers..." |  |  [Trade]  [Haggle -> Dial.] |
|  Luxury        ▲ DEAR  [=========|= ] "Triumph..." |  |  (Fence badge if underworld)|
+----------------------------------------------------+  +-----------------------------+
```

#### Data Fields & Model Sources

| UI Slot | Field / Expression | Source Script & Path |
|---|---|---|
| 8-Good Live Price Board | `ChronicleView.prices(settlement_id)["goods"]`: `theme_id`, `base`, `price`, `price_smoothed`, `index_ratio`, `trend`, `band` (`cheap\|fair\|dear`), `stock`, `demand`, `last_shock_event` | `spikes/m4_quests/ui/chronicle_book.gd` lines 150–170, `ChronicleView` |
| "Why, says the board" | `ChronicleView.why(g["last_shock_event"])` first headline (blank if steady) | `ChronicleView` |
| Merchant Stock & Coin | `ValleySurfaces.market` (`settlement_id`, `merchant_coin`, `stock[good]`, `price_mult_bp[good]`, `buy_price(good)`, `sell_price(good)` at `SELL_RATIO_BP = 7500`) + merchant crafted `ItemModel[]` | `spikes/m4_dungeon/surfaces/valley_surfaces.gd`, `item_model.gd` |
| Market Day Modifier | `M8EconomySiege.compute_market_snapshot(settlement_id, sim_day)` (`is_market_day`, `stock_mult`, `caravan_count`, temporary luxury stalls) | `spikes/m8_scale_travel/civic/m8_economy_siege.gd` |
| Stolen Refusal / Fence | `ItemModel.is_stolen()` rejected by honest merchants; accepted at discount by fence (`UnderworldSim`) | `item_model.gd`, `spikes/m7_craft_crime/crime/underworld_sim.gd` |
| Haggling Handoff | Opens Dialogue haggle topic (`data/themes/fantasy/dialogue/haggle.json`) in speaker's culture skin; returns negotiated price multiplier | `game/dialogue/ui/dialogue_panel.gd` |

- **Commands emitted:** `market_buy` / `buy`, `market_sell` / `sell` *(reconcile `market_buy`/`market_sell` vs `buy`/`sell` per `docs/INTEGRATION_PLAN.md` §3)*, `haggle_start`.
- **Default keys `[stub: JOB-031]`:** `ui_interact` (`E` on price board or merchant), `ui_tab_toggle` (`Tab` Buy/Sell), `ui_qty_dec`/`ui_qty_inc` (`A`/`D` or `Left`/`Right`), `ui_accept` (`Enter` confirm trade), `ui_haggle` (`H`), `ui_cancel` (`Esc`).
- **Multiplayer rule:** Settlement stock and merchant purse are shared world state serialized through `CommandBus` (`arrival, player_slot, client_seq`); player purse, inventory, and active basket selection are strictly per `player_slot`. If Slot 0 buys the last 3 sacks of grain before Slot 1 confirms, Slot 1 receives a clean command rejection (`market short on grain`) and refreshes stock live.
- **Accessibility, Empty & Error States:**
  - Price band always pairs **symbol + uppercase word + midpoint bar**: `▲ DEAR` (`index_ratio >= 1.20`), `● FAIR`, `▼ CHEAP` (`index_ratio <= 0.85`).
  - Empty stock (`stock == 0`): row disabled with `"Out of stock"` (`ui.market.out_of_stock`).
  - Merchant broke (`merchant_coin < payout`): `"Merchant purse too low (%d copper left)."` (`ui.market.err_merchant_coin`).
  - Player short on coin: `"Need %d copper (you carry %d)."` (`ui.market.err_player_coin`).
  - Stolen item offered to honest trader: refusal bark + `"Honest merchants refuse goods bearing another's mark."` (`ui.market.err_stolen_refused`).
  - Siege/closed shop: `"Stalls shuttered while the settlement is under threat."` (`ui.market.closed`).

#### String Keys (G-35)

`ui.market.board_title`, `ui.market.col_good`, `ui.market.col_price`, `ui.market.col_usual`, `ui.market.col_why`, `ui.market.band_dear`, `ui.market.band_fair`, `ui.market.band_cheap`, `ui.market.office_heading`, `ui.market.licensed`, `ui.market.trader_says`, `ui.market.merchant_purse`, `ui.market.your_purse`, `ui.market.tab_buy`, `ui.market.tab_sell`, `ui.market.btn_trade`, `ui.market.btn_haggle`, `ui.market.market_day_banner`, `ui.market.out_of_stock`, `ui.market.err_merchant_coin`, `ui.market.err_player_coin`, `ui.market.err_stolen_refused`, `ui.market.closed`.

---

### 3.5 Settings & Accessibility (`G-33`, `G-34`)

- **Skin owner:** **`neutral`** (`data/themes/fantasy/ui/neutral.json`, regal dark walnut leather with brass double rule).
- **Godot target:** `game/ui/settings_screen.gd` (extends `game/scenes/inn/pause_menu.gd` and `game/scenes/inn/player_prefs.gd`, lands in Integration Step 1/4 and expands as `JOB-031`/`JOB-032` land).

#### Layout Skeleton

```text
+-----------------------------------------------------------------------------+
| [SETTINGS — Neutral Realm Skin]                       [Player Slot N badge] |
| Tabs: [ Gameplay | Controls | Audio | Display | Accessibility | Save/Host ] |
|-----------------------------------------------------------------------------|
| Left: Scrollable 2-col Prefs Grid         | Right: Live Preview Pane        |
|  - Setting Label + Scope pill (You|Host)  |  - Sample EB Garamond paragraph |
|  - Control (OptionButton / HSlider /      |    at active text_scale         |
|    Toggle / Keybind Capture Button)       |  - Caption & speaker-dir sample |
|  - Plain-English helper line              |  - Colour-blind cue preview     |
|                                           |    (▲ DEAR / ◉ SEEN / ✓ DONE)   |
|                                           |  - Gore copy sample (Off/Low/   |
|                                           |    Full, per magicdark.html)    |
|-----------------------------------------------------------------------------|
| Footer: [ Reset Tab to Defaults ]       [ Discard ]   [ Apply & Close (Esc)]|
+-----------------------------------------------------------------------------+
```

#### Data Fields & Model Sources (Reconciled with `player_prefs.gd` + `JOB-032` Stubs)

| Tab | Preferences & Defaults | Scope | Source |
|---|---|---|---|
| **Gameplay** | `combat.style` (`simple` \| `directional`), `camera` (`first_person` \| `third_person`), `content.gore` (`off` \| `low` \| `full`), `quests.journal_hints` (`full` \| `light` \| `none`) | `per_player` | `game/scenes/inn/player_prefs.gd` (live today), `JOB-032` `data/config/client_prefs.json` *(stub)* |
| **Controls** | `mouse_sensitivity` (`0.2..4.0`, default `1.0`), `controls.invert_y` (`bool`), per-action **Hold vs Toggle** (`heavy_attack`, `block`, `crouch`, `sprint`, `yield`), full InputMap keyboard & gamepad remapping (`JOB-031`), `combat.directional_assist` | `per_player` | `player_prefs.gd`, `player_controller.gd`, `JOB-031` `data/input/actions.json` *(stub)*, `JOB-032` *(stub)* |
| **Audio** | `audio.master`, `audio.music`, `audio.sfx`, `audio.voice`, `audio.ambience` (`0.0..1.0`) | `per_player` | `JOB-032` `client_prefs.json` *(stub)* |
| **Display** | `display.window_mode` (`fullscreen\|borderless\|windowed`), `display.fov` (`60..100`, default `68`/`72`), `display.render_distance` (kept, not shown: it changes nothing that is drawn), `display.head_bob` (`0.0..1.0`), `display.motion_reduction` (`bool`) | `per_player` | `JOB-032` `client_prefs.json` *(stub)*, `player_controller.gd` |
| **Accessibility** | `ui.text_scale` (`1.0..1.5`), `ui.scale` (`0.85..1.5`), `accessibility.subtitles` (`bool`), `accessibility.bark_captions` (`bool`, with speaker name & direction arrow), `accessibility.colourblind_cues` (`bool`), `accessibility.pause_anywhere` (`bool`, single-player) | `per_player` | `docs/GAPS.md` G-33, `JOB-032` *(stub)* |
| **Save / Host** | `save.autosave_slots` (`3`), `save.autosave_interval_min` (`15`), `save.autosave_min_gap_s` (`60`) | `host` | PR #29 `docs/SAVES.md` §6 Q8, `JOB-032` *(stub)* |

- **Commands emitted:** Local prefs save directly to `user://m2_prefs_<slot>.cfg` (or unified per-slot client prefs file). Only `combat.style` crosses into the simulation via `GameCommand(&"prefs", {"style": ...})` (`player_prefs.gd` line 4); host autosave settings write to the host's save policy config (never into deterministic world `KNOB` / `state_hash`).
- **Default keys `[stub: JOB-031]`:** Opened from Main Menu or Pause Menu (`Esc` → Settings); `Tab`/`Shift+Tab` switches tabs; `Esc` prompts if unsaved keybind capture is active, else applies and closes.
- **Multiplayer rule:** Every `per_player` setting is isolated to `player_slot` (changing Slot 0's FOV, gore, captions, or combat style never mutates Slot 1). Settings marked `scope: host` display a `"Host"` badge and are read-only for remote clients (`MULTIPLAYER_READY.md` Rule 10).
- **Accessibility, Empty & Error States:**
  - Keybind conflict in same context (`JOB-031`): inline warning `"Already bound to '<Action>' in <Context> — Swap or Cancel?"` (`ui.settings.err_key_clash`).
  - Unreadable/corrupt prefs file: falls back cleanly to schema defaults (as `player_prefs.gd` lines 29–35 already do) and displays a non-blocking notice `"Saved preferences reset to defaults."` (`ui.settings.warn_reset`).
  - Live Preview ensures `ui.text_scale = 1.5` never clips inside Settings itself (scroll container grows cleanly).

#### String Keys (G-35)

`ui.settings.title`, `ui.settings.tab_gameplay`, `ui.settings.tab_controls`, `ui.settings.tab_audio`, `ui.settings.tab_display`, `ui.settings.tab_accessibility`, `ui.settings.tab_save_host`, `ui.settings.scope_you`, `ui.settings.scope_host`, `ui.settings.preview_heading`, `ui.settings.btn_reset_tab`, `ui.settings.btn_discard`, `ui.settings.btn_apply`, `ui.settings.err_key_clash`, `ui.settings.warn_reset`, `ui.settings.host_readonly`.

---

### 3.6 Notice Feed: Toasts, Arrival Digest & Notice Board (`docs/SURFACING.md`)

Build **one** unified notice feed from `data/surfacing/channels.json` — never give individual systems bespoke popups (`docs/SURFACING.md` §"Building one notice feed").

- **Skin owners (3 visual surfaces fed by one controller `game/ui/notice_feed.gd`):**
  1. **On-Screen Toast (`on_screen_notice`, urgency `now`):** **`neutral`** skin (compact, quiet edge card matching HUD; never covers the crosshair, dialogue panel, or vital bars).
  2. **News on Arrival Digest (`news_on_arrival`, urgency `next_visit`):** **`destination_settlement.culture_id`** skin (sheet/broadsheet shown once upon entering a settlement after time away).
  3. **Notice Board Inspector (`notice_board`, urgency `next_visit` / `background`):** **`writer_or_settlement.culture_id`** skin (pinned sheets on wooden gate/market/tavern board; individual papers yellow/age as their Situation clock advances).

#### Layout Skeleton (Three Surfaces of One Feed)

```text
1. ON-SCREEN TOAST (Top-Right below clock, Neutral Skin, max 2 stacked)
+----------------------------------------------+
| [Icon]  "You were seen."              [x3]   |
|         Arson · Harrow Ford · [J: Journal]   |
+----------------------------------------------+

2. NEWS ON ARRIVAL DIGEST (Centred Sheet, Destination Culture Skin)
+--------------------------------------------------------+
| News since you left — <Destination Settlement>         |
| (At most 5 items: highest importance first;            |
|  player-linked items last with Worldline nudge line)   |
|  1. [Icon] Headline + Date            [Why?]           |
|  ...                                                   |
|  5. [Worldline Seal] Your deed ripple + nudge line     |
|                                       [Dismiss (Enter)]|
+--------------------------------------------------------+

3. NOTICE BOARD (Diegetic Board Inspector, Settlement/Writer Skin)
+--------------------------------------------------------+
| Gate Board · <Settlement>    [Active: N notices]       |
| +-----------------+ +-----------------+                |
| | [PROCLAMATION]  | | [WANTED / FINE] |  (yellowing    |
| | Tax / Policy    | | Likeness + Coin |   tint reflects|
| | (Clock: 6d)     | | [Tear Down]     |   clock age)   |
| +-----------------+ +-----------------+                |
| Selected Notice Full Text + Wax Seal + [Accept / Tear] |
+--------------------------------------------------------+
```

#### Data Fields & Model Sources

| Surface / Rule | Data Source | Source Script & Path |
|---|---|---|
| Routing table at boot | `deeds["deed.<DeedKind>"]`, `situations["<kind>"]["stages"]["<stage>" \| "closed"]`, `world_events["event.<EventKind>"]` → `channels[]`, `urgency` (`now\|next_visit\|background`), `toast_when`, `example` | `data/surfacing/channels.json`, `docs/SURFACING.md` |
| Event cursor | `Chronicle.events_since(slot_cursor, 0.0, false)` keyed per `player_slot` | `Chronicle` GDExtension |
| Toast rate-limit & merge | At most 1 new toast every 3.5 s; identical `(kind, place)` within 10 s merges with `×N` counter; falls back to `next_visit` queue if `toast_when` is false | `docs/SURFACING.md` §"Building one notice feed" |
| Arrival Digest | `TravelSim._compile_news_on_arrival()` (`news_inbox[]` per slot: `items[]` capped at 5, `category`, `date`, `headline`, `source`) + `dialogue/documents.json -> news_digest` | `spikes/m8_scale_travel/travel/travel_sim.gd`, `data/themes/fantasy/dialogue/documents.json` |
| Notice Board docs | Active `notice_board` Situations & proclamations + wanted posters (`ValleySurfaces.player_state(slot)["fines"]`, `bounty`, `wanted`), text from `themes/fantasy/quests/text_kinds.json` & `documents.json` | `valley_surfaces.gd`, `data/themes/fantasy/quests/text_kinds.json` |
| Journal Archive | Every `now` and `next_visit` item seen by `player_slot` appends to the Journal's Notices tab linked to `ChronicleView.why(event_id)` | `player_quest_log.gd`, `valley_surfaces.gd` |

- **Commands emitted:** `dismiss_arrival_digest` (local UI), `tear_down_notice` (routes through `CommandBus` as a potential `Vandalism` / `TamperNotice` deed if witnessed!), `accept_board_contract` (subscribes `player_slot` via `QuestDirector` / `PlayerQuestLog`).
- **Default keys `[stub: JOB-031]`:** `ui_interact` (`E` open diegetic Notice Board), `ui_accept` (`Enter` dismiss digest / read notice), `ui_tear_notice` (`T` tear down selected notice), `ui_why` (`W` open Why? chain), `ui_cancel` (`Esc`).
- **Multiplayer rule:** Event cursors, per-settlement `next_visit` queues, arrival inboxes, and toast rate-limiters are strictly keyed by `player_slot`. Tearing down a notice on a physical board is a world command so all slots see the empty nail.
- **Accessibility, Empty & Error States:**
  - Every toast carries category icon + short plain-English line (high contrast on `neutral` ground) and mirrors into `accessibility.bark_captions` if enabled.
  - Empty arrival queue (short absence, nothing major occurred): skip popup entirely — never show a blank digest; if invoked manually from Journal, show `"Quiet roads since you last passed this gate."` (`ui.notice.empty_digest`).
  - Empty notice board: `"Blank timber and old rust nails. Nothing is posted today."` (`ui.notice.empty_board`).
  - Missing theme text for a newly added EventKind or Situation stage: falls back cleanly to the `example` quoted text in `channels.json` (never prints raw token IDs like `chron.entry.Foo`).

#### String Keys (G-35)

`ui.notice.digest_title`, `ui.notice.board_title`, `ui.notice.worldline_nudge`, `ui.notice.tag_proclamation`, `ui.notice.tag_wanted`, `ui.notice.tag_bounty`, `ui.notice.tag_missing`, `ui.notice.btn_dismiss`, `ui.notice.btn_why`, `ui.notice.btn_tear_down`, `ui.notice.btn_accept`, `ui.notice.empty_digest`, `ui.notice.empty_board`, `ui.notice.open_journal_hint`.

---

## 4. Concise Contracts for All Remaining Screens (`UI_STYLE.md` §9)

### 4.1 Main Menu & New Game Wizard (`mainmenu.html`)
- **Skin:** `neutral` (dark walnut leather nav panel + brass double rules; vellum preset world card on right; dusk voxel panorama behind).
- **Flow (`docs/INTEGRATION_PLAN.md` Step 4):** Main Menu (`Continue`, `New World`, `Load a Chronicle`, `Settings`, `Leave the Realm`) → Theme (`fantasy`) → Preset (`old_empire`, etc.) → Basic Sliders & Schema-Generated Advanced Tab (275 knobs, live `Chronicle.create_with` / `get_rule_report` forecast) → Epoch Progress Bar → Start Mode (`Immerse now` vs `Watch & jump`) → Spawn Picker & Generated Background → World.
- **Data sources:** `spikes/m6_new_game/new_game/schema_config.gd` (`M6SchemaConfig`), `watch_mode.gd` (`M6WatchMode`), `spawn_picker.gd` (`M6SpawnPicker`), `data/config/schema.json`, `docs/SAVES.md` save bundle header.
- **Keys / States:** `Up`/`Down`/`Enter`/`Esc`; `Continue` disabled (hidden subtitle `"No chronicle saved yet"`) when save dir is empty; corrupt save shows readable quarantine notice without crashing (`docs/SAVES.md`).
- **String keys:** `ui.menu.continue`, `ui.menu.new_world`, `ui.menu.load`, `ui.menu.settings`, `ui.menu.quit`, `ui.menu.begin_here`, `ui.menu.no_save`, `ui.newgame.forecast`, `ui.newgame.watch`, `ui.newgame.immerse`.

### 4.2 Dialogue (`dialogue.html`)
- **Skin:** **`speaker.culture_id`** (binding PR #25 decision — overrides place culture when they differ).
- **Skeleton:** Left engraved portrait in gilt oval + brass place plaque; right tall speech column (`>= 28 px` margin, drop cap, speaker name in culture `display_font`, body in EB Garamond, italic tell/emote line in reserved flex row, 2-column topic grid, Trade/Haggle/Attitude verbs & Take your leave footer).
- **Data source:** `game/dialogue/ui/dialogue_panel.gd` (`DialoguePanel.show_response(resp)` with `resp.npc`, `resp.speaker`, `resp.speaker_culture`, `resp.lines[]`, `resp.menu[]`, `resp.closed`), emits `GameCommand(&"dialogue_choice", {npc, choice})`.
- **Keys / States:** `1..9` pick choice, `Esc`/`Tab` farewell; auto-closes cleanly 2 s after `resp.closed == true`; empty topic list displays `"Take your leave."` only.
- **String keys:** `ui.dial.ask_about`, `ui.dial.btn_trade`, `ui.dial.btn_haggle`, `ui.dial.btn_leave`, `ui.dial.attitude_label`.

### 4.3 HUD & Pause Menu (`inn_hud.gd`, `pause_menu.gd`)
- **Skin:** **`neutral`** (calm minimal framing; HUD never intrudes on the voxel world).
- **HUD slots:** Bottom-left Health / Stamina / Will bars + `wet_cold`/`full` needs badges (`NeedsSim`: `wetness`, `cold`, `shivering`, `stamina_regen_mult` with droplet/frost icons + text); bottom-centre stealth awareness eye (`unaware` closed / `suspicious` half / `seen` open + word, G-14/G-33) + selected spell/stance/style pill; top-centre quiet compass strip; top-right clock & settlement name; top-left pinned opening hook + fading bark/caption log; centre crosshair & contextual interaction prompt (`E Talk`, `T Pickpocket`, `E Open`).
- **Pause slots:** Centred `neutral` panel: `Resume`, `Save Chronicle`, `Load Chronicle`, `Settings`, `Rest / Time Compression`, `Controls Help (F1)`, `Return to Main Menu`, `Quit`. Pauses scene tree in single-player; in multiplayer displays `"Multiplayer session — world continues while menu is open"` (`MULTIPLAYER_READY.md` Rule 8).
- **Data sources:** `game/scenes/inn/inn_hud.gd`, `game/scenes/inn/pause_menu.gd`, `spikes/m4_dungeon/surfaces/needs_sim.gd`, `RigActor.vitals`.
- **String keys:** `ui.hud.health`, `ui.hud.stamina`, `ui.hud.will`, `ui.hud.cold`, `ui.hud.wet`, `ui.hud.aware_unaware`, `ui.hud.aware_suspicious`, `ui.hud.aware_seen`, `ui.pause.title`, `ui.pause.resume`, `ui.pause.save`, `ui.pause.load`, `ui.pause.settings`, `ui.pause.rest`, `ui.pause.quit`.

### 4.4 Settlement Overview (`settlement.html`)
- **Skin:** **`settlement.culture_id`** (woven tapestry / banner presentation with stepped/culture border and reserved top-right emblem cell).
- **Skeleton:** Title (`settlement_name`), ruler & government subtitle, settlement identity tagline, culture divider, 3-column grid: (1) **This Week** (market day, weekly rite, night watch, next holiday) + **Magic Law** (with icon+word: `free` / `licensed` / `feared` / `banned`), (2) **People of Note** (local notables with active quest hook or epithet + local greeting), (3) **Storehouses** (8-good fill bars + Wall Integrity bar if `has_walls` / siege alert); bottom action row (`Visit Hall`, `Market`, `Rest`, `Leave`).
- **Data sources:** `Chronicle.get_settlements()`, `ChronicleView.prices(sid)`, `Chronicle.get_notables()`, `M8EconomySiege.fortifications[sid]`, `data/cultures/<id>.json` (observances, magic legality, government titles).
- **Keys / States:** `Esc` Leave; besieged settlement shows explicit `"Under Siege — Wall %d%%"` banner and disables normal market/ferry buttons with reasons.
- **String keys:** `ui.setl.this_week`, `ui.setl.magic_law`, `ui.setl.notables`, `ui.setl.storehouses`, `ui.setl.walls`, `ui.setl.btn_hall`, `ui.setl.btn_market`, `ui.setl.btn_rest`, `ui.setl.btn_leave`.

### 4.5 Chronicle Book & Worldline Viewer (`chronicle.html`, `chronicle_book.gd`)
- **Skin:** **`document.writer_culture_id`** (same event renders in the chronicler's hand — Fjordfolk carved stone with rune band, Fenfolk ruled ledger with wax seal, Goblin torn scrap with tally marks).
- **Skeleton:** Header (settlement/realm/date/vital stats + active reader slot), 4 chapter tabs (`I. Valley Annals`, `II. Local Ledger`, `III. Deeds & Rumors`, `IV. Notable Fates`), paginated body with `[WORLDLINE]` seal badges and expandable `↳ Cause:` `why()` lines, footer `< Prev Page | Folio X of Y | Next Page >`.
- **Data source:** `spikes/m4_quests/ui/chronicle_book.gd` (`ChronicleBook.build_book_data()`), per-slot bookmarks via `PlayerQuestLog.get_chronicle_bookmark(slot, settlement_id)` / `set_chronicle_bookmark()`.
- **Keys / States:** `Left`/`Right` turn folio, `1..4` chapter tabs, `Esc` close; empty chapter shows `"No recorded annals yet for this settlement."`
- **String keys:** `ui.chron.ch_annals`, `ui.chron.ch_ledger`, `ui.chron.ch_deeds`, `ui.chron.ch_notables`, `ui.chron.worldline`, `ui.chron.folio`, `ui.chron.prev`, `ui.chron.next`, `ui.chron.empty_annals`.

### 4.6 Crafting — Forging, Cooking & Alchemy (`craft_profile.gd`, `simple_craft_sim.gd`)
- **Skin:** Station settlement's culture (or player origin for camp cooking).
- **Skeleton:** Left input & process rack (base shape/dish/alchemical base, material/ingredient slots with known/hinted/unknown axes per `knowledge.discovery_mode` [`open|journal|hidden`], heat source, quench/temper or cook method); centre interactive `simple`-mode gauge (billet thermal bar `[work_c_lo, work_c_hi]` + oscillating hammer cursor `gauge_pos_at()` grading `perfect|good|graze|miss`, OR pot heat & scorch/stir/pull bar); right live `CraftProfile` preview & saved patterns (`known_patterns[]`).
- **Data sources:** `spikes/m5_crafting/crafting/craft_profile.gd`, `spikes/m5_crafting/crafting/item_ledger.gd` (`forge_item`, `cook_dish`, `brew_potion`, `assay_material`, `save_pattern`, `set_discovery_mode`), `spikes/m7_craft_crime/craft/simple_craft_sim.gd`.
- **Keys / States:** `Space` hammer strike / stir / pull; missing fuel or incompatible base/method shows exact validation message from `CraftingData.validate_forge_spec()`.
- **String keys:** `ui.craft.tab_forge`, `ui.craft.tab_cook`, `ui.craft.tab_alchemy`, `ui.craft.btn_strike`, `ui.craft.btn_quench`, `ui.craft.btn_stir`, `ui.craft.btn_pull`, `ui.craft.btn_save_pattern`, `ui.craft.err_cold_billet`, `ui.craft.err_missing_input`.

### 4.7 Character, Skills, Perks & Factions (`weapon_skills.gd`, `faction_ledger.gd`)
- **Skin:** **`player_slot.origin_culture_id`** (tabs: `Skills & Perks`, `Factions & Rank`, `Reputation & Bounties`).
- **Data sources:**
  - `spikes/m7_progression/progression/weapon_skills.gd` (`M7WeaponSkills`: 6 `CANONICAL_FAMILIES` [`blade`, `short`, `heavy`, `polearm`, `ranged`, `unarmed`], level `0..100`, milestones `[25, 50, 75, 100]`, `PERK_COMBAT_MODS`, anti-cheese dummy cap `DUMMY_MAX_LEVEL = 15` notice).
  - `spikes/m7_progression/progression/faction_ledger.gd` (`M7FactionLedger`: per-slot `standing`/`trust`/`fame`/`infamy`, 6-tier `RANK_LADDER` [`outsider`..`councillor`], `RANK_VERBS` with unlock thresholds, active council motions & ballot results).
  - `ValleySurfaces.player_state(slot)` & `TrialSim` (`bounty`, `wanted`, active fines per jurisdiction).
- **String keys:** `ui.char.tab_skills`, `ui.char.tab_factions`, `ui.char.tab_law`, `ui.char.rank_verbs`, `ui.char.dummy_cap_hint`, `ui.char.no_bounty`.

### 4.8 Banking, Courts, Companions & Property (`m8_economy_siege.gd`, `trial_sim.gd`, `companion_party.gd`, `property_deeds.gd`)
- **Skin:** Counting House, Council Ballot, and Court Trial use **`settlement.culture_id`** (regal register framing for formal civic institutions); Companions and Property Deeds use **`player_slot.origin_culture_id`** (or settlement culture at the property).
- **Data sources:**
  - **Counting House (`G-56`):** `spikes/m8_scale_travel/civic/m8_economy_siege.gd` (`get_slot_bank_state(slot)`, `deposits_by_branch`, `DEPOSIT_DAILY_RATE = 0.20%/d`, `loans[]`, `LOAN_DAILY_RATE = 0.45%/d`, `letters_of_credit` at `LOC_FEE_RATE = 3%`; error if settlement lacks `has_counting_house` or branch was sacked).
  - **Court Trial (`G-19`):** `spikes/m7_craft_crime/crime/trial_sim.gd` (`active_trials_by_slot[slot]`: charges, magistrate traits, witness list with direct vs hearsay `hops` & `confidence`, 6 `VALID_DEFENSE_VERBS` [`plead_guilty`, `argue_alibi`, `challenge_witness`, `bribe_magistrate`, `invoke_faction_patron`, `demand_ordeal`], verdict card).
  - **Companions (`G-23`):** `spikes/m7_progression/progression/companion_party.gd` (up to 4 slots, approval, combat temperament, orders `hold|follow|charge|wait_here|go_home`, trade handoff).
  - **Property (`G-20`):** `spikes/m7_progression/progression/property_deeds.gd` (owned deeds, upkeep due, stash container link, staff & recipe-business income summary; never tick-by-tick micromanagement).
- **String keys:** `ui.bank.title`, `ui.bank.deposit`, `ui.bank.withdraw`, `ui.bank.loan`, `ui.bank.loc_issue`, `ui.bank.loc_redeem`, `ui.trial.title`, `ui.trial.witnesses`, `ui.trial.verdict`, `ui.comp.title`, `ui.prop.title`.

### 4.9 Magic Schools & Dark Place Variant (`magicdark.html`)
- **Skin:** Magic grimoire/spell wheel wears the caster's/book's skin, **except** the 9 school roundel icons whose stroke colours come strictly from `data/themes/fantasy/magic/schools.json` (`heat/Pyre`, `cold/Rime`, `charge/Tempest`, `water/Tidecraft`, `earth/Earthcraft`, `air/Galecraft`, `rot/Canker`, `sanctity/Litany` + `profane/Black Litany`, `mind/Glamour`) and never recolour with the skin.
- **Dark Place Override:** Entering a dungeon, crypt, gallows, plague pit, or rot site overrides the active screen's skin to `dark` (`data/themes/fantasy/ui/dark.json`; rot sites swap `ground` → `rot_ground` `#2a1430`). `content.gore` (`off|low|full`) changes descriptive text and world decals only — gore is never drawn in UI frames (`gore_frame_allowed: false`).
- **String keys:** `ui.magic.title`, `ui.magic.legality_free`, `ui.magic.legality_licensed`, `ui.magic.legality_feared`, `ui.magic.legality_banned`, `ui.dark.gore_off`, `ui.dark.gore_low`, `ui.dark.gore_full`.

---

## 5. Verification & CI Integration

### 5.1 Running the Skin Linter Locally

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -m pytest -q -p no:cacheprovider tools/ui_skin_lint/tests
python3 -I -B tools/ui_skin_lint/ui_skin_lint.py --skins data/themes/fantasy/ui --cultures data/cultures --strict
python3 -I -B tools/datalint/datalint.py data --contract docs/SIM_CONTRACT.md --schema data/config/schema.json --baseline tools/datalint/baseline.json
python3 -I -B tools/config_lint.py .
```

| Option | Meaning |
|---|---|
| `--skins DIR` | Skin JSON directory (default `data/themes/fantasy/ui`) |
| `--cultures DIR` | Cultures directory (default `data/cultures`, also loads `_shared.json` `requested_palette`) |
| `--palette PATH` | Path to `game/world/voxel_palette.gd` (auto-detected if omitted) |
| `--out PATH` | Optional Markdown report with contrast matrix |
| `--json PATH` | Optional JSON report with per-skin metrics and findings |
| `--strict` | Exit 1 on any error (`E01`–`E08`) |

Error codes: **E01** missing required culture/`neutral`/`dark` skin · **E02** orphan skin or id/filename mismatch · **E03** malformed JSON, BOM, duplicate key, or schema/type error · **E04** unknown palette group, hex/shade mismatch, or zero culture palette overlap · **E05** WCAG 2.1 contrast below 4.5:1 (`ink`/`ink_muted` on `ground` or `rot_ground`) or below 3.0:1 (`accent`) · **E06** invalid register or mismatch with `UI_STYLE.md` §1.1, or `dark` allowing frame gore · **E07** anti-cartoony/legibility breach (`radius > 4`, `margin_px < 26`, tilted text, dropped comic fonts) · **E08** `goblin_warren` scavenged-frame or `fjordfolk` rune-font contract breach.

### 5.2 Exact CI Lines to Add to `tools/ci/data_tools_ci.sh`

*(Do not edit `tools/ci/` in JOB-036; add these two gates to `tools/ci/data_tools_ci.sh` after the `save_audit` gates when wiring CI.)*

```bash
gate "ui_skin_lint tests"                                         pytest_suite tools/ui_skin_lint/tests
gate "ui_skin_lint skins (--strict)"                              $PY -I -B tools/ui_skin_lint/ui_skin_lint.py --skins data/themes/fantasy/ui --cultures data/cultures --out "$OUT/ui_skins.md" --json "$OUT/ui_skins.json" --strict
```
