# STATUS CT: cities that work (buildings with a purpose, staff and something to do)

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| **town life (all parts)**: 37 kinds of business with staff, hours, stock, 2-4 fun acts each, thief/lord/friend acts, culture, wealth and crisis rows; arena; bank and money changer; the alchemist's bench; owning a business; a town's rhythm; towns by size; Belorgard's seven | `claude/cloud-ct-ready` (u-all + z-all 7e1c3003 + overhaul-integration + this lane; **without** cloud-s-interiors) | `b0c99b69` | **READY** | data_tools_ci.sh exit 0 (all gates, incl. new town_life C01-C13 floor 30); datalint 0 errors; theme_lint, save_audit, l10n --strict, input_lint --strict-raw (0 raw), raw_rng_lint 0, fork_drift fresh; overhaul_checks_ci OK; Godot: model 19, kinds1 367, kinds2 528, kinds3 202, sizes 50, bank 94, arena 56, own 50, own_card 17, credit 5, brew_live 8, **town_life_journey 19/19 driven as a player**, test_z_belorgard_fit, test_valley_life_hook, test_qa_first_hour_and_save_fuzz_bot pass; 0 SCRIPT ERROR. City walk (full profile, ~30 min) 8/8 on the work branch (same lane code) | `docs/cloud/ct/PHOTOS.md` (seven spots, times, the look wanted); llvmpipe / NOT GPU-verified; `chronicle/` unchanged |
| **ledger** (INBOX 06:10 ET): LEDGER.md table (27 pages, 66 houses, 55 pillars); hide by one list in data (`data/ui/out_of_play.json`); ten houses joined into ten businesses; a ledger of nine pages | `claude/cloud-ct-ledger` (cloud-ct-ready + cloud-z-all **b274da63** + `-join-a` + `-join-b`; overhaul-integration b033b701 inside) | `64315744` | **READY** | on this fresh merge: data_tools_ci 78/78; overhaul_checks_ci OK; datalint 0 errors; theme_lint 0 at 12978; config_reach 0 errors (253 offered, was 259); save_audit OK; input --strict-raw 0; raw_rng 0; fork_drift fresh; Godot: **test_ledger_as_player 13/13 (New Journey, `\`, chapters and plaques by keys, 9 pages, 68 verbs answer, 0 shouting)**, test_realm_ledger 163/163, ledger_pursuits_and_mods, config_menu_offer, town_model, kinds1/2/3, town_life_journey, **town_joins_a 62/62, town_joins_b 41/41**, waystone_stones, wild_places_reach, l10n_runtime_leak_audit pass; 0 SCRIPT ERROR. Not green, not this lane's: test_pad_reach_all_screens fails the World Codex d-pad check (152 of 155) on the base 64501be4 too | `docs/cloud/ct/LEDGER.md` sections 4-6; look: open the ledger (`\`) on arrival, five chapter tabs and nine plaques; the workshop page's pot line in words; llvmpipe / NOT GPU-verified; `chronicle/` unchanged |
| **towns** (INBOX 11:05 ET): every town its own town: businesses in the generated towns' houses, their own people, three towns told apart, only what is near at full cost, quiet arrival | `claude/cloud-ct-towns` (cloud-ct-ledger + overhaul-integration ff0909c1 + cloud-z-all 6874f0c5) | `519962d0` | WIP (merge base pushed; Linux toolchain building) | - | - |
| working branch | `claude/cloud-ct-work` (also has cloud-s-interiors merged) | `01bf1240` | WIP | as above, plus 3 data CI gates red that come from cloud-s-interiors itself (datalint 510 U201, dungeon_blueprints B01, mod_lint spec cover of 19 dungeon files) | - |

## Log

### 2026-12-22
- 15:15 UTC: new CT session. INBOX 11:05 ET read: every town its own town on `claude/cloud-ct-towns` = `cloud-ct-ledger` 64315744 + `overhaul-integration` ff0909c1 (FORK_DRIFT.md conflict: theirs, to regenerate) + `cloud-z-all` 6874f0c5 (two conflicts, both sides kept: the CI suite list and `registries.json` `ui.out_of_play` + `ui.first_hour`). Pushed. Toolchain bootstrap running.
- 15:30 UTC: **ledger READY** at `64315744` (cloud-z-all b274da63 merged; all gates in the table on that merge).
  For Z: one data file (`data/ui/out_of_play.json`, registered in mod_lint), `OutOfPlay`, edits in `ledger_specs.gd`,
  `realm_ledger_host.gd` (`include_out_of_play` for the hidden pages' own tests), `schema_config.gd` `is_offered`,
  `valley_pillar_hub.gd` (one guard), `crafting_workshop_model.gd` + en_ui (heat in words), `realm_collectors.json`
  (copper), `config_reach.py`; eight suites moved from core to full; three new core suites. For the lead: `L` in the
  valley is the Chronicle book; the ledger is `\`. Left for owners: the codex still quotes the old houses' tables
  (codex owner); the guild and learned standings now come from roles only; the homestead page's family view is gone
  (N has its own cards).
- 13:40 UTC: the audit (LEDGER.md) found: the waystones build ten pillar sims in the default game and toast their titles
  (QA's "kiosks only" was not quite right); opening the ledger built all six realm-house hubs; seven houses and the Wave 6
  pillars have their own copies in the world (kept, not on the list); only six New Journey rules are read by hidden
  things alone. Done: `data/ui/out_of_play.json` + `OutOfPlay`; the ledger keeps nine pages (journal, atlas, market,
  needs, workshop, war band, companions, law, civic); waystones skip listed pillars; 6 rules no longer offered; eight
  suites moved from core to full; the workshop's degrees and the collectors' "cp"/"coin" now in words and copper.
  `test_ledger_as_player` (core) drives it by keys and caught those words first. Joins merged: money changer, guildhall,
  market hall, hospital, academy (join-a: one new act field `crises`); library, theatre, arena, bathhouse, brewery
  (join-b). Note: all ten joined kinds are region-only, so a default journey meets them only in a city.
  Seen, not this lane's: `test_pad_reach_all_screens` fails on the World Codex screen (3 of 155 sub-filter pills not
  reached by the d-pad); checking whether it fails on the base too.
- 11:30 UTC: new CT session. INBOX 06:10 ET read: next job the Realm Ledger and the hidden sims, on
  `claude/cloud-ct-ledger` (= `cloud-ct-ready` b0c99b69 + `cloud-z-all` 4cdf9647, clean merge; Z has not merged
  cloud-ct-ready yet). Note for the lead: in the valley `L` is `open_chronicle` (the Chronicle book); the Realm Ledger's
  key is `\` (`open_ledger`). The proof will open the ledger by its own key and every page by keys.
  Subagents: the audit table (LEDGER.md) and two join parts (five sims each into money changer, guildhall, market hall,
  hospital, academy; library, theatre, arena, bathhouse, brewery).
- 07:30 UTC: session started (no earlier STATUS_CT). Base `claude/cloud-ct-work` = `origin/claude/cloud-u-all` with
  `cloud-z-all`, `overhaul-integration` and `cloud-s-interiors` merged (all clean, no conflicts). Linux toolchain
  bootstrap running. Reach audit of the town's buildings under way (`docs/cloud/ct/REACH.md`).
- 08:40 UTC: skeleton pushed (`docs/cloud/ct/TOWN_LIFE.md` is the contract): one data file per kind under
  `data/themes/fantasy/towns/kinds/`, pure `TownModel`, provider `townlife` in `ValleyLife`, per-slot PLYR `town_life`.
  New RNG streams `STREAM_TWN_LIFE/ACT/ARENA` 0x1001-0x1003 (row in docs/SIM_CONTRACT.md). New data CI gate (26)
  town_life. Six subagents on kinds, bank, arena, rhythm, ownership. `chronicle/` unchanged. Linux toolchain OK.
- 09:00 UTC: kinds batch 3 merged (9 kinds). Its notes, taken: deed names must be the game's (`Theft`, not `theft`):
  lint rule C13 added in Python and GDScript; town records carry no Chronicle facts yet (coast/river) - next.
- 10:40 UTC: all six subagent parts merged into `claude/cloud-ct-work`. 37 kinds of business in data; core fixes
  from their reports: the inn's bed goes through the one rest path with a lease; "today" from the Chronicle's tick
  (the AI clock's day did not advance across a sleep headless); rarity draws mixed per kind (neighbouring settlement
  ids drew close numbers on the raw RealmRng entity: worth a look by whoever owns `RealmRng`); a building goes first
  to the kind it was built for; region towns now take the world's facts (water, coast, walls, war) through
  `TownSizes`. Found and NOT fixed (other lanes): `datalint` 510 U201 errors on `origin/claude/cloud-s-interiors`
  dungeon blueprint props (lane S).
- 12:30 UTC: INBOX 04:30 ET orders read (AUDIT1_ORDERS.md). Journeys now driven as QA drives (`game/tests/townlife/
  town_drive.gd`); the Flagon fallback that called `action_rest_tavern` is gone (the inn's bed is used by its card).
  First-hour budget (item 7): the rhythm's bells stay silent until the player has first used a business; town life
  shows nothing else unasked (a business speaks only when walked to and E is pressed). Merged `cloud-z-all` tip
  7e1c3003 (it now tracks `.uid` files: ours committed too). No walked city exists (region on, seed 11: three
  hamlets): the 30-kind walk lays a planned city's records into the live valley through `town_life_extra_towns`
  (scaffolding, named in the test); a siege there through `town_life_crises`.
- 14:40 UTC: `claude/cloud-ct-ready` built: this lane's diff (computed against a reproduction of the working
  branch's bases) applied on u-all + z-all tip + overhaul-integration, without cloud-s-interiors, whose own tip fails
  three data CI gates (not this lane's to fix; lane S). All gates green there (table). **READY.** Notes for Z when
  merging into z-all: z-all does not contain u-all yet; town life reads `WildEncounters` (Y) for the clock and purse
  and asks the `rumours` provider (U) softly (no rumour when it is absent). One line each in `valley_life.gd` and
  `valley_session.gd`; RNG streams 0x1001-0x1003 added to `rng.gd` and SIM_CONTRACT; PLYR `town_life` row in SAVES.md.
- Known limits, written: no walked town or city exists (towns lane); the city walk lays one in through
  `town_life_extra_towns` and sets its siege through `town_life_crises` (scaffolding named in the test).
