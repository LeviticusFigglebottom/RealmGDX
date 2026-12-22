# QA audit: quality (cloud QA, 2026-12-22)

Branch audited: `claude/cloud-qa-audit` @ `9e0f9493` (= `cloud-u-all` f97d0ee9 + `cloud-z-all` fb72922f +
`overhaul-integration` ae62fb98). This is a read-only audit: Godot was not run. All counts come from `git grep`, from small Python
scans of string literals (every `"..."` literal of three or more words outside `#` comments) and of JSON values,
and from the repo's own lints. "Player-facing" means a literal in a non-test, non-`tools/` `.gd` file, or a JSON
value that is not a `doc` key. This is a heuristic: some of these literals are log lines (I dropped
`push_*`/`print`/`assert` lines), and not every literal is on a path a player can reach.

## Verdict

| Area | Grade | One line |
|---|---|---|
| Writing: newer data-driven text (grammar, barks, town talk, notices) | **B** | Plain, consistent British voice, no TODO/lorem, clean spelling, mostly enough variants |
| Writing: older code-side text (Wave 5-10 sims, codex, hamlet, dungeon) | **E/F** | All-caps shouting, sim class names, gap ids, °C/Hz/Cu-Sn, real-world place names patched out at runtime |
| Consistency between systems | **D** | 5 money words, 3-4 courts, 2 road-encounter directors, 4 rumour stores, 2 UI string tables, one name used for 3 people |
| Saves | **C** | Envelope and chunk map are solid and lint-checked. Fights, the watch's pursuit, road parties and loot drops are not saved; quicksave is not gated; SAVES.md §1 is stale |
| Difficulty and accessibility | **C** | 43 client prefs incl. captions, CVD cues, motion, text size, UI scale; **no key remapping in any UI**, no text speed, 58 gameplay actions without a pad binding |
| Second theme (prehistoric) | **D** | 64 un-overridden grammar symbols (94 lines) leak swords, letters, the watch and coin; the hand-made town and every toast in `.gd` are fantasy under every theme |
| Public-repo hygiene | **F** | Owner's personal Windows profile path in 262 tracked files; 33 DLLs (68.8 MB) + 3 EXEs; 188 MB of duplicate files; 949 Ghidra-decompiled `.c` files; stray root logs |
| Standard lints | **A** (as gates) / **C** (as coverage) | All pass. But theme_lint passes only against a baseline of 12,949 findings, and the l10n lint ignores ~17,600 hardcoded literals |

---

## Lint results (run 2026-12-22, as they came)

```
theme_lint check:   0 T01 errors, 0 T02 errors; 12949 findings in 199 files (baseline 12949)
theme_lint report:  21473 findings in 389 files (gated scopes core 650, planners 10776, ui 1523)
theme_lint branches: 0 T03 errors
input_lint --strict-raw: 131 actions (6 toggleable hold); 0 schema errors; 0 raw-key matches (1327 files scanned)
save_audit --check: 520 entry points in 278 files ... --check OK: 520 entry points mapped by 250 rows to 29 targets
config_reach check: 202 live, 84 chronicle, 38 pending; 259 offered by the menu; 0 errors, 5 warnings
   (W1 pending but read: combat.destruction, player.background_mode, culture.enabled, culture.weights, start.place)
l10n_lint:          locales=en en_keys=3148 callsites=952 errors=0 warnings=0
l10n key_usage:     keys=3148 literal=1481 dynamic=1270 allowed=397 patterns=1207 errors=0
surfacing_lint:     210 entries; 0 errors, 0 warnings, 88 info; unfed channels: none
```

What the green lints do not say:
- theme_lint "0 errors" means "no *new* findings". The top words in the 21,473 are `iron` 2024, `coin` 1323, `gold` 1203,
  `crown` 329, `inn` 270, `guild` 245, `tavern` 198 (`theme_lint.py report`).
- l10n_lint checks only `game/ui/models/*.gd` key calls against `game/ui/strings/en_ui.json`. My scan finds **17,648
  multi-word string literals in non-test `.gd` files** (1,391 in `game/scenes/valley/*.gd` alone; 95 `tr`/L10n-style
  calls in that folder). Only English exists, so this matters only when a translation is attempted. Until then the lint
  does not show how much text is still hardcoded.

---

## Findings

### 1. Writing

