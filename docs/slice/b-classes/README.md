# b-classes: character creator data and effects (Cloud B)

Branch `claude/cloud-b-classes`, base `origin/claude/overhaul-integration` (merged up to `900cf90`). Builds the data
and effects layer under the P5 creator UI (`claude/prod-creator`), to `docs/slice/creator/SCHEMA.md` **v1.1**
(magic skills spelled `skill.magic.<school>`).

## Files

| File | What |
|---|---|
| `game/people/data/creator/lifepaths.json` | 4 stages, 17 options (titles and prompts exactly the schema's table), card text, grants line, attribute/skill/kit/coin deltas, drive-stage Opening |
| `game/people/data/creator/disciplines.json` | blade, bow, staff, hybrid: loadout, skills, spells, dress, orientation flavour (the schema's table) |
| `game/people/data/creator/kit.json` | the 21 pack items the lifepaths and disciplines grant (name, kind, weight, volume, provenance line) |
| `game/people/creator/creator_rules.gd` | `CreatorRules` (replaces P5's stub wholesale; every stub function kept) |
| `game/people/creator/tests/test_creator_rules.gd` | pure rules test, 156 checks |
| `game/people/creator/tests/test_creator_journey.gd` | booted ValleySession, two slots, save -> load -> save |

## API for the UI (all static on `CreatorRules`)

| Call | Returns / does |
|---|---|
| `data()` | `{stages: [{id, prompt, options}], disciplines: [...], kit: {id: row}}`, cached; `reload()` drops the cache |
| `stage_ids()`, `stage(id)`, `option(id)`, `discipline(id)`, `disciplines()`, `discipline_ids()`, `kit_item(id)` | lookups (`{}` when unknown) |
| `default_creator()` | a complete finalized chunk (first option of each stage, `blade`, default look, "Wynn Ashby") |
| `random_choices(seed)` | `{lifepath, discipline}` via `RealmRng` (GEN_Background stream, entity `0xC7EA70`) |
| `default_appearance()`, `normalize_appearance(a)` | SCHEMA section 1 ids; unknown keys fall back, marks <= 2 distinct, pitch -2..2, ints restored |
| `resolve(creator, offered_archetypes := [])` | the `derived` block. Pass the spawn picker's background families as `offered_archetypes` and `drive.heirloom` falls back to `history_forged` when `adopt_notable` is not offered |
| `validate(creator)` | error strings; empty = may Begin |
| `finalize(creator, offered_archetypes := [])` | save-ready chunk: format, stripped name, normalised appearance, flavour, derived, digest |
| `apply_to_session(session, slot, creator, loadout := null)` | `{ok, applied, creator, opening, kit, error}`; idempotent (see below) |
| `apply_loadout(controller, creator)` | the four rows on a `WeaponLoadoutController`, slot 1 active |
| `creator_for(session, slot)`, `attributes_for(session, slot)`, `skills_for(session, slot)` | per-slot readers (base 50 / 0 without a creator) |
| `to_dict(creator)`, `from_dict(v)`, `load_journey(journey)` | the save chunk (below) |

New Journey: put the finalized chunk in `session_config["creator"]`. `ValleySession.boot` reads `opts.creator` (first
joined slot) and `opts.creator_slots` (`{"<slot>": creator}` for other slots), passes each slot's `derived.coin_cp`
to `join_slot`, and calls `apply_to_session` for each after the journey is built. P5's `living_valley` hook
(`opts["creator"]`, and its `apply_to_session` call in `_mount_combat_stack`) works unchanged: the second call
changes nothing.

## Where each effect lands (per player_slot)

- **Coin**: `ValleySurfaces` purse set to `derived.coin_cp` (absolute), then `ValleyPurse.adopt`, so the ledger and
  deeds mirrors agree. Base 120, clamp 0..600.
- **Weapon skills** (blade, short, heavy, polearm, ranged, unarmed): `WeaponSkills.seed_level(slot, family, level)`
  (new, in `game/progression/weapon_skills.gd`): XP set to that level's total, never lowers, no notice. Saved in PROG.
- **Other 13 skills and the 5 attributes**: the session has no store for them (Chronicle exposes no setter), so they
  live in the creator chunk's `derived`; read them with `skills_for` / `attributes_for`.
- **Kit**: one `ItemModel` per kit id in the slot's `ItemLedger` (`base_id` `kit.<id>`, `template_kind`
  tool/dish/armour, `craft_profile.source = "creator"`, a "carried" provenance event); granted once per slot. Saved in LDGR.
  The existing arming-sword ledger item (`_grant_starting_kit`) is unchanged.
- **Loadout**: the session has no `WeaponLoadoutController`; the scene calls `apply_loadout` (P5 already does through
  `CreatorJourney.apply_loadout`, same rows). Empty discipline slots are filled from the default set in iron; the
  arming sword keeps its heater shield (as P5's stub did).
- **Opening**: `journey.opening` is re-resolved with `JourneyStart.resolve_opening_tie` using the drive's preset (its
  background family), so the tie kind is the drive's even when the wizard background was another family;
  `opening_preset_id()` returns it. Other slots' ties go in `journey.creator_slots["<slot>"].opening`.
- **Name**: `journey.background.character_name` (lead slot).
- **Spells**: the valley spell bar has no "known" notion yet, so `derived.spells` is only recorded; the bar is as is.

## The save chunk

The creator chunk lives in TRVL's shared section inside `journey` (SCHEMA section 5): `journey.creator` (lead slot),
`journey.creator_slot` (int), and `journey.creator_slots` `{"<slot>": {creator, opening}}` for other slots. The TRVL
load calls `CreatorRules.load_journey`, which restores ints, normalises the appearance and recomputes `derived` and
`digest` (a retuned derived is replaced, never an error; an unknown `format` is refused). Re-saving writes the same
bytes (CJ07). Plain canonical JSON only; no `var_to_bytes` / `store_var`. `docs/SAVES.md` row:
`game/people/creator/creator_rules.gd` -> `TRVL`, mixed; `save_audit --check` OK (378 entry points, 148 rows).

## Decisions and schema deviations

1. Kit items need a table the schema does not name: `kit.json` (B-owned, beside the two schema files).
2. Two extra data keys: `look` on lifepath options (raised stage) and disciplines, for `look_phrase`
   ("a farm-broad stranger with a notched sword"; a lean/broad/heavy build adds its word). Drive options carry
   `opening.background_fallback` for heirloom.
3. Per-slot creators for slots other than the lead: `journey.creator_slots` (additive; the schema only has
   `journey.creator`). `journey.creator_slot` names the lead.
4. `resolve`, `finalize` and `apply_to_session` have optional trailing arguments (`offered_archetypes`, `loadout`);
   section 6 signatures are kept.
5. Coin and kit are applied directly (purse, ledger), not through the background's `starting_coin`/`starting_gear`
   (P5's `CreatorJourney.background_with_creator` sets those for ws7b's `JourneyPurse`, which is not on integration
   `900cf90`). If `JourneyPurse` lands and also grants `starting_gear`, the kit would be granted twice: one of the two
   paths should be dropped at merge (B's path is per slot and idempotent).
6. The inn's `Opening.apply(preset)` is unchanged; the drive picks the preset, the preset's own skill bundle is not
   added in the valley.

## Gates (this branch)

- `test_creator_rules` PASS 156/156; `test_creator_journey` PASS 27/27 (~6 min on this shared box, most of it the Chronicle boot). Both registered in the core list
  (`tools/ci/run_godot_headless_ci.ps1`, after `test_opening`).
- `save_audit --check docs/SAVES.md` OK; `input_lint --strict-raw` 0; `raw_rng_lint check` 0/0.

## Shared-file edits

- `game/scenes/valley/valley_session.gd`: `boot` (creator coin into `join_slot`, journey built when creators exist,
  `_apply_boot_creators` before `sync_all`), new `_creators_from_opts`, `_apply_boot_creators`; `ValleyAdapter.load_shared_dict`
  calls `CreatorRules.load_journey`.
- `game/progression/weapon_skills.gd`: new `seed_level`.
- `docs/SAVES.md`: one mapping row. `tools/ci/run_godot_headless_ci.ps1`: two core rows.
- No edits to `living_valley.gd`, `launcher.gd`, `main_menu.gd` (P5 owns those hooks).

## Frames owed

None from this lane (data and effects only); P5 owns the creator pages and the hero frames.