**1.1 Two voices, and the older one is loud.** The text written by the newer lanes (P town talk, N, X, W, Y) is plain and
in period: "The hours pass in the shadow of the wall." (`valley_law_life.gd:264`), "Fire is a deed. Whoever sees it will
remember it, and so will the price of bread." (`valley_deeds_presenter.gd:217`). The Wave 5-10 "pillar" sims shout:
**335 literals have 3+ all-caps words**, and 659 contain `!`. Examples:
- `game/livelihoods/banquets/royal_banquet_sim.gd:1481` "UNDERCOOKED BOAR TAINT at %s! Spit-roast peaked at only %d.%d°C (< 65°C) — raw meat risks foodborne banquet sickness!"
- `game/crafting/luthiers/luthier_organ_sim.gd:1273` "PIPE VOICING SOUR REJECTED! 16-ft Organ rank (%d/%d Sn-Pb, %s) drifted %d.%02d cents (> 25.0c limit)"
- `game/crafting/sculptors/sculptor_foundry_sim.gd:2107` "ROYAL MASTER-SCULPTOR PATENT sealed at %s: Solid 88/12 Cu-Sn bronze ring verified (%d Hz)!"
- `game/economy/mint/royal_mint_sim.gd:1858` "COUNTERFEIT DETECTED (%s): seized=%d coins, fine=%d cp, crime_id=%d"

There are 185 `°C` literals in code. These sims are reached only through the dev console and hidden kiosks (see
PROGRESS.md finding 7). **Act: owner/lead: cut them, or rewrite them before any of them is surfaced.**

**1.2 Raw ids and debug text in strings.** 7 literals print a snake_case id in brackets to the player, e.g.
`chivalric_order_sim.gd:1335` "INFAMY [oath_broken_degradation]!", `royal_assize_sim.gd:1477` "COURT SCANDAL
[embracery_caught]!", `astronomy_omens_sim.gd:1219` "[omen_blood_moon] Blood Moon rises...". `royal_mint_sim.gd:1858`
prints `seized=%d ... crime_id=%d`. In the shipped table `game/ui/strings/en_ui.json`: "Discovered at tick {tick} via
{source}" (`codex.detail.discovered_line`), "Psychic backlash stun: {count} ticks left", "Lobby +{lobby} bp · bribe
+{bribe} bp", "Momentum: {momentum} bp · scandal: {scandal} bp" (basis points and ticks shown to the player);
`data/l10n/ui_en.json` `pause.slot_indicator` "Player Slot {slot}". **Act: T (owner of l10n/B9) for the tables; whoever
owns politics UI for the bp lines.**

**1.3 The codex is a jargon store with a word filter over it.** `game/ui/codex/world_codex_model.gd` (4,047 lines, 61
`field_notes`) holds text like "Backed live by LockpickTrapStealthSim with strict per-slot progress isolation" (:2349),
"clock fixed-point `$i64` couched-lance charge shock in kilojoules" (:3153), "survey Lotka-Volterra herd balances"
(:3179). Counts: 268 `*Sim` class names, 23 `G-nn` gap ids, 203 lines with Sim/G-nn/per-slot/$i64/Chronicle.
`codex_words.gd` overrides 101 entries and hides 2. The rest still show their `summary` as the first line
(`_first_line`, `codex_words.gd:176`), for example press entries "Movable-type & scriptorium genre printed across
Chronicle presses" (:1953), merc entries (:1984), seasons "Canonical 90-day Realm season ... driving WeatherClimateSim
temperatures" (:2995; the season ids are overridden, so check whether that line is still reachable). `_title()` strips "G-33 " at display time
(`codex_words.gd:174`). The filter is treating the symptom. **Act: the codex owner (prod-ui-review / T): rewrite the
summaries at source and delete the filter's G-33 hack.**

**1.4 Real-world names, patched out at runtime.** `data/ui/codex_words.json` `names` is a 70-pair find-and-replace
table (Venetian→Lagoon, Murano→Lagoon-Isle, Baltic→Northern, Roman→Old-Empire, Byzantine→Imperial, Latin→Old-Tongue,
Domesday→Great Survey, Nuremberg→Northgate ...) applied by `PlayerWords.our_names`. Only the codex goes through
it. Counts in `game`+`data`: Baltic 68 hits/17 files, Roman 43/22, Murano 29/8, Venetian 26/9, Latin 8, Celtic 5.
Example outside the filter: `game/livelihoods/amber/amber_coral_sim.gd:967` "Dredged %d golden Baltic amber nodules",
:938 "Unpatented *Bernsteinregal* poaching". **Act: lead: fix the names at source, then delete the table.**

**1.5 Names: one name for several people, a misspelt town, aptronyms.**
- "Aldric" appears 157 times: Ser Aldric of Belorgard (the drill-master, 78 "Ser Aldric"), Saint Aldric of the vault
  reliquary (18; `dungeon_alchemy_alcove.gd:133,170`, `codex_words.json:637`), Ser Aldric Thorne the tourney knight
  (`world/festivals/festival_tourney_sim.gd:139`), "Ser Aldric Spar" (`valley_combat_encounters.gd:2949`).
- Marta Quillfeather keeps the Flagon (`data/ai/belorgard_residents.json:185`); "Marta Hearthwell" is a manor cook in
  the same pool (`livelihoods/estates/manor_estate_sim.gd:324`); "Hilda" is a companion (Hilda Hearthguard,
  `progression/companion_party.gd:245`), a cook (Hilda Ovenstone) and a quest name (Hilda Greycloak).
- "Belongard" (misspelling of Belorgard): 14 hits in 7 files, including player text
  `world_codex_model.gd:3226,3230,2869`; the codex filter maps it, so the other places are left unfixed.
- Resident names in `belorgard_residents.json` are job-puns: Mastersmith Orin Forge, Factor Maelis Coin, Broker Dain
  Copper, Caravaner Tessa Road, Mistress Vela Loom. This is a style choice, but it clashes with the generated names
  (Quillfeather, Fenwick, Pike).
- "Sunken" is used for everything: Sunken Flagon 154, Sunken Vault 74, Sunken Barrow 23, Sunken Reliquary 16, Sunken
  Braziers/Stone/Treasure/Cloister/Wreck/Temple/Polder/Hoard. "Hearth-": Hearthfolk 67, Hearthguard 18, Hearthbrook,
  Hearthside, Hearthlight, Hearthwell, Hearthstone, Hearthstead.
**Act: lead (a names pass); P owns the town's people.**

**1.6 Repetition.** Variants per common symbol, from `data/themes/fantasy/dialogue/`: greet.open 7, greet.generic 10,
greet.again 12, greet.first_meeting 20, greet.time_of_day 5, farewell.line 23, bark.idle 21, bark.worried 14,
bark.guard.patrol 16. These are adequate. Thin ones: **`bark.idle.guard` 1, `bark.weather` 1, `bark.quirk` 1,
`deeds.what_crier` 2** (barks.json), and in town.json `town.bark.fire.over`, `town.bark.hunger.easing`,
`town.bark.hunger.over` have 1 each. A guard's idle bark with one line repeats all day. P's own log found one resident
saying a quiet line five times and added a ring of the last 16. Totals: greeting 54 symbols/353 lines, barks 91/512,
smalltalk 27/251 (112 of them in `lore.quirk`), town 117/334. **Act: P.**

**1.7 Placeholders and spelling: clean where checked.** Across 15,981 JSON player strings: 0 TODO/FIXME/lorem/TBD/XXX,
0 `{}`. `%s` in data is used as a format string (129 hits, e.g. `companion_life.json`); I did not check whether each is
filled. One "of of": `data/themes/fantasy/cultures/imperial.json:1498` "market of of the eagle-waters". No hits for 24
common misspellings in player text. Spelling is consistently British in the data (colour 30/color 0, armour 15/0,
traveller 83/0, grey 43/0). Code has 5 Americanisms in player text ("honor", "favor", "center":
`chivalric_order_sim.gd:1718`, `notables_v2_sim.gd:2171`, `companion_retinue_sim.gd:469`).

**1.8 Lazy plurals and hard-coded keys in prompts.** 30 literals use "(s)" ("next draw in %d day(s)",
`valley_rank_verbs.gd:391`; "%s claimed %d inherited property deed(s)", `valley_causal_ripples.gd:1452`); one uses `%d
measure%s` (`valley_deeds_presenter.gd:215`). **80 non-test literals print "[E]"** as the key: `living_valley.gd:2904`
"[E] Inspect %s", :2906 "[E] Speak with %s", :2921 "[E] Open your chest", and 7+ codex field notes ("Press [E]...").
These show the wrong key after a rebind (the binder supports rebinding; see 4.2) and on a pad. `hamlet_pause_menu.gd:368`
has "[T]". **Act: the PC HUD lane / T: take the key from `InputBinder.get_binding_display`.**

### 2. Consistency between systems

**2.1 Money has five names.** Non-test literals: `cp` 724 (618 as "%d cp"), copper 135, coppers 69, coin 86, silver 135,
pence 12, crowns 288 (mostly the realm sense). The valley purse is copper (`valley_war_band.gd:1278` "Hire %s (%d
copper)", `valley_session.gd:2630` "%d copper on the square board"), the item trade says coin (`items/item_trade.gd:131`
"Bought for %d coin"), the hamlet says silver (`hamlet_activity_stations.gd:1818,1992,2024`), the vault says pence
(`dungeon_reliquary_bridge.gd:1902` "(10,650 pence)"), the codex quotes the Flagon in silver ("Spiced Hearth Ale (3
silver)", `world_codex_model.gd:2843`) while the Flagon's real price is in copper, and the rank verbs say "cp"
(`valley_rank_verbs.gd:345` "paid you %d cp"). `codex_words.gd:213` rewrites " cp" to " coppers" at display time,
another filter. W's last commit is "ui-review: "cp" -> the money's name", so W has seen it. **Act: lead: one money
word, applied in one function (there is `CodexWords.coin`); W/X/N/P on their toasts.**

**2.2 Duplicates beyond OWNERS.md.** OWNERS.md lists two beds, two furnishings, smithing counted twice and two courts.
More that I found (file paths, non-test):
- **Courts, 4 not 2:** `scenes/valley/valley_court.gd` (W), X's assize, `politics/judiciary/royal_assize_sim.gd`
  (+ `assize_court_voxel_builder.gd`), `crime/trial_sim.gd`, plus trial by combat in `combat/chivalry/chivalric_order_sim.gd`.
- **Road encounters, 2 directors and 2 scene systems:** `travel/encounters/road_encounter_director.gd`,
  `world/wild/wild_encounter_director.gd` (Y), `scenes/valley/valley_road_encounters.gd` (Wave 8), W's road travel
  staging. On top of these sit U's road traffic, L's roadside "travellers (pedlars, pilgrims, drovers, patrols)" and
  `valley_caravan_parties.gd`. That is three systems putting walkers on the same road.
- **Rumours, 4 stores:** `world/rumours/rumour_book.gd`, `rumour_mill.gd`, `valley_rumours.gd` (U),
  `quests/emergent/rumour_contract_engine.gd`, plus P's `+rumour.body` grammar appends and `data/surfacing/rumours.json`.
- **War band, 4 places:** `combat/warband/war_band.gd` + `valley_war_band.gd` (M, then W), `travel/warband_battle.gd`,
  `combat/warband/valley_battle.gd`, `people/retinue/companion_retinue_sim.gd`; X's companions sit inside the band (OWNERS).
- **Tournaments, 2:** `combat/tournaments/grand_tournament_sim.gd` and `world/festivals/festival_tourney_sim.gd`.
- **Caravans, 3:** `world/caravans/caravan_route_sim.gd`, `travel/caravanserai/caravanserai_sim.gd`, `valley_caravan_parties.gd`.
- **UI string tables, 2:** `data/l10n/ui_en.json` (425 strings, with `ui_pseudo.json`) and `game/ui/strings/en_ui.json`
  (3,274 strings). The l10n lint reads only the second.
- **Barks, 3 sources:** `data/dialogue/barks.json` (trigger table), `data/themes/fantasy/dialogue/barks.json` (grammar
  symbols), and `data/ai/ambient_barks.json` (77 fixed lines that bypass the grammar, so no theme can override them).
- **Skills, 4:** `progression/trade_skills.gd`, `progression/weapon_skills.gd`, W's `StationCraft.skill_by_slot`, X's
  skills and perks; SK started a fifth (skill trees) today.
**Act: lead + Z (as OWNERS keeper): extend OWNERS.md with these pairs before CT, DB, MQ and SK add more.**

**2.3 One place, several names.** The player starts in "Belorgard". The pause menu's default place is "The Living Valley"
(`valley_pause_menu.gd:17`), and so is the map title (`valley_hud.gd:1614`). The codex calls the square the "Village
Green" (22 hits) and "the Living Valley Village Green" (`world_codex_model.gd:2349`). Other names in use: "Belorgard
Valley" (7), "the Belongard / Draidor" road, "town square" (6). The Flagon is "The Sunken Flagon", "the Flagon" and
"Sunken Flagon Inn". "Living Valley" was the code name of the scene; it should not reach a label. **Act: the PC HUD
lane.**

**2.4 Units and time words.** Distances are mostly metric: km in 71 player literals, miles 13, leagues 1.
`codex_words.gd:426-430` prints "kilograms", "kilometres", "metres", and 185 literals in code use °C. L's signs say
"1 furlong" (STATUS_L). "Tick" leaks to the UI (above). Calendar words: "bells" 67 in code, "hours" in most toasts.
**Act: lead: decide whether a fantasy player sees metric. Then one formatter.**

### 3. Saves

**3.1 The format is good and checked.** The envelope is `SaveGame` format 3 with chunk providers (`save_chunk_tag`, 82
providers over VOXD RSCH KEYF BUBL STLH GATH LAIR PLYR ECON TRVL NOTB QDIR LDGR CRIM PROG DUNG WARB). `save_audit`
maps 520 entry points, and released-format fixtures exist (SAVES.md §7). `AutosaveManager` (`game/core/autosave_manager.gd`)
does the ring, the `.tmp` plus rename, keep-last-good and ironman.

**3.2 Not saved: these were checked in code (by searching for save, restore and export methods and save-file references), not by running the game.**
- **Open fights.** `valley_combat_encounters.gd` holds `_fighters` (Ser Aldric + 3 Watchtower Bandits), `_wolves`,
  `_stags`, `_loot_drops` (:61-65) and has no export/import. Quicksave exports only `road_encounters` and
  `wilderness_sites` (`living_valley.gd:3105-3109`). A fight saved mid-way comes back reset, and loot lying on the ground is lost.
- **The watch's pursuit.** `valley_watch_pursuit.gd` (guard_key, path, arrived; :17-26) has no save. A quicksave
  during an arrest walk, followed by a load, ends the pursuit.
- **W's road party** on arrival is not restored, by design (`valley_road_travel.gd:25` "An encounter left standing when the game is saved is not restored"; OWNERS.md).
- Spell caster state (`valley_spell_caster.gd`, 52 vars, no save method; cooldowns and the readied spell are likely
  lost, not verified), fire crew (transient, fine).
**Act: owner of each: combat encounters (PC combat lane / B), pursuit (X law), road party (W).**

**3.3 Saving at the wrong moment.** The autosave sets only a **combat** blocker in the valley
(`living_valley.gd:1752-1757`). The manager supports `dialogue`, `falling` and `trial` blockers, but the valley never
sets them (`set_slot_blocked` appears only there and in `inn_evening.gd:2666` for dialogue). Quicksave (F5,
`living_valley.gd:3240` → `action_quick_save` :3099) has **no gate at all except ironman and open modals**, so it saves
mid-fight, mid-fall and mid-arrest. Quickload likewise. Mid-dialogue is protected only because the panel is a modal
(the input returns early at :3186). Mid-travel: not verified. Site dungeons: progress (opened locks, slain packs) is
in `SiteDungeonSave` (`valley_site_dungeons.gd:237-254`). Whether the player's position inside a dungeon level is
restored: not verified. **Act: the PC owner of `living_valley.gd` + T (B9 saves).**

**3.4 SAVES.md is out of date.** §1 still opens with "**The playable game has no save.**" (`docs/SAVES.md:17`), while
§7 lists `.rlmsav` format 3 since playtest-2026-12-18. §3's "proposed" items (debounce, blockers) are now built,
but only partly wired (3.3). Z reports a night's autosave keeps ~3 MB resident (`test_z_long_play` LP4 S16 open);
prod-perf has "an autosave is written behind play" unmerged (PROGRESS.md). **Act: T.**

### 4. Difficulty and accessibility

**4.1 What exists.** `data/config/client_prefs.json` has 43 prefs: 5 volumes; mouse sensitivity, invert Y, pad
deadzone; 6 hold/toggle switches; FOV, head bob, camera; render distance, window, vsync, **UI scale**;
**text size, motion reduction, subtitles, bark captions, caption speaker names, colour-blind cues**; aim assist, gore;
autosave knobs. Each accessibility key is read by 8-13 files (e.g. `audio/caption_strip.gd`,
`combat/feel/combat_feel_director.gd`). Difficulty is the world knob `combat.difficulty` (story/easy/normal/hard/brutal,
`data/config/schema.json:2885`). I did not run the game, so I cannot say each one changes what is on screen.

**4.2 Missing or broken.**
- **No key remapping in any UI.** `settings_window.gd:671-710` builds the bindings page out of `Label`s (read-only).
  `InputBinder.rebind_keys/rebind_gamepad` exist (`core/input_binder.gd:669,726`). The only caller is
  `SettingsModsSaveModel.rebind_action` (`ui/models/settings_mods_save_model.gd:1083`), and **nothing calls that**.
  Every action in `actions.json` has a `remappable` field the player cannot use.
- No text/typewriter speed, no language picker (only `en` exists), no high-contrast option.
- **Controller:** 58 non-debug actions have no `gamepad` binding in `data/input/actions.json`, including
  `heavy_attack`, `yield`, `stance_*`, `spell_slot_1-3`, `steal`, `rest_wait`, `companion_order`, the four `warband_*`
  orders, `lock_on_switch_left/right`, `quick_save/quick_load`, and 9 `dialogue_choice_*`. Some have pad routes by
  another way (docs say "gamepad switches via menu tabs" for map and journal). War-band orders and lock-on switching
  have none that I found. T's B9 "pad reach 76/76" covers pages, not these actions.
- 80 "[E]" literals (1.8) break both remapping and the pad.
**Act: T (B9 owner) for remap UI and pad bindings; the PC HUD lane for "[E]".**

### 5. Second theme (prehistoric)

**5.1 The grammar leaks.** `text_grammar.gd:75-78` loads the fantasy folder first and then lays prehistoric over it one
symbol at a time. The fantasy theme has 810 symbols and prehistoric overrides 123, so **687 fall through**. Of these,
**64 symbols (94 lines) contain fantasy nouns**. Examples: `common.child_aside` "Is that a real sword?",
`threat.resist_cry` "Steel out!", `greet.hostile_close` "Speak quick or I call the watch.", `refusal.loyal` "I'll not
betray my lord. Not for coin, not for you.", `request.kind.debt` "Get my coin back", `letter.salutation.family`
"Dear {letter.to}," and the letter and book documents generally (a culture with no writing gets letters),
`chron.entry.RevoltRecognised` "won their charter", `ballad.couplet.tragic` "The thatch was gold". (Method in the notes at the end.)

**5.2 Outside the grammar.** `data/ai/ambient_barks.json` (77 lines) and every toast in `game/scenes/valley/*.gd` are not
themed ("The Flagon's door is barred for the night.", `flagon_door.gd:247`; "copper" everywhere). T says so itself
(STATUS_T row 3: "Chronicle-made names (C++), coin in rent/fines/wages, the hand-made fantasy town and voxel palette
under every theme"). theme_lint has 21,473 findings (12,949 gated, baselined). **Act: T: add the 64 symbols to
`data/themes/prehistoric/dialogue/`, or mark them fantasy-only. Make theme_lint's baseline shrink-only per lane.**

### 6. Public-repository hygiene (`git ls-files`, 11,946 files, 1,079 MB tracked)

Per `docs/CLAUDE_RESUME_HANDOFF.md:162`, the GitHub repo is **public**.

**6.1 Personal data. This is the most urgent item in this report.** The owner's Windows user-profile path
(`C:\Users\<first name>\...` and `/Users/<first name>`) appears in **262 tracked files** (435 lines).
In-game code has it too: 154 files under `game/` (mostly `tools/capture_*_showcase.gd` and tests). The largest are
`docs/visual-audit/baseline/capture_log.txt` (92), `docs/CLAUDE_RESUME_HANDOFF.md` (15), `Play_M2.bat` (a hard path
to the owner's Godot binary), `dumps_ref.log`, `dumps_ours.log`, `harness/run_ours.ps1`, `chronicle/tests/run_tests.ps1`,
`analysis/ghidra/run_ghidra_win.ps1`. Find them with: `git grep -IlE '[Cc]:[/\\]+Users[/\\]+[A-Z][a-z]+|/Users/[A-Z]'`. Emails: only
font authors (in OFL/manifest, fine) and the owner's GitHub noreply address (fine). No API keys, tokens or private keys
matched (patterns AKIA/ghp_/github_pat_/sk-/xox/PRIVATE KEY/AIza; the only hit is the detector in
`tools/release_pkg/verify_release_readiness.py:113`). **Act: owner: scrub the paths (use `%~dp0`, `$HOME`, `res://`),
and decide whether to rewrite history. The release-readiness scanner should add a home-path rule.**

**6.2 Binaries.** 33 tracked `.dll` totalling **68.8 MB** in 25 folders: `game/bin` 6, `game_bin` 2, `ours/game/bin`,
`chronicle/build/gdx`, `analysis/probe_ours/bin`, and **one per spike** (21 spikes, mostly the same 1.87 MB
`realm_voxel` debug DLL). 3 tracked EXEs: `gdx/tests/stream_tests.exe`, `gdx/tests/vw_tests.exe`,
`spikes/perf/cpp/mesh_bench.exe` (2.8 MB). The largest file is `game/shipped_cache/terrain_*.bin` at 25 MB.
`gdx/extension_api.json` is 7.1 MB. `.git` is 949 MB. **Act: lead: Git LFS or release assets for DLL/EXE; drop spike
DLLs.**

**6.3 Duplication.** 667 blobs are tracked more than once (2,095 extra copies), which wastes **188 MB of checkout**.
Example: `dungeon_theme.mp3` (2.9 MB) and `chapel_theme.mp3` (2.6 MB) are each tracked 6 times (`game/`, `ours/`,
`reference/`, `spikes/world`, `spikes/rig`, `spikes/perf`). `spikes/` is 2,343 files / 196 MB, `ours/` 316 files /
18.8 MB, `analysis/` 2,100 files. **Act: lead: archive `spikes/` and `ours/` out of the main tree.**

**6.4 Stray files at the root.** `dumps_ours.log` and `dumps_ref.log` (141 and 166 bytes: one Godot banner and "DUMP done ->
C:\Users\<owner>\Documents\GitHub\RealmGDX/dumps/..."). `.gitignore` ignores `dumps/*.log` but not these. `Play_M2.bat`
launches the M2 inn from a hard-coded personal path. 78 `.log/.dmp/.tmp/.bak` files are tracked (43 in
`spikes/perf/results`). The working tree also has 10 untracked `.uid` files under `game/actors/player/` (not in git).
**Act: lead.**

**6.5 `reference/` and `analysis/`: licence questions (not read deeply).** `reference/` (312 files, 16.5 MB) is the
original REALM author's early test build: `README.txt` ("REALM - early test build"), launch `.bat` files, 61 `.gd`, 15
shaders, 71 `.mp3`. `.gitignore` keeps out its `engine/` but tracks the rest. CREDITS.md §1 says it is used "with the author's
blessing" and "**written permission should be archived** prior to any public commercial release". Yet the repo is
public now. CREDITS.md §5 says "No third-party audio ... bundled", but the 71 mp3 (and their copies in `game/audio`)
come from that build, so the ledger contradicts itself. **`analysis/ghidra/` holds 949 Ghidra-decompiled `.c` files**
(`analysis/ghidra/decomp/1418550a0.c` ...) plus `DecompileVoxel.java`, apparently of the author's custom Godot fork
binary, and `analysis/doctool/` holds 1,111 engine doc XMLs. Publishing decompiled output of someone else's binary is a
licence question even with a blessing. **Act: owner: get written permission covering `reference/`, the audio and
`analysis/ghidra/`. Otherwise remove them from the public tree (and from history).**

---

## Method notes (so a later run can repeat this)

- String-literal scan: a regex over `"..."` per line, ≥3 words, skip `#` comment lines; non-test = path has no
  `/tests/`; player-facing approx = also drop `push_*|print|assert|error` and `/tools/`. JSON scan: every string value
  of ≥4 words, skipping `doc|_doc|notes|comment` keys.
- Theme leak: fantasy symbols minus prehistoric symbols, values matched against a 40-word fantasy-noun list.
- Not done: running Godot; reading each toast in place; checking that every `%s` is filled at its call site.
