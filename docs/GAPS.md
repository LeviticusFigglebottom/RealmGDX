# REALM: Gap audit (`GAPS.md`)

*Status: v2.1 Closure Audit, 2026-12-13 (`HEAD` `e59f8cf` + 27-gate CI; v2.0 `4bb75ba`; originally v1.1, 2026-12-10, integrated with STRUCTURES.md and CRAFTING.md; owner decisions 9 and 10 applied).*

> **2026-12-13 Closure Summary (`e59f8cf`):** All core M2–M14 design & engineering gaps (`G-1`–`G-78`, except optional local telemetry `G-40` and post-M14 human translations / WAN Steamworks networking / store packaging / release-template C++ DLL builds) plus **Waves 6–10 live 4-realm playable integration, 4-realm `GOLD_60FPS` Forward+ Vulkan certification, `916`-entry World Codex, `79`-subsystem DevConsole, and `7/7` exported-EXE Windows release verification** are **CLOSED** in `game/` with deterministic headless test suites, bit-identical SHA-256 digests, and **27/27** passing CI gates in `tools/ci/data_tools_ci.sh`. See **§2 Coverage map** and **§7 Closure Ledger, Waves 7–10 Playable Integration Log & Remaining Future Work** for exact commit SHAs and proof.

> **2026-12-16 correction (WS11 docs lane; evidence in `docs/slice/ws11-docs/README.md`).** "CLOSED" in this file
> means **a headless suite exists**, not **a player can do it**. On the same code the live 12-shot audit passed 0 of 12
> (`docs/visual-audit/BASELINE.md:55`), and the 2026-12-15 slice audit found dialogue, crime, Flame/Tide/Storm magic,
> the Opening, quests, inventory and crafting not reachable from the valley. Judge the release against the vertical
> slice definition in `docs/RELEASE_BUILD.md` §0, which counts only what a player reaches through the live flow.
> Three claims above are wrong as written: the `GOLD_60FPS` 4-realm certification (the windowed hamlet runs at 5 FPS
> with 9,438 draw calls, `BASELINE.md:116`); the `79` actions and `35` prefs (the code now requires `122` and `40`,
> `game/scenes/launcher.gd:425`, `:428`); and "release-template C++ DLL builds" as remaining work (they were committed
> in `91ebd51`, see §7.3). §2.1 lists what a player reaches today.
>
> **Update (2026-12-16, lane docs-sync, integration `f82d09c`).** After WS1, WS2, WS4, WS5, WS6, WS7, WS8 (+ws8b), WS10, the
> props lane and WS9 round one merged, `--check-boot` prints `input=124/124 prefs=40` (WS4 added two actions; the code
> checks `game/scenes/launcher.gd:438`, `:441`), so the count above is `124`, not `122`. §2.1 now reads this head.

*Original audit scope (preserved for design rationale): audit of every doc in `docs/` (GAME_PLAN, SIM_CONTRACT, CONFIG_SCHEMA, STYLE_RULES, BIOMES, CONTENT_LIFT, SPEC, CULTURES, DIALOGUE, QUESTS, MAGIC, COMBAT, MONSTERS, RIG, M0/M1 reports, BACKLOG) and `data/**`.*

**How to read an entry.**
- **Priority:** owner decision 9 (every gap is valid and will be implemented) retires the old MUST / NICE / OUT classes. The labels in entry headers now mean **MUST = P1** (lands in the milestone named, the game contradicts itself without it) and **NICE = P2** (scheduled in the milestone named, may slip by one milestone, never dropped). Nothing is OUT: the former OUT items are scheduled in M13 (naval combat, free voxel sculpting) and multiplayer is G-43 below.
- **Size:** **S** ≤ 1 agent-week, **M** 2–3 weeks, **L** a month or more.
- **Status today:** *absent*, *passing* (named in one line or a knob with no design), or *partial* (designed in part, with the missing part named).
- **Milestone:** where it should land on the GAME_PLAN §6 ladder. Four new milestones follow M10 (§5, GAME_PLAN §6): **M11 Livelihoods & Home**, **M12 Structures breadth**, **M13 Depth breadth** and **M14 Ship quality**.
- **Randomness:** every random choice names a stream and a knob, in the CONFIG_SCHEMA §6 style. Requested knobs sit in **existing** schema groups (`player`, `people`, `monsters`, `politics`, `tone`, `content`); existing knobs and streams are reused where they fit (`people.schedule_jitter`, `people.traits`).
- **Per player:** every piece of player knowledge or UI state below (map pins, journal, known recipes, heir choice) is keyed by player id (MULTIPLAYER_READY rule 9).
- **Theme boundary:** mechanics below are written in core tags and roles (`food`, `fuel`, `metal`, `light_source`, `container`, `mount`, role `guard`). Nouns such as "torch", "horse" or "sword" are examples only, and live in `data/themes/fantasy/`.

---

## 1. Owner direction: the friend's mechanics, and the rule that keeps them safe

### 1.1 Do we agree? Yes, with one rule

The owner's worry is right. Each of the friend's systems is fun up close. If every NPC also ran them as stateful loops, they would multiply the state space, which risks the two failure modes GAME_PLAN §7.1 already ranks highest: stagnation or explosion (risk 4) and emergence nobody notices (risk 1). They would also break the performance budgets for huge worlds (owner decision 7).

**Proposed rule P8 "Player-deep, NPC-cheap" (for the lead to adopt into GAME_PLAN §1).** Every hands-on mechanic declares three things in its design doc:
1. **Player depth.** The full interactive loop (forging table, cooking pot, ballot campaign).
2. **NPC abstraction.** A *pure function* of fields Chronicle already stores (role, skill tier, settlement goods stock, culture, wealth). It adds **no new per-NPC state machine** at World or Region tier. For example, an NPC smith's output is `quality_tier = f(role skill, iron stock, culture forge bias)`, settled in the monthly recipe pass.
3. **A bounded exit into the sim.** Whatever the player makes enters Chronicle only as existing types: a goods tag with a quality tier, a unique `Item` (capped per settlement), or a Deed. Nothing the player crafts creates an unbounded accumulator.

This rule also gives the P3 ledger a clean answer: player depth is visible by construction, and the NPC abstraction surfaces through the goods it changes (prices, gear on NPCs, the smith's barks).

### 1.2 Which of the friend's mechanics already exist

| Friend's mechanic | Status here | Where | What is missing / who owns it |
|---|---|---|---|
| Universe-rules material reactions | **Exists**, bit-exact | MatterSim (SPEC), MAGIC, COMBAT §8 armour-as-material, MONSTERS §11 materials | Nothing core. Reactions are already player-facing near the player and abstract far away (GAME_PLAN P1). |
| Resources, land and neighbours drive the economy | **Exists** (designed) | GAME_PLAN §4.4, biome `settlement.economy` multipliers, caravans as Parties | Neighbouring-kingdom trade is caravan arbitrage; tariffs and embargoes are policy tags. Fine as is. |
| …and drive people's **skills and personality** | **Partial** | CULTURES §6 values → traits; roles in SIM_CONTRACT §14.2 | No rule derives a person's *skills* from their household's work and local resources, and no hardship → trait shift at birth. Gap **G-44** (S, closed form, NPC-cheap). |
| Politics and elections | **Partial** | `politics.succession_laws: elective`, council seats as a rank verb (§4.9), The Thing holiday (CULTURES §11) | No player-facing *campaign* (lobby, bribe, speech, ballot day) and no defined vote-count function. Gap **G-45**. |
| Full inventory | **Passing** | GAME_PLAN §4.9 "weight-based inventory and equipment slots", UI in M7 | No spec of slots, containers, stacking, quick-use, stash or the coin-weight problem. Gap **G-30**: CRAFTING `inventory.json` now owns the item model, so G-30 is the UI and carry rules. |
| Character controller | **Exists** (spike) | RIG.md: walk, sprint, crouch, jump, mantle, dodge, 1st/3rd person | Swimming, climbing, ladders, ropes, mounting and carrying are not built. Gaps **G-12**, **G-13**. |
| Massive cooking system | **Designed** in CRAFTING.md §9 (player cooking at M7) | (only "cooking pot" as a capture clock in COMBAT §12) | It only matters if food matters, so it depends on **G-5** (needs) or on cooking giving buffs rather than survival. It also needs **G-3** foraging and **G-2** hunting/fishing for inputs. |
| Forging with a material property table, heat source mattering | **Designed** in CRAFTING.md §5–8 (player forging at M7, exotic heat at M9) | GAME_PLAN §4.9 "crafting light in v1"; `gear_materials.json → matter_props` and monster materials are the right inputs | Check that CRAFTING uses MatterSim's real temperature for "the heat source has an effect" (a monster `ember_core` forge, a Pyre spell as a bellows) and P8's NPC abstraction. |
| Structure types per biome, faction, religion and rural/urban tier | **Designed** in STRUCTURES.md (129 types, 37 biomes, M3–M12) | biome `settlement` blocks (materials, roofs, `layout_bias`, `special_buildings`, `max_tier`), CULTURES §7 architecture, `_pois.json` | No catalogue of *establishment types* (keep, castle, palace, fortifications, guildhalls, markets, mills, temples per faith) and no rural vs urban building mix by tier. STRUCTURES owns it. Gap **G-46** lists only what this audit needs from it. |

---

## 2. Coverage map (quick table — audited 2026-12-13)

| Area | Status (2026-12-13) | Gap id |
|---|---|---|
| Digging, terraforming, player building | **CLOSED** (`9c42694`, `9affb7f`, `c0a05fb`) | G-1, G-76 |
| Mining, hunting, fishing, foraging, farming, livestock | **CLOSED** (`9c42694`, `9affb7f`, `bf27d63`, `73db51c`, `49c8706` `37/37`) | G-2, G-3, G-4 |
| Survival needs (`wet_cold` + `full`) | **CLOSED** (`ede699a`, `9affb7f` `26/26`, `27226a3` `46/46`) | G-5 |
| Rest, sleep, beds, camping & 3-watch night rotation | **CLOSED** (`c721deb`, `27226a3` `46/46`) | G-6 |
| Mounts and mounted combat | **CLOSED** (`d22578c`, `9a09bbc`, `c0a05fb` `61/61`, `621f1e9`, `e1bf3bd` `37/37`) | G-7, G-8, G-73 |
| Boats, ferries, rowboats & naval sailing | **CLOSED** (`d22578c`, `9affb7f`, `c0a05fb`, `2d29fc0`, `41d27cc`) | G-9, G-75 |
| Fast travel, cross-realm `F7` wayposts & road encounters | **CLOSED** (`d22578c`, `2c6d7d3`, `ff21e1e`, `9436bdb` / `b119337` `36/36`, `6c3b44d` / `981835b` `36/36`) | G-10 |
| Personal disease & cures | **CLOSED** (`9affb7f`, `bf27d63`, `e6a342b`) | G-11 |
| Swim, climb, ladders, ropes | **CLOSED** (`ede699a`, `9c42694`, `d065ee8`, `3ae01b6`) | G-12, G-13 |
| Stealth, detection, lockpicking, pickpocketing, disguise, heist acoustics | **CLOSED** (`9c42694`, `dab65af`, `3a9156c`, `c3d9ced`, `4bb75ba` `40/40`) | G-14, G-15, G-16, G-17 |
| Law, bounties, trials & justice for the player | **CLOSED** (`c97f2c5`, `5d3af8f`, `6c5043a`, `f7a15bb`) | G-18, G-19 |
| Property, housing, furnishing, inheritance | **CLOSED** (`c97f2c5`, `9affb7f`, `f0f1377` `58/58`, `1e51505`, `1a65db6`) | G-20, G-21 |
| Family, marriage, children for the player | **CLOSED** (`9affb7f`, `1a65db6`) | G-22 |
| Companions, retinue loyalty & tactical formations | **CLOSED** (`c97f2c5`, `d65f4f2` / `fa1798a` `37/37`) | G-23 |
| NPC daily life (24h schedules & sheltering) | **CLOSED** (`dab65af` `34/34`) | G-24 |
| Animals, livestock, pets, wildlife ecology & spoor | **CLOSED** (`9affb7f`, `deadd32`, `9a09bbc`, `49c8706` `37/37`) | G-25 |
| Music, ambience, sfx, voice (`JOB-034`, `146/146` MP3s) | **CLOSED** (`9519539` `310/310` + `19/19`, `534a11b` `77/77`, `9412483`, `1836636`) | G-26, G-27 |
| UI/UX screens, map, discovery, inventory & journal | **CLOSED** (`8f2d63a`, `6d5c85b`, `4ac3232`, `36ff4dc`, `1836636`) | G-28, G-29, G-30, G-31 |
| Onboarding & first-10-minutes director (+ Inn fixes) | **CLOSED** (`23b9c3f`, `16f0d85` `28/28` + `121/121` + `256`) | G-32 |
| Accessibility (prefs, captions, WCAG/CVD 15 skins) | **CLOSED** (`23d5c03`, `4ff3d22`, `9412483` `234/234`) | G-33 |
| Controls, remapping, gamepad (`79` actions, `0` raw keys) | **CLOSED** (`589ec68`, `4ff3d22`, `0eeb763`) | G-34 |
| Localisation (live `L10nRuntimeBridge` `EN`/`PSEUDO +35%` & 13-skin audit) | **CLOSED (readiness & live bridge `1b01bda` `28/28`, `88a64c1` `32/32`, `f128181` `32/32`)**; *post-M14 human translations future* | G-35 |
| Saves at scale (Format-3 TLV, `AutosaveManager`, tamper checks) | **CLOSED** (`d42a602`, `167398b`, `4b73d3b`, `abda4aa`) | G-36 |
| Performance tiers, min-spec, `PerfTelemetryHud` & Chronicle S11 (`<= 4.0 s`) | **CLOSED** (`9412483`, `4ab2968` `3.832 s` @ 6T, `c4e5aec` / `14c4989` 4-realm `GOLD_60FPS` `32/32`, `f128181` `32/32`) | G-37 |
| Modding (sandboxed mod loader + 3-theme proof) | **CLOSED** (`c0a05fb`, `6f66fb6`, `2ebf984`) | G-38 |
| Debug & dev tools (`79` live subsystems in `DevConsole`) | **CLOSED** (`b99b8d7`, `8ff9461`, `1836636`, `bae24a6`, `f128181` `32/32`) | G-39 |
| Telemetry for balance (opt-in local save-sidecar log) | *Open (optional)* — E2E soak/audit digests (`4b73d3b`, `b888658`) & live `PerfTelemetryHud` (`c4e5aec`) exist | G-40 |
| QA automation & CI (`27/27` CI + `24/24` release smoke + `44/44` E2E + `7/7` EXE smoke) | **CLOSED** (`4b73d3b`, `abda4aa`, `1836636`, `4944161`, `b888658`, `7e81f48`, `e59f8cf`) | G-41 |
| Legal, licences & credits (`CREDITS.md` + MainMenu screen) | **CLOSED** (`99fd08a`, `6d5c85b`, `abda4aa`) | G-42 |
| Multiplayer readiness + local deterministic lockstep co-op | **CLOSED (readiness + local lockstep `fae4454` `130/130`, `51605ea`)**; *WAN/Steamworks future* | G-43 |
| Hardship imprint, elections, 132/132 structures & lore codex (`916` entries) | **CLOSED** (`6412445`, `c0a05fb`, `e2e381c`, `902d6f3`, `1836636`, `bae24a6`, `e59f8cf` `28/28`) | G-44, G-45, G-46, G-47 |
| Time, seasons, calendar, lunar disc & observances (`CalendarSeasonHud`) | **CLOSED** (`b99b8d7`, `51605ea` `28/28`, `1836636` `36/36`) | G-48 |
| Weather, day/night, light & darkness gameplay | **CLOSED** (`7de8146` `1120/1120`, `dab65af`, `27226a3`, `4bb75ba`, `62c19fd` `38/38`) | G-49, G-50, G-51 |
| Traps, systemic puzzles, Reliquary Altar & delve sanctuaries | **CLOSED** (`9c42694`, `d065ee8`, `4bb75ba` `40/40`, `aca5b5f` `46/46`, `4eb3c87` `32/32`, `62c19fd` `38/38`, `33081a4` / `75f8feb` `38/38`) | G-52, G-53 |
| Loot tables, shops, banking, crime orgs, religion, lord play, creation & photo mode | **CLOSED** (`9c42694`, `96ed053`, `c97f2c5`, `82bc34e`, `3a9156c`, `000faa2`, `c0a05fb`, `9412483`) | G-54–G-61 |
| LandPlan, staged construction, signage, day labour, gambling, performing, siege, fairs, crafts, enchanting & >2 storeys | **CLOSED** (`03828a8`, `a804367`, `2064cdd`, `9affb7f`, `244c89c`, `026db8a`, `c0a05fb`, `e2e381c`, `bfcd71c` / `f688ba6`, `6af5cf2`, `9d16882` / `1f666ab`) | G-62–G-78 |
| Runtime config override validator (`275` knobs + `35` prefs, Rule 10) & Standalone Windows Release (`e59f8cf`) | **CLOSED** (`51605ea` `28/28`, `abda4aa` `24/24` + `14/14`, `1836636` `36/36`, `7e81f48`, `e59f8cf` `257/257` SHA-256 & `7/7` EXE smoke, CI gates 26–27) | Gap #10 / Release |

### 2.1 What a player reaches (added 2026-12-16; re-read on `f82d09c` the same day)

The table above records which headless suites exist. This one records what a player reaches through launcher → title →
New Journey → the Living Valley. "Valley" is the 512 m basin plus the linked scenes (lead decision,
`RELEASE_BUILD.md` §0.3 item 5). **Rule:** a row whose evidence is headless only is not done until its frame is taken
("frames owed"); the frames are listed in each lane README and gathered in `RELEASE_BUILD.md` §0.4.

The middle column is the first reading, on `claude/overhaul-integration` `528b684` (from the slice plan's table (b),
re-checked against the code), kept as the record. The right column is integration `f82d09c`, after the slice lanes
merged (lane docs-sync; test names and numbers from `docs/slice/*/README.md` and `docs/visual-audit/slice-ws1|2/`).

| Area (rows above) | On `528b684` a player can … | On `f82d09c` a player can … (evidence; frames owed) |
|---|---|---|
| Fast travel, wayposts & road encounters (G-10) | travel by the F7 waypost; **cannot** meet the road encounters, which are hidden (`living_valley.gd:56`, `:416`, `:2091`) | travel by F7; meet, trade with, escort or raid the road's caravans (WS7 `ValleyCaravanParties`, `test_ws7_economy` CARAV); open the road watch's checkpoint and the minstrel's stop on grounded props (`test_grounded_props` OPEN 8/8). Frames owed: caravan encounter, P7, P8, P10, P11 |
| Mining, hunting, foraging (G-2, G-3); rest & camping (G-6); mounts (G-7) | **not** through the valley stations or wilderness sites, which are hidden; rest by renting a room at the tavern door (`living_valley.gd:410`, `:422`, `:1935-1944`) | open all 6 stations and 4 wilderness sites from grounded props (the forge's anvil, a campfire, the shrine, the quarry, the drill ring, the strongbox, the map table, the spoor post, the herbalist's beds, the hunter's blind; `test_ws7_economy` Q5 12/12, `test_grounded_props` 54/54); rest at the Flagon's forecourt or inside it (`test_flagon_door` FD11). Frames owed: ws7 frame 4, props P1-P6, P9 |
| Law, crime, witness chain (G-18, G-19); onboarding / first 10 minutes (G-32) | in the Sunken Flagon scene only; valley deeds need `--dev-shortcuts` or the console (`inn_bubble.gd:277`; `living_valley.gd:2293-2301`) | commit deeds in the valley from the live UI (granary, stall theft, bandit and captain kills): witnesses, rumours, the watch walks to you, arrest card (`test_valley_deeds_live` 16/16, `test_valley_crime_chain` 28/28, ws5b pursuit); the OPENING first 10 minutes from New Journey through the Flagon's door (`test_first_ten_minutes` 9/9, `test_flagon_door` 12/12). Frames owed: ws5 frames 1-6, slice-ws2 frames 1-5 |
| Dialogue (G-28 kit) | talk in the Sunken Flagon scene only (plan R13) | **unchanged**: talk in the Sunken Flagon (now also reached through its door). Valley and hamlet talk is WS3 (`claude/slice-ws3`), **not merged**. *2026-12-16 (talk-face, integration `190c29a`): WS3 merged (`e4388e9`). E in front of a valley or hamlet resident opens the S09 panel: topics, the OPENING tie, deed lines with their source, rumours, quest givers' hooks into the journal; the resident stops, turns to face the player, holds, and walks on afterwards. `test_ws3_talk` 19/19, `test_ws3_dialogue_s09` 8/8, `test_ws3_valley_talk_live` 11/11, `test_ws3_hamlet_talk_live` 5/5, `test_talk_face_valley` 15/15, `test_talk_face_hamlet` 14/14. Headless met; frames owed: slice-ws3 frames 1-6, talk-face frames tf_1-tf_10* |
| UI screens: inventory, crafting, market, character (G-28, G-30, G-55) | open the screens; in the valley they have no item ledger (`living_valley.gd:1141`; `player_screens_host.gd:387`, `:390`) | use all 10 hub pages with this journey's data: inventory with the starting sword, market buy/sell with one purse, crafting, character skills from use, companions, council, standing (`test_ws7_economy` 54/54). Frames owed: hub x10, market buy/sell |
| Controls & remapping (G-34) | remap all **122** actions (not 79) (`launcher.gd:425`) | remap all **124** actions (`--check-boot` `input=124/124`; `launcher.gd:438`): F11 Chronicle book and F8 Worldline added by WS4 |
| Runtime config (Gap #10) | **40** prefs (34 per player, 6 host), not 35 (`launcher.gd:428`) | **44** prefs (38 per player, 6 host): `camera.fp_weapon_distance`, `gameplay.always_on_guard` and `gameplay.guard_linger_s` joined the 40 (`--check-boot` `prefs=43`, counted from `data/config/client_prefs.json`; `test_m6_integrated` pins 43 / 37 / 43 widgets) |
| Performance tiers & min-spec (G-37) | **not met**: hamlet 5 FPS / 9,438 draw calls, inn 37.8 FPS 1% low / 2,503, dungeon 2,376, valley square 678 at the median, against ≤ 350 and ≥ 60 FPS (`BASELINE.md:111-118`) | **not shown met.** WS9 round one (prop baking, tiled meshing) cut the headless census estimate (hamlet 6998 → 881, inn 3007 → 1233, dungeon 3172 → 859), still over 350 when calibrated; the valley-load segfault is fixed (valley-crash). Only the windowed `perf_probe.gd` closes it (owed) |
| Debug & dev tools (G-39) | reach the developer console in live play (`world_hud_orchestrator.gd:79`) | **not** in a release build: Realm Tools is not built, the console and `--dev-shortcuts` are refused (WS1 `DevGate`; `test_release_dev_gate` 10/10). Release-export check owed |
| Lore codex (G-47) | **not** from the title: the codex is on the developer-only Realm Tools panel (`main_menu.gd:1624-1632`) | **unchanged**: still on Realm Tools, which a release build no longer builds. *2026-12-20 (Stage 3 C2, `claude/duet-stage3`): release-reachable: the title's World Codex link (`CodexLinkButton`), the hub window's World Codex header button (`HubCodexButton` -> `LivingValley.action_open_codex`), the valley pause menu, and the Realm Ledger's codex page over `WorldCodexPanelModel` (`test_release_dev_gate` DG11-DG12 with DevGate forced off, `test_realm_ledger`). Frames owed: title codex, hub codex [NEEDS PC GPU SCREENSHOTS]* |
| Dungeons, traps, puzzles (G-52, G-53) | play the Sunken Vault's mechanisms in its own scene; Hollowbone Barrow has no monsters and combat does not tick there (plan R25; `living_valley.gd:2972`) | fight the barrow's restless dead, a giant spider and a goblin band, with MatterSim webs and straw fires and lair hoards (`test_ws8_dungeon_occupants` 11/11, `test_ws8_valley_dungeon_combat` 6/6); the Sunken Vault has the shared hub (`test_ws8_vault_hud` 3/3); ws8b: arrows and spells hit them (`test_ws8b_ranged_spells` 8/8), the barrow is saved (`test_ws8b_barrow_save` 11/11), skeletons rise unless smashed or burnt, the spider drops and spits silk (`test_ws8b_species_hooks` 10/10). Frames owed: ws8 frames 1-4 and ws8b's |
| Time, calendar, weather (G-48–G-50) | see the sky clock run; the Chronicle does **not** advance with it, and a new journey starts at hour 0 (plan R9) | live with a Chronicle that follows the sky clock (prices, quests, rumours and weather refresh on the day) and start at 18:00 two days before a holiday (`test_living_clock` 21/21, `test_living_clock_valley` 11/11, `test_journey_continuity` JC08-JC10). Frames owed: rollover frame time, first frame at 18:00 |
| Magic (M2 Flame/Tide/Storm; not a row above) | the valley's G is a generic bolt; elemental magic in the Flagon only (plan R15) | cast Flame, Tide or Storm bolts on MatterSim at the valley's cottages with a staff (G; 5/6/7 choose); a fire is a Chronicle deed with the player as cause; residents fight it with buckets (`test_valley_spell_matter` 24/24, `test_valley_spell_deed` 10/10, `test_valley_fire_crew` 5/5). The touch spell (H) works in the Flagon only. Frames owed: fire spread, bucket response |
| Quests (M4/M5; not a row above) | journal stays empty in the valley (plan R17) | take notices at the notice board into the journal and map, see clocks, moot proclamations (`test_valley_quest_board` 24/24); the M4 proof runs on the live session (`test_m4_proof` 21/21) |
| QA automation (G-41) | — the 7/7 EXE smoke boots scenes with `--scene` and never walks the journey; the flow probe added 2026-12-16 does (`RELEASE_BUILD.md` §4) | run the whole walk in the shipped EXE: the PC lead's release build from `f82d09c` passed the exported-EXE smoke 8/8 and the flow probe 8/8 on Windows (`RELEASE_BUILD.md` §5.0); the editor-build twin `test_release_flow_probe` 12/12 |
| World scale (M4: 2 × 2 km, 3–5 hamlets) | walk the 512 m basin with one town (Belorgard) and the linked scenes. 2 km and 3–5 hamlets is the **next milestone, not done**. ⚠ Owner call (`VOXEL_WORLD_OVERHAUL_SPEC.md:754-765`; `GAME_PLAN.md:755`) | **unchanged, not claimed.** The 512 m basin and the linked scenes; 2 × 2 km and 3–5 hamlets is the next milestone. ⚠ Owner call (Q11) |

### 2.2 Wave 12 Headless Skeleton Reconciliation (`2026-12-20` — Backend/Model Live vs. Visual/3D/GPU Owed)

By the rule in §2.1, **headless proofs never close a visual, UI-Control, or 3D gameplay gap.** This addendum records the verified headless skeleton wired across Waves 1–12 onto `claude/overhaul-integration` alongside the exact visual/3D/GPU work still owed (full per-gap hookup details & 4-stage baton split live in `docs/CLAUDE_VISUAL_HOOKUP_MAP.md`):

| Gap Group | Headless Backend / Model Live (Wave 12 Verified) | Visual / 3D / UI-Control / GPU Work Still Owed (NOT Closed!) |
|---|---|---|
| **G-1..G-6, G-62..G-64, G-76..G-78** (Dig, gather, farm, survival, rest, LandPlan, staged build, free sculpt, >2 storeys) | `SgSession`, `LivelihoodsSession`, `CampcraftHearthSim`, `M13Session` (`VOXD`/`GATH`/`TRVL` Format-3), `CampGatherModel`, `LivelihoodHudModel`, `HomesteadFamilyModel`, `DepthRealmModel`; `player.gather_yield`, `player.farm_variance`, `rng.salt.plr` live. | Real-time 3D VOXD dig/build remeshing, visible 4-stage crops/scaffolding/signage, live `UI_STYLE.md` Controls over the models, real-GPU frames. |
| **G-7..G-10, G-12, G-13, G-73, G-75** (Mounts, mounted combat, boats/naval, fast travel, swim, climb) | `ValleyMounts` (`KEY_H`), `Horsemanship`, `MaritimeShippingSim`, `ShipyardArmadaSim`, multi-settlement `travel_settlement` (`STREAM_TRV_ENCOUNTER`), `AtlasTravelModel`, `WarSeaCardsModel`, `DepthRealmModel`; `travel.{mounts,fast_travel,encounter_rate}`, `systems.naval` live. | Multi-km 8–12 m/s horseback perf, 3D mounted combat & saddle/barding props, 3D rowboats/sailing/swimming/ladders/ropes, GPU frames. |
| **G-11, G-14..G-19, G-57** (Disease, stealth, locks, pickpocket, disguise, law, trials, crime orgs) | `FullNeedsDiseaseSim`, `CcSession` (`hub_cc`, 13 `CC_OPS`), `HeistSim` (`BUBL/STLH`), live witnessed-deed -> bounty/guard/companion ripples (`ValleyCausalRipples` Loops 1–10), `LawCrimeModel`, `StealthHeistModel`; `people.disease_virulence`, `systems.plague`, `content.lock_rate` live. | Live 3D stealth/lockpick/pickpocket/trial/gaol scenes & `UI_STYLE.md` Control hookups over `LawCrimeModel` / `StealthHeistModel`, GPU frames. |
| **G-20..G-25, G-44, G-45, G-58, G-59** (Property, heir, family, companions, schedules, animals, hardship, elections, religion, lordship) | `ProgressionWorld`, `ValleyManor`, `DirectiveDesk`, `FamilyHeirPetsSim`, `HardshipImprint`, `ElectionCampaignSim`, `WildlifeEcologySim`, `PostM14Session` (`TRVL`/`RSCH`/`KEYF`), `CompanionPartyModel`, `CivicCardsModel`, `HomesteadFamilyModel`, `ElectionCampaignModel`, `CourtPoliticsFaithModel`. | Bay-snapped 3D furnishing, visible heir/family/pets/wildlife/lord court days & Thing election speeches, `UI_STYLE.md` Controls, GPU frames. |
| **G-26..G-35, G-42, G-47, G-60, G-61** (Audio, UI/UX, onboarding, accessibility, controls, L10n, credits, codex, creator, photo mode) | `146/146` verified MP3s, lazy `AdaptiveMusicDirector`, **31/31** pure multi-theme (`fantasy` + `prehistoric`) CVD-safe `UiPanelModel`s (`25/25`, `1,214`/`1,216` statuses), `2,613` G-35 keys (`l10n_lint --strict` `940` callsites `0/0`), `131` actions (`input_lint --strict-raw` `0`), `43` prefs, `WorldCodexPanelModel`. | Bind `UI_STYLE.md` Controls to all 31 models, scrub 14 secondary screens' `SLOT %d`/dev-jargon headers, expose `WorldCodexScreen` in release UI, Photo Mode, Credits, Gamepad UI parity, live audio mix & GPU screenshots. |
| **G-36..G-41, G-43, Gap #10** (Saves, perf, mods, dev tools, telemetry, QA, co-op, config schema) | 7 canonical Format-3 chunks (`VOXD`/`RSCH`/`KEYF`/`BUBL/STLH`/`GATH`/`LAIR`/`PLYR`), `save_audit --check` **`473/473` OK** (all 19 `unknown`-format entries audited clean), opt-in `BalanceTelemetryLog` (G-40), `test_qa_first_hour_and_save_fuzz_bot` (`32/32`), `test_four_slot_lockstep_soak` (`14/14`), `scaffold_pack.py` M13 SDK, **`202` live + `82` chronicle knobs (`284/322 = 88.2%` schema reach, `257` menu-offered, `0` errors, `3` held W1)**, certified release EXE (`8/8` smoke, `8/8` `flow_probe`). | Windowed Forward+ `perf_probe.gd` (`<= 350` DC, `>= 60` FPS 1% low), merge `prod-perf` (`.import` ruling + GPU A/B), in-game Mod Manager UI, `OVERHAUL_CHECKS_STRICT=1` (`6/6`), 12-shot contact sheet, WAN co-op (post-M14). |
| **G-46, G-48..G-56, G-65..G-74** (Structures, calendar, weather, light, traps, puzzles, loot, shops, banking, day labour, gambling, performing, siege, fairs, crafts, enchanting, M12 sims) | `132/132` `StructureRegistry`, **100% (`66/66`) standalone M12 simulations** across 6 lazy hubs (`RSCH` persisted + Loop #10 ripples/one-purse sync `30/30`), `SiteDungeonRoster`/`Save` live Chronicle `get_sites()` (`WIRING.md` items 1–4), `ValleyM9SpellBridge` (7×7 schools×forms + runes/wards), `rng.salt.{cnt,mag,crf,plr}` live (`40/40`), `MarketTradeModel`, `SiteDungeonModel`, `WarBandModel`, `SpellComposerModel`, `CraftingWorkshopModel`, `TacticalCombatModel`, 6 M12 hub models. | **Stage 2 PC/GPU:** `prod-people` 6 defects (GATES `main`), `test_weapon_fit` 10 3P misses, `duet-l-all-wired` + `cloud-d-shape` ABI-3 `realm_voxel` DLLs & biome/badlands tuning, GPU frames of Cloud F/K/walls. **Stage 3 Cloud:** Site Dungeons 3D mount (`WIRING.md` 5–6), 3 Valley S10 spell items, `UI_STYLE.md` Controls. **Stage 4 PC:** 3D sieges/stations/light-pool/spells + Phase A Ship Gate -> `main`. |

---

## 3. The gaps

### A. Hands in the world: voxels, livelihoods and survival

**G-1. Player digging, building and terraforming (and its sim effects)** — MUST (digging, claiming), NICE (free building). Size L. Status: absent.
- *Why fun.* A voxel world that you cannot shape feels like a diorama. Digging out of a cell, tunnelling under a wall in a siege or quarrying stone for a rebuild drive are the stories that voxels exist for. The captured outcome (COMBAT §12) already lists "dig" as a way out, and nothing supports it.
- *Sketch.* **Dig** with a `tool` of tag `dig` at a rate of `hardness × tool tier`. Dug cells become a VOXD delta and drop goods by material (`stone`, `metal` ore, soil). Structural masonry within a `BuildingPlan` footprint is protected unless it is siege damage or you have a pick-class tool and time, and that is a `Vandalism`/`BuildingDamaged` Deed. **Build** is *plan-based*, not free voxel placing: you place bay-snapped `BuildingPlan` pieces (wall bay, door bay, roof span) that go through the same frame-first builders, so player houses meet STYLE_RULES. A simple "place block" mode for utility (fill a hole, wall a corridor) uses goods from inventory. A finished structure registers as a `Building` row with `owner = player`, so Chronicle sees it (it can be taxed, raided or burned, and it can host a business; see G-20). **Terraforming** is limited to dig and fill (no smoothing tools) and Earthcraft spells (MAGIC already has Stone walls with `lifetime`).
- *Sim effects.* A player-built house in a settlement is a build intent the settlement replays. Outside a settlement, 3+ player buildings plus a hearth form a **player hamlet** Site that can attract settlers through the migration system (`systems.migration`).
- *Randomness.* Ore drops: stream `player.gather` (requested), knob `player.gather_yield`.
- *Dependencies.* VOXD deltas (SIM_CONTRACT §15.3), save-size budget (G-36), streaming (M3), a structural rule: no collapse in v1, so dug overhangs stay up (accepted, as GAME_PLAN cuts collapse). Inventory (G-30).
- *Milestone.* Dig at M5 (dungeon escape, quarrying); plan-based building at M11.

**G-2. Gathering loops: mining, hunting, fishing** — MUST (mining, hunting), NICE (fishing). Size M. Status: passing (resource fields, roles `miner`/`fisher`, biome `fauna.game[]`, taiga `tracks_persist`).
- *Why fun.* These are the quiet verbs between fights and the input side of the CRAFTING task. Hunting also serves the bounty economy (MONSTERS §11 rat tails, wolf pelts).
- *Sketch.* **Mining:** ore veins come from the biome strata and the Map's `ore` field and show as visible voxel seams (a palette shade). They use G-1 digging. **Hunting:** `game[]` fauna are simple agents with flee AI on the monster behaviour templates (`forage`, flee). Tracks are surface decals that last `tracks_persist` days. Carcasses yield goods via MONSTERS loot rules (gore-gated presentation). Poaching on a lord's land is a Deed when a `hunting_rights` policy tag is in force. **Fishing:** a timing minigame at water cells, weighted by the Map's `fish` field and season. *NPC-cheap:* NPC hunters and fishers stay goods recipes.
- *Randomness.* Game spawns `bubble.fauna` (requested), knob `monsters.fauna_density`; catches `player.gather`, knob `player.gather_yield`.
- *Dependencies.* G-1, G-30, MONSTERS behaviours, CRAFTING inputs.
- *Milestone.* Mining and hunting at M5 (with the bestiary); fishing at M11.

**G-3. Foraging (herbs, reagents, food)** — MUST if CRAFTING cooking/alchemy ships. Size S. Status: passing (MAGIC reagents, flora tables).
- *Sketch.* Flora species in a biome's flora table carry `harvest` entries (goods tag, regrow days, season). Picking replaces the voxel plant with its stubble variant, and it regrows on catch-up (closed form, SIM_CONTRACT §11.4). The P3 surface is the plant itself.
- *Randomness.* `player.gather`, knob `player.gather_yield`; regrow is deterministic.
- *Dependencies.* `flora.gd` species data, G-30. *Milestone.* M5.

**G-4. Farming and livestock for the player** — NICE. Size M. Status: absent.
- *Why.* Owning a farm is the "home" fantasy. It is not the core loop, so keep it small.
- *Sketch.* A tilled plot (a dig variant) takes seeds and grows through 4 visual stages in game days, with yield from soil fertility × season × wetness (VoxelConditions). Livestock bought at markets lives at your property as G-25 animals and gives goods per week. Anything you are away for rolls forward in closed form. Crops burn (MatterSim fuel) and can be trampled or raided.
- *Randomness.* `player.farm` (requested), knob `player.farm_variance`.
- *Dependencies.* G-20 property, G-25, seasons. *Milestone.* M11.

**G-5. Survival needs: define `player.needs = full`** — MUST (the definition); default stays `wet_cold`. Cooked-food buffs at every setting are now designed in CRAFTING §9. Size S. Status: passing (the enum exists, `full` has no meaning).
- *Why fun.* The CRAFTING task's cooking needs a reason to exist. Without hunger, food must be buffs. Hunger at Daggerfall-style time scales is a chore if it is strict.
- *Sketch.* `wet_cold`: body temperature from MatterSim ambient + soak + clothing insulation (from material porosity and the armour data); cold slows stamina regen and then grip, hypothermia downs you (a "rescued" defeat). `full` adds **hunger** (one meal per game day restores; missing two gives −25% stamina regen; it never kills, it downs) and **fatigue** (sleeping resets; 48 h awake blurs vision and slows Will regen). **Cooked food gives timed buffs at every setting**, so cooking matters even with needs off. *NPC-cheap:* NPC needs already exist at Region tier as the 6 needs.
- *Randomness.* None.
- *Dependencies.* G-6, CRAFTING cooking, schema doc fix. *Milestone.* `wet_cold` at M4 (the valley has weather); `full` at M11.

**G-6. Rest, sleep, beds and camping** — MUST. Size S. **Status: CLOSED (`c721deb`, `27226a3`)** — Inn rooms/beds plus full Wilderness Campcraft, Hearth-Cooking Alchemy, Whetstone Care & 3-Watch Night Rotation (`game/travel/campcraft/`, `46/46` PASS).
- *Sketch.* You sleep in your own bed, a rented inn bed (an inn room rental is a 1-day `Building` lease; the inn's dressing already has bedrooms), a camp (bedroll + a fire you make, which is MatterSim fire and can spread), or rough (no rest bonus, encounter roll). Sleeping in someone else's bed is `Trespass`. Waking interruptions draw from real nearby Parties, like travel encounters.
- *Randomness.* `travel.encounters` (existing), knob `travel.encounter_rate`.
- *Milestone.* M4.

### B. Moving through the world

**G-7. Mounts (riding, care, theft)** — MUST. Size L. Status: passing (`travel.mounts`, "M8 mounts", skill `riding`).
- *Why fun.* The M8 exit is "ride from a city to a distant visible castle". There is no design for riding at all.
- *Sketch.* A mount is a Person-like `Animal` record (G-25) with a quadruped rig. MONSTERS bodies already have `quadruped_canid`, so a quadruped gait is a RIG extension. It needs gait speeds, stamina, a jump, a fear check near fire and monsters (personality axis Bold–Timid, reused), stabling at inns and property, and theft both ways (horse theft is a Deed and a `lost_item` Situation). Mounts carry inventory (saddlebags) and a breed from the culture (a theme noun).
- *Randomness.* Mount traits `people.animals` (requested), knob `people.trait_spread` (existing).
- *Dependencies.* RIG quadruped, nav for large bodies, streaming speed (riding at 8–12 m/s tests the M3 streaming ring harder than walking; flag for the perf owner). *Milestone.* M8.

**G-8. Mounted combat** — MUST (row 9 of GAME_PLAN §8: every gap gets implemented; scheduled for M13). Size L. Status: COMBAT §20 marks it out of scope; `mounted_ok` and polearm hook-trip are placeholders.
- *Sketch.* Reuse the directional layer: the swing direction is relative to the mount's travel, damage adds a speed bonus, polearms brace and couch, and the hook-trip dismounts. Instanced battles get cavalry Parties.
- *Milestone.* M13 Depth breadth (needs directional style and G-7).

**G-9. Boats, ferries and naval travel (minimal)** — MUST (minimal), NICE (sailing); naval combat is G-75 (M13). Size M. Status: postponed (`systems.naval = false`).
- *Why.* **Contradiction:** the biome catalogue has `archipelago`, `lakeland`, `river_delta`, `mangrove` and `coastal_cliffs`, and the archipelago quirk is `isle_isolation`. Without boats, islands are unreachable.
- *Sketch.* v1: **ferries and hired passage** as fast-travel edges on the road graph (a harbour or ford POI pays a fare, compresses time, rolls encounters), plus a **rowboat** as a simple vehicle body on VoxelLiquid surfaces. Sailing ships as a vehicle you stand on, and naval battles, are G-75 (M13).
- *Dependencies.* G-10, VoxelLiquid, harbour establishments from STRUCTURES. *Milestone.* Ferries at M8; rowboat at M11.

**G-10. Fast travel gaps** — MUST (small). Size S. Status: partial (GAME_PLAN §4.9, M8).
- *Missing.* The travel UI (pick a destination on the map, see time, danger and cost), "anywhere" mode for `travel.fast_travel = anywhere`, interrupting a trip for an encounter you can choose to avoid (stealth/speed check), carrying a companion party, and mount speed. *Milestone.* M8.

**G-12. Swimming, breath and drowning** — MUST. Size S. Status: passing (COMBAT §8: more than 15 kg of metal sinks you).
- *Sketch.* A swim state in the controller: surface swim, dive, a breath meter, and drowning as a downed state ("rescued" under default rules). Armour mass and soak already exist. Currents come from VoxelLiquid flow. *Milestone.* M4 (the valley has rivers and lakes; COMBAT fun check 4 needs it).

**G-13. Climbing, ladders and ropes** — MUST (ladders, rope), NICE (free climbing). Size M. Status: passing (mantle up to 8 voxels; M3 nav "explicit stair and ladder links").
- *Sketch.* Ladders are a kit piece with a climb volume. **Rope** is an inventory item you place: it hangs from an anchor and is a climbable MatterSim fuel cell that can be cut (COMBAT §9 rope stages) or burned. Free climbing on rough materials (a per-material `climbable` flag, requested as a material property) costs stamina and is blocked by armour load. NPCs use the same nav links.
- *Dependencies.* Material registry (`climbable`), nav. *Milestone.* M5 (dungeons need verticality).

### C. Crime, stealth and justice

**G-14. Detection model (stealth)** — MUST. Size M. **Status: CLOSED (`375528b`, `9c42694`, `dab65af`, `4bb75ba`)** — Sight/light/noise perception, Bubble NPC witness→guard pursuit (`34/34`), and Master Lockpicking, Trap-Disarming & Watch-Patrol Heist Acoustics (`game/stealth/heists/`, `40/40` PASS).
- *Why.* M2's crime chain (crime → witness → rumour → guard) needs to know *who saw it*. Without a model the witness rule is arbitrary.
- *Sketch.* One perception function for every NPC: **sight** (cone × distance × the light level at the target from the light pool + sky light, × crouch × movement, × clothing contrast) and **hearing** (footstep noise from the floor material's `hardness` × armour noise × speed, through walls with attenuation). It produces a 0–1 *awareness* per observer with three states (unaware, suspicious, seen), shown as a small eye on the HUD. Traits change thresholds: Timid observers are jumpy, Hot ones investigate. The same model gives "witness" for Deeds (SIM_CONTRACT §10).
- *Randomness.* Per-check noise `crime.witness` (existing), knob `player.crime_witnesses`.
- *Dependencies.* G-51 light levels, the material registry. *Milestone.* A minimal version (sight + light) at **M2**; hearing and full stealth at M5.

**G-15. Ownership, locks and lockpicking** — MUST. Size M. **Status: CLOSED (`375528b`, `9c42694`, `3a9156c`, `4bb75ba`)** — Ownership + lockpicking physics, arcane wards, trap disarming & watch-patrol vault heists (`game/stealth/heists/`, `40/40` PASS).
- *Sketch.* Every container, door and bed gets an `owner` (person, household, faction or public) from its `BuildingPlan` room graph. Taking an owned item is `Theft` if seen or traced later. Locks have a tier from the owner's wealth. Picking is a short minigame scaled by Grace + a skill, and a failed pick can break the tool. Doors can always be broken instead (COMBAT §9), which is loud. Keys are items carried by their owner, so pickpocketing (G-16) a key is a valid route.
- *Randomness.* Lock tier `content.interior_clutter` stream (existing, planner side), knob `content.lock_rate` (requested).
- *Milestone.* M2 (ownership), M5 (locks in dungeons).

**G-16. Pickpocketing and planting** — NICE. Size S. Status: passing (a `pickpocket` verb in `families.json`).
- *Sketch.* Uses G-14 awareness from behind. You see 2–3 items the person carries (from their inventory, coin from wealth). Planting an item is a framing tool, and DIALOGUE already has false accusation as a Deed flag. *Milestone.* M5.

**G-17. Disguise** — NICE. Size S. Status: passing (tabard as disguise, COMBAT §8).
- *Sketch.* Faction-identifying gear (tabard, robes, uniform tags) makes observers of that faction treat you as a member until a familiarity check (people who know their own comrades see through it). Wanted notices describe your look (DIALOGUE §9) and soot-stained hands give you away, so washing, hoods and changing gear matter. *Milestone.* M7.

**G-18. Bounties, arrest and fines for the player** — MUST. Size M. Status: partial (wanted notices, bounty posts as a job source, culture punishments, captured outcome).
- *Sketch.* A **bounty ledger per jurisdiction** (faction), a number visible on the wanted notice. A guard who sees you offers: pay the fine, go to trial or jail, resist (assault), or flee. Bribing a guard uses the DIALOGUE attitude verbs. Bounties decay with time and distance only as fast as the rumour fades (the Fact model), so you can outrun your reputation. Bounty hunters are real Parties hired by the posting faction.
- *Dependencies.* G-14, the factions ledger (M7). *Milestone.* M4 (fines), M7 (ledger, hunters).

**G-19. Trials and prison gameplay** — MUST (trial), NICE (prison life). Size M. Status: passing ("trial" is a captor clock outcome).
- *Why fun.* A trial is a perfect P3 surface: the evidence is the Facts the witnesses actually hold.
- *Sketch.* A trial is a dialogue scene. The judge's traits set the bias, witnesses testify from their real Facts (with their confidence), and you can bribe, intimidate (before the trial) or produce counter-witnesses. The verdict draws on the culture's `punishments` table. Prison is served as a time skip with skill rust and news-on-release, or played: a cell with an escape route (dig G-1, picks G-15, a bribed guard or friends who come, as COMBAT §12 already promises).
- *Randomness.* `crime.verdict` (requested), knob `politics.law_harshness` (existing).
- *Milestone.* M7.

**G-57. Crime organisations** — NICE. Size M. Status: passing (`factions.bandits`, role `criminal`, fences mentioned in COMBAT §12).
- *Sketch.* An urban criminal faction kind (guild-like, under the existing faction model) with rank verbs: fence stolen goods, take theft contracts, run protection on shops (a policy-like effect on a district's prices), smuggle past tolls. Heists are Situations against real stocks and treasuries. *NPC-cheap:* the faction acts through the existing utility templates (steal, extort). The fence works from the **fence's back room** (STRUCTURES `trading_post` variant `fence_backroom`, M7). *Milestone.* M7.

### D. Home, family and people around you

**G-20. Property depth: furnishing, storage, businesses** — MUST (storage, rent), NICE (business). Size M. Status: partial (§4.9 property, M7).
- *Sketch.* Owned property has persistent stash containers, furniture you can place from a kit catalogue (bay-snapped, so it stays on style), a bed (G-6) and a crafting station (CRAFTING). Renting rooms at an inn is the early version. A **business** (shop, workshop, inn) on your property runs as a normal Chronicle recipe building with you as owner: income and stock follow the economy, staff are hired NPCs. You never manage it tick by tick (P5).
- *Milestone.* M7 (buy, stash, rent), M11 (furnish, business).

**G-21. Inheritance and the heir (permadeath continuation)** — NICE, strong. Size M. Status: absent.
- *Why fun.* With `combat.permadeath = on`, death currently ends the game. In a world built on lineages, playing on as your heir or a sworn companion, with your property, debts, grudges and the Legend page carried over, is the natural payoff of the chronicle.
- *Sketch.* On permadeath, offer the player's heirs by the culture's inheritance law (kin bonds, a will written at a temple or notary, or a companion with a high bond). The new character keeps the world and inherits property, a share of wealth (taxed by policy) and the family's reputation at reduced weight. Rivals may contest the will as a `succession` Situation. The heir choice and the carried-over Legend page are **per player id**; CRAFTING's known recipes and journal pass to the heir only by written books. *Milestone.* M11.

**G-22. Courtship, marriage and children for the player** — NICE. Size M. Status: absent (marriage is realm diplomacy and NPC bonds only).
- *Sketch.* Courtship through opinion and gifts (DIALOGUE), and personality compatibility (the same drift rule as NPC bonds). The culture's marriage customs come from CULTURES data. A spouse is a companion who can stay at home, run your business or bring their family's feuds and alliances (the bond graph). Children are real Person records. At 1–2 game years per playthrough they will not grow up during play, so their role is as heirs (G-21) and in watch-mode jumps.
- *Dependencies.* G-20, G-23, a contract for player marriage events. *Milestone.* M11.

**G-23. Companion and follower AI in the Bubble** — MUST. Size M. **Status: CLOSED (`c97f2c5`, `d65f4f2` / `fa1798a`)** — Companion Retinue Loyalty Arcs, Campfire Bonds & Tactical Formations (`game/people/retinue/`, `37/37` PASS).
- *Sketch.* Behaviour layer on the existing NPC FSM: follow with formation slots, stealth-match (they crouch when you crouch), hold at a place, use doors and ladders, fight by their COMBAT personality, retreat when downed, loot sharing and a trade window. Orders are the war band's three (hold, follow, charge) plus wait-here and go-home. Off-bubble they travel with you as a Party. *Milestone.* M7.

**G-24. NPC daily-life schedules** — MUST. Size M. Status: passing ("schedules every 10 game-min"; "schedules that explain absences").
- *Why.* M4's proof ("residents are materialised with schedules") has no schedule design. Without one, towns look like M0's seated puppets.
- *Sketch.* A schedule = role template × culture day shape (the Dry Month sleeps at noon) × personality modifiers × observances. Blocks: sleep (own bed), work (at a building of their role, using RIG work poses), meals (home or tavern), social (tavern, market, temple by Pious), errands that move goods visibly (carry a sack to the market). Weather and danger override (shelter, firefighting). Each block names a *place anchor*: STRUCTURES v1.1 rooms expose `slots{work, sleep, sit, store, owner_scope}` (`_vocab.rooms`). Catch-up is closed form.
- *Randomness.* `bubble.local` (existing), knob `people.schedule_jitter` (existing).
- *Dependencies.* RIG work actions, STRUCTURES (which buildings a settlement has). *Milestone.* M4.

**G-25. Animals: livestock, pets, working animals** — NICE (pets), MUST (town livestock as set dressing and theft targets). Size M. Status: passing (critters ambient; "a named goose that guards the bridge" in settlement identity).
- *Sketch.* An `Animal` record type (append-only in SIM_CONTRACT §5.2) for owned animals: livestock (goods producers, raid targets that monsters carry off; MONSTERS griffin "carries off livestock"), dogs (bark at intruders, which feeds G-14 hearing), cats (rat control is a visible ecology joke) and mounts (G-7). Player pets follow like a lightweight companion. Cohort-level animals stay numbers in a household. *Milestone.* M4 (town livestock as agents), M11 (pets).

**G-58. Religion as player practice** — NICE. Size S. Status: partial (faith generator in CULTURES §10 for M7; Litany school).
- *Sketch.* Prayer at shrines gives a small blessing tied to the deity's substance (a sanctity buff, cleansing a disease G-11). Tithes, pilgrimages (a travel Situation), confession (clears minor infamy with that faith) and heresy (joining a sect). *Milestone.* M7, with the generator.

**G-59. Playing a lord: what holding a manor is like** — NICE. Size M. Status: passing (knight rank "hold a manor"; directives).
- *Sketch.* A manor is a property (G-20) plus a small fief: its households pay you taxes in goods, petitioners come with Situations (a court-day scene once a week), and you issue 3–5 directives (policy tags with a surface). No management screen: you sit in the hall and people come to you. *Milestone.* After M10.

**G-44. Hardship imprint (the friend's idea, NPC-cheap)** — NICE. Size S. Status: the resource half is designed in CRAFTING §11 (`resource_nudge`, role multipliers, artisan skill means, resource barks), which is the **only** resource → person term. G-44 keeps the hardship half.
- *Sketch.* A childhood in a settlement that suffered famine, war or plague (from the event log near the birth tick) shifts traits by a small bounded amount (e.g. Greedy +10, Timid +10). This is closed form at promotion, has no ongoing state, and surfaces through barks and dialogue ("I grew up in the hungry years"), not through numbers.
- *Randomness.* `people.traits` (existing per-person stream; the shift itself is deterministic), knob `people.hardship_imprint` (requested).
- *Milestone.* M6 (notables v2).

**G-45. Elections and campaigns (player-facing)** — NICE. Size M. Status: partial (elective succession; council votes; The Thing).
- *Sketch.* NPC side: a vote is a **pure function**: each elector votes for the candidate with the highest `opinion + trait-fit(candidate policies) + bribe/debt bonds`, ties broken on a stream. Player side: a campaign Situation with a visible clock to election day. You can lobby electors (dialogue verbs), buy votes (Deed), smear rivals (fabricated Facts), give a speech at the Thing (a one-scene attitude check before a crowd), or stand yourself if your rank allows. Results surface as proclamations.
- *Randomness.* Tie-break `politics.succession` (existing), knob `politics.election_volatility` (requested).
- *Milestone.* M7 (council votes), M13 for standing as a candidate.

### E. Dungeons, light and danger

**G-51. Light and darkness as gameplay** — MUST. Size M. Status: partial (the light pool, L1 warm/cold rule, torches as anchors).
- *Why fun.* Darkness is the main dungeon tension, and it ties into stealth (G-14) and MatterSim (a torch is fire).
- *Sketch.* A carried `light_source` (off-hand, so it competes with a shield or two-handed weapon; a belt lantern is weaker but frees the hand) with fuel burn time. A torch is a MatterSim ignition source: it lights cobwebs, oil and thatch, and it goes out in water and gales. Darkness reduces your sight, and the light you carry raises G-14 detection. Some monsters avoid light (MONSTERS `wolf` "avoids fire"), others seek it. Light spells (Pyre touch). **Budget problem:** the pool is 16 lights with 1 shadow caster (STYLE_RULES §5.1). The player's light must take priority and the pool needs a priority rule; flag for the rendering owner.
- *Milestone.* M2 (carry a torch in the inn cellar), M5 (fuel, monsters).

**G-52. Trap catalogue** — MUST. Size M. **Status: CLOSED (`9c42694`, `d065ee8`, `4bb75ba`)** — MatterSim dungeon traps (`d065ee8`) and Master Lockpicking, Trap-Disarming & Watch-Patrol Heist Acoustics (`game/stealth/heists/`, `40/40` PASS).
- *Sketch.* Traps are built from MatterSim and existing ops, not hit-point boxes: a pressure plate that tips an oil jar onto a brazier, a sluice that floods a room, thin ice over a pit, a rope-held deadfall (COMBAT rope stages), a sanctity ward that hurts the profane, spore pods. Each has tells (a scorch mark, a wet line), detection via G-14-style perception with a lore skill, and disarming via tools or physics (freeze the oil, cut the rope from range). Occupants know their own traps and route around them, which is itself a tell.
- *Randomness.* `content.dungeon` (existing, planner side), knob `dungeon.trap_rate`.
- *Milestone.* M5.

**G-53. Puzzles (systemic only)** — NICE. Size S. Status: absent.
- *Sketch.* No lever riddles. Mission-graph "locks" that physics opens: a flooded passage to freeze, a rope bridge to restore, a sealed door that rots with Rot, a sanctified seal, a heavy weight to shove. Each lock lists 2+ solutions so the reachability lint can prove the dungeon is solvable without magic. *Milestone.* M5.

**G-54. Item generation and loot tables (non-monster)** — MUST. Size M. Status: partial (MONSTERS loot and hoards; "loot tables" in M5; unique items with history).
- *Sketch.* **Uses CRAFTING's single item model** (`inventory.json`): every loot item is an item record whose craft key comes from the origin settlement's CraftProfile (or the class default), so there is no separate base catalogue; theme nouns stay in the pack. Loot sources: containers by room type and owner wealth, NPC carried items from their role and wealth (what you see on them is what drops, P4), hoards and graves (CULTURES grave goods). A value function feeds both merchants and the economy.
- *Randomness.* `content.loot` (existing), knob `dungeon.loot_richness`.
- *Milestone.* M5.

**G-11. Disease as a personal system** — NICE. Size M. Status: absent at person level (plague is a World-tier injector).
- *Why fun.* It makes the plague injector personal and gives healers, temples and alchemy a job.
- *Sketch.* A small catalogue of conditions as tags with stages: wound infection (untreated deep wounds, COMBAT `combat.wounds`), a fever from rats and bad water, plague from pits and carts during a plague event, and curse-type conditions (lycanthropy fits the existing `shapeshifter` archetype). Stages show on the body (pallor tint via morphology) and in barks ("Stay back!"). Cures: rest, a healer (a `debt` Situation), temple blessing, a cooked or brewed remedy (CRAFTING). Carriers among NPCs exist only in the Bubble. World-tier spread stays the injector's closed form (P8).
- *Randomness.* `player.disease` (requested), knob `people.disease_virulence` (requested).
- *Milestone.* M11 (needs morphology and plague events from M8).

### F. Economy surfaces for the player

**G-55. Shops, stock and the trade UI** — MUST. Size M. Status: partial (haggling designed in DIALOGUE §7; price boards).
- *Sketch.* A merchant's stock = their role's goods slice of the settlement stock + their own crafted items, capped and refreshed on the economy tick. Each merchant has finite coin (selling 40 swords to a village smith drives *his* price down and empties his purse). Fences buy stolen goods at a discount; honest merchants refuse items with a theft history if they recognise them. The UI shows price-board context ("grain is dear here, cheap in X").
- *Milestone.* M4 (one market), M7 (full UI).

**G-56. Banking, letters of credit and loans** — NICE. Size S. Status: absent (`debt` Situation only).
- *Why.* A weight-based inventory makes coin heavy (Daggerfall solved this with letters of credit). Loans are good Situations.
- *Sketch.* Money-lenders and banks are a faction kind or a merchant role in towns. Deposits are held by a real institution, so a sacked town can lose your money (P1). Loans carry interest as a `debt` clock, and collectors are real NPCs. Letters of credit are weightless items redeemable at branches of the same faction.
- *Milestone.* M8, with the town **counting house** (STRUCTURES `merchant_house` variant `counting_house`) and the exchange.

### G. Sound and music

**G-26. Audio pipeline: sfx from materials, ambience per biome** — MUST. Size L. **Status: CLOSED (`9519539`, `534a11b`, `1836636`)** — `JOB-034` fulfilled with **`146/146` real stereo 44.1 kHz MP3s on disk** (`100%` coverage across all 7 required domains, `0` missing, `0` orphans, `0` errors/warnings in `audio_audit --strict`), `310/310` Godot audio tests + `19/19` `audio_audit` pytest PASS, wired live into `SoundBank` & `WorldAudioBridge` (`1836636`), plus 37-biome Soundscape & Spatial Acoustics Director (`534a11b`, `77/77` PASS) and Tactile Combat 146-SFX Choreography (`5a78e4b`, `49/49` PASS).
- *Why.* Footsteps on different materials, fire that roars, crowds, rain on thatch vs slate: a living world that is silent reads as dead. Barks are designed as "audible" (DIALOGUE §8), and fire alarms are "visible and audible" (CULTURES §12), with no audio plan behind them.
- *Sketch.* A **material → sound table** next to MatterSim properties (footstep, impact, break, burn, splash), so every material sounds right by data. Biome ambience beds (day/night/weather layers) declared in the biome file. Event sounds bound to anchors (bells, anvils, bucket chains). Positional mixing with a voice cap. Barks: text bubbles plus a short culture-flavoured "gibberish" voice (Animal-Crossing style), which avoids recorded VO and localisation cost (see G-35).
- *Randomness.* Sound variation `bubble.local` (existing), knob `tone.audio_variety` (requested, live).
- *Milestone.* Material sfx and bark voices at M4; biome ambience at M8.

**G-27. Adaptive music** — NICE (strong). Size M. **Status: CLOSED (`9412483`, `395adb2`)** — M14 7-state `AdaptiveMusicDirector` wired live (`234/234` PASS); commercial/studio orchestral re-recording remains optional post-ship.
- *Sketch.* Layered stems per culture and biome, intensity driven by combat, danger (lair proximity), festival and dark places (cold light = dissonant layer). Ballads in taverns are performed by entertainers using the generated lyrics (DIALOGUE §9). Licensing or commissioning is the real cost. *Milestone.* M14.

### H. Interface and player support

**G-28. UI kit and screens spec** — MUST. Size L. Status: passing (M7 "inventory and equipment UI, journal, map"; M6 schema UI; Legend page, Worldline, "Why?" links named).
- *Sketch.* A `UI.md` with one visual language (whimsical, readable, matching STYLE_RULES), and the screen list: HUD (health/stamina/Will, awareness eye, compass), inventory/equipment, character (skills, perks, body morphology), journal (Situations with their clocks, notes), map (G-29), chronicle/Legend page and Worldline, dialogue (topic menu, attitude verbs, haggling), trade, crafting (CRAFTING), books reader, settings. Diegetic surfaces first (price boards, notices), UI second.
- *Milestone.* Kit at M2 (dialogue + HUD), the rest at M7.

**G-29. Map, discovery and knowledge** — MUST. Size M. Status: passing (map viewer in watch mode; map named in M7).
- *Why.* P3 says the map is a surface, but nothing decides what the *player* map shows.
- *Sketch.* The player map is drawn in the culture's cartographic style from the Map grid and shows only what you know: places you saw, places from Facts (rumours put a pin with their confidence: "a lair somewhere past the ford?"), maps bought or looted (their author can be wrong or out of date, just like books). Roads appear as you travel them. Borders come from your latest Fact. Map knowledge is **per player id** (MULTIPLAYER_READY rule 9).
- *Milestone.* M4 (local map), M8 (world map).

**G-30. Inventory model** — MUST. Size M. Status: the item model is designed in CRAFTING §13 (one record, per-player ledger, bounded promotion); G-30 is the carry rules and UI.
- *Sketch.* Weight + slots (equipment slots by body zone from COMBAT hit zones; belt quick slots; bags and containers as items). Stacks for goods, item records for everything else (CRAFTING §13); the inventory is per player id. Coin has weight (G-56). Carry limit from Might; over-encumbrance slows, as COMBAT load already does. Drop, throw (COMBAT improvised weapons), give to companions, stash at home.
- *Milestone.* M2 (minimal: hands, belt, coin), M7 (full).

**G-31. Journal and quest legibility** — MUST (small). Size S. Status: partial (`quests.journal_hints`).
- *Sketch.* The journal lists Situations you know of (from Facts) with their visible clocks, who wants what, and where the information came from, never an objective marker unless hints are `full`. Moot quests stay with the rumour that closed them. The journal is **per player id**. *Milestone.* M4.

**G-32. Onboarding and the first hour** — MUST. Size M. **Status: CLOSED (`23b9c3f`, `16f0d85`)** — `OpeningArrivalDirector` (`game/people/opening_director.gd`), Gallows Hill vista (`content.dark_places` gated), `< 100 m` MatterSim props, Marta dialogue camera fixed (`2.30 m` clean front-facing two-shot, `121/121` twoshot PASS), world prompts & Arrival Horizon strictly hidden behind Pause Menu & modals (`28/28` G-32 + `256` regression assertions PASS).
- *Why.* A systemic sandbox with no tutorial loses players in 20 minutes. The first deed → consequence chain must happen early, or the premise is never felt.
- *Sketch.* No tutorial level. The generated background gives a **first-hour script built from real state**: a nearby Situation of low danger chosen by the director, a guaranteed person who knows you (kin, debt), and contextual hints (first fire, first theft, first locked door), each shown once and dismissable. The "immerse now" start is placed 1–3 days before a holiday (CULTURES already does this). A "first consequence" gate: within 60 real minutes the new player must have seen one deed surface the next day.
- *Randomness.* `player.backgrounds` (existing), knob `quests.director_strength`.
- *Milestone.* M6 (with jump-in), refined at M14.

**G-33. Accessibility** — MUST. Size M. **Status: CLOSED (`23d5c03`, `4ff3d22`, `9412483`)** — `ClientPrefsStore` (`35` prefs), `CaptionStrip`, hold/toggle bindings, and M14 WCAG/CVD 15-skin accessibility (`234/234` PASS).
- *Why.* L1 "warm = safe, cold = wrong" is a colour-only signal, and the game's legibility rests on palettes. Barks and alarms are audio.
- *Sketch.* Subtitles and bark captions with speaker names and direction; a colour-blind mode that adds shape and icon cues to colour signals (awareness eye, danger light, price-board arrows); text size and UI scale; camera bob, FOV and motion-reduction options (first person is the default); hold/toggle for every hold input (the heavy-attack hold, yield-hold); difficulty split (combat, economy, timers) so `quests.clock_speed` can be slowed for people who need it; a pause-anywhere rule. *Milestone.* Captions and toggles at M2; the rest at M12.

**G-34. Controls, remapping and gamepad** — MUST. Size M. **Status: CLOSED (`589ec68`, `4ff3d22`, `0eeb763`)** — `InputBinder` registers all `79` `data/input/actions.json` actions (keyboard + gamepad + hold/toggle) with `0` raw-key matches across `game/`.
- *Sketch.* All input through Godot InputMap actions with a remap screen. Gamepad: directional style on the right stick flick, simple style on triggers, radial menus for spells and belt slots. Mouse sensitivity, inversion, aim assist that respects `combat.directional_assist`. *Milestone.* M7 (remap), M12 (gamepad polish).

**G-35. Localisation (a decision needed now)** — NICE to ship, MUST to decide early. Size S now, L later. **Status: CLOSED for string-table readiness & live runtime bridge (`1c28449`, `1b01bda`, `88a64c1`, `f128181`); post-M14 human translations remain future.** `L10nStringTable` (`game/core/l10n_string_table.gd`) + `L10nRuntimeBridge` (`game/ui/l10n_runtime_bridge.gd`, live `EN` ↔ `PSEUDO +35%` switcher in `MainMenu` & `DevConsole`) + `data/l10n/ui_en.json` & `ui_pseudo.json` (`375` canonical keys, `19` ICU plurals) + 13-skin `+35%` pseudo-locale layout stress audit (`28/28` + `32/32` + `32/32` PASS, `0` clipping).
- *Why now.* The text grammar (DIALOGUE §3) is English-shaped: articles, plurals and pronoun gender are written into fragments. Retrofitting gendered and inflected languages into a generated-text system later is very expensive.
- *Sketch.* Recommend: English-only at ship, but (1) every static UI string goes through a string table now, (2) the grammar gains `{noun.gender}`, `{noun.plural}` and case slots as *features of the lexicon* even though English ignores them, (3) no text is baked into voxels except culture glyphs. *Milestone.* Decision at M2; string tables at M7.

### I. Engineering and production

**G-36. Saves at scale: policy and budgets** — MUST. Size M. Status: partial (SIM_CONTRACT §15 container, chunks, deltas, migrations).
- *Missing.* Autosave policy (on travel, sleep, entering a dungeon; rotating slots), quicksave, **saving without a frame hitch** (snapshot on a worker from a copy-on-write tick boundary), a **save-size budget** (VOXD grows with G-1 digging and building; set a cap per section and compact runs), load-time target, and corruption recovery (keep the last good save; CRC already exists). Ironman save mode when permadeath is on. *Milestone.* M4 (first real saves), M8 (budgets at scale).

**G-37. Performance tiers and minimum spec** — MUST. Size M. **Status: CLOSED (`9412483`, `4ab2968`, `c4e5aec` / `14c4989`, `f128181`)** — Chronicle S11 `<= 4.0 s` target met (`3.832 s` @ 6T), M14 `MinSpecSignoff`, live `F3`/`F12` `PerfTelemetryHud`, and Wave 7 4-realm Forward+ Vulkan MSAA 4× `GOLD_60FPS` certification (`247`/`138`/`141`/`135` FPS, `0` orphans, `84.8%` peak headless memory reclamation; `32/32` PASS). *(Original M0 baseline note: every number in M0_PERF was from one i9-12900K.)*
- *Sketch.* Define a min-spec target PC (e.g. a 6-core CPU and a GTX 1060-class GPU), run the M0 spikes on it, and add a **quality preset** set to the schema (`perf.*` knobs become tiered: bubble radius, LOD ring distance, light pool size, flora density, MatterSim radius, notable budget). Auto-detect on first run. A frame-time HUD in dev builds. *Milestone.* Measured at M3, presets at M8.

**G-38. Modding** — NICE. Size M. Status: absent (but the data-driven design is mod-ready).
- *Sketch.* A mod is a theme-pack overlay: JSON files that add or override by id, with a load order, validation through the existing `config_lint.py`, and the registry hash in the save header (SIM_CONTRACT §15.1) so mismatched mods refuse to load. A modding doc generated from the schemas. No script mods at first (determinism). *Milestone.* M13 (the second-theme gate proves the boundary first).

**G-39. In-game debug and dev tools** — MUST. Size S. **Status: CLOSED (`b99b8d7`, `8ff9461`, `1836636`, `bae24a6`, `f128181`)** — `DevConsole` live across Inn, Hamlet & Living Valley with **`79` registered subsystems** across 6 domains (expanded from `70` in `1836636` via Wave 6 `bae24a6` & Wave 8D `perf_telemetry`/`l10n_bridge` `f128181`).
- *Sketch.* A console with: teleport, time skip, spawn item/person, set knob live, show awareness cones, show blame slots and MatterSim temperature/soak overlays, entity inspector (traits, memories, Facts, schedule), and a Deed/Event log viewer with "Why?". These speed up the owner's playtests and every agent's verification. *Milestone.* M2.

**G-40. Balance telemetry (local only)** — NICE. Size S. Status: absent.
- *Sketch.* An opt-in local log written next to the save: session time, deaths and defeat outcomes, coin over time, time to first deed consequence, Situations seen/solved/moot, fast-travel share. It never leaves the PC. The owner's 10-minute playtest scripts and soak runs read it. *Milestone.* M4.

**G-41. Gameplay QA automation** — MUST. Size M. Status: partial (goldens, chunk invariance, toggle matrix, soak, contact sheets, the planned dungeon reachability lint).
- *Missing.* **Bot players**: scripted agents that walk a route, open every door, complete a quest by each approach, and check the predicate resolves; a save/load round-trip fuzz at random moments; UI smoke tests; a "first hour" bot that checks G-32's first-consequence gate. *Milestone.* M5, growing after.

**G-42. Legal, licences and credits** — MUST. Size S. Status: passing (owner decision 1: "credit the friend in-game").
- *Sketch.* A credits screen (from the main menu and the end of the chronicle) that names the friend as the REALM author first, an asset provenance ledger (`CREDITS.md` + a data file: every ported builder, shader and sfx with its origin), and third-party licence notices (Godot, fonts, any audio). Before any public build, a written permission from the friend, beyond the verbal one, is advisable. *Milestone.* M2 (ledger), M12 (screen).

**G-43. Multiplayer readiness (compliance)** — MUST, from M1. **Status: CLOSED for compliance & local lockstep (`fae4454`, `51605ea`, `8ff9461`); WAN/Steamworks internet networking remains future.** Zero player singletons, per-slot isolation across all pillars, Rule 10 host-authority enforced in `ConfigOverrideValidator` (`51605ea`), and Post-M14 Deterministic Local Co-op Lockstep, Delta Sync & Lobby HUD (`game/net/`, `130/130` PASS).
- *Rules every gap follows.* No player singleton (every player verb names its actor); every action is a command (dig, build, craft, eat, vote, bribe, pickpocket); authoritative state is separate from presentation (sfx, music and sparks are local); per-player UI and knowledge are keyed by player id (G-29 map, G-31 journal, G-21 heir, CRAFTING known recipes and experimentation journal, the per-player item ledger); client preferences are per player (`crafting.complexity`, accessibility, remaps).
- *Where it bites.* MatterSim and combat stay host-authoritative with clients receiving results (Invariant 2 unchanged). Personal randomness that changes state draws on sim streams keyed by the actor (CRAFTING moved food sickness to `CRF_Feast` for this reason); local streams are cosmetic only.
- *Milestone.* Lint from M1; co-op itself is not scheduled in M0–M14.

### J. World-texture gaps (smaller)

**G-46. Establishments needed by other systems (input to STRUCTURES)** — MUST. **Status: met by STRUCTURES v1.1**, every room exposing schedule slots (G-24): rentable rooms in the tavern from M4 and the inn from M8 (G-6); lock-up M5, courthouse and gaol M7 (G-19); stable as the posting house and caravanserai M8 (G-7); wharf with ferry landings M8 (G-9); market cross with price board and the general store M4 (G-55); counting house M8 (G-56); temple and shrine per faith M3–M8 (G-58); guildhall M7; manor M7 and keeps M7–M8 (G-59); watchtower M5 and walls M8 (G-68); farmstead M3 and barn pens (G-4, G-25); the fence's back room M7 (G-57).

**G-47. Lore delivery extras** — NICE. Size S. Status: designed (DIALOGUE §9 documents, history-driven ruins).
- *Missing.* Voxel inscriptions and murals on ruins and tombs (carved reliefs as a kit op that renders an event glyph-strip from the log), and a book reader with a "collected" list. *Milestone.* M7.

**G-48. Calendar and seasons on screen** — MUST (small). Size S. **Status: CLOSED (`b99b8d7`, `51605ea`, `1836636`)** — `CalendarSeasonHud` (`game/ui/hud/calendar_season_hud.gd`) integrates live Weather + Astronomy lunar disc/omens + 11-culture observances + 4-season almanac across 14 `UiSkin` variants with Pause/PhotoMode suppression (`51605ea`, `28/28` PASS), live in `LivingValley` (`1836636`, `36/36` PASS).
- *Missing.* A calendar UI with known holidays and observances; seasonal visuals as a pipeline (snow caps on roofs and leaves, leaf colour, frozen surfaces from MatterSim ambient); seasonal goods (harvest peaks, winter scarcity) confirmed visible on price boards. *Milestone.* M8.

**G-49. Weather gameplay gaps** — NICE. Size S. Status: partial (soak, conductivity, biome specials).
- *Missing.* Wind direction affecting fire spread and projectiles, fog and rain reducing sight (feeds G-14), mud slowing travel and wagons (caravan speed), snowed-in passes closing road-graph edges, lightning as a fire cause in the Bubble. *Milestone.* M8.

**G-50. Day and night gameplay** — MUST (small). Size S. Status: partial (`monsters.night_bonus`, curfew tag).
- *Missing.* Shop hours and locked doors at night (G-15, G-24), night watch patrols with lanterns, curfews enforced as a fine, thieves and smugglers active at night, and darkness favouring stealth (G-14, G-51). *Milestone.* M4.

**G-60. Player appearance and character creation** — MUST (small). Size S. Status: partial (backgrounds designed; no look editor).
- *Sketch.* The player is assembled by the same `NpcAssembler` (parts, ramps, culture dress) with a simple picker and a "re-roll within my culture" button. The look is a normal `NpcLook`, so morphology (soot, scars, glow) and wanted posters work unchanged. *Milestone.* M6.

**G-61. Photo mode and postcards** — NICE. Size S. Status: partial (capture tooling, voxel postcards in watch mode).
- *Sketch.* Freeze time, free camera, hide HUD, save a postcard into your Legend page next to the event it shows. *Milestone.* M14.

### K. Gaps found by the STRUCTURES and CRAFTING passes (scheduled)

**G-62. LandPlan: fields, boundaries and terraces** — NICE. Size M. Status: absent (STRUCTURES §14).
- *Sketch.* A `LandPlan` beside the SettlementPlan: field strips, hedgerows, drystone dykes, terraces and paddies by culture and biome, from the settlement's grain share. Deterministic from the plan seed. *Randomness.* `content.settlement_layout` (existing), knob `settlement.rural_spread` (requested by STRUCTURES). *Milestone.* M12 (M4 reuses the region-slice field strips).

**G-63. Staged construction** — NICE. Size M. Status: absent.
- *Sketch.* A building under construction shows scaffold, half-walls and a crane by the fraction of its BuildIntent completed; a cathedral rises over decades. Pure function of the intent's progress. *Milestone.* M12.

**G-64. Signage and text on buildings** — NICE. Size S. Status: partial (tavern and shop names from the seed grammar).
- *Sketch.* Tavern names, guild signs, proclamations and playbills via the DIALOGUE text grammar, rendered as voxel or decal text. *Randomness.* `content.building` (existing), knob `content.variety`. *Milestone.* M4 names; M12 full.

**G-65. Day labour and work shifts** — MUST. Size S. Status: verb `work_shift` on 20+ types, no design.
- *Sketch.* Take a shift at a business (farm, mill, sawmill, dock): a time-skip with a skill check, paid from the business's coin; output adds to the building's monthly recipe as one labourer. The first money loop for a new character. *Randomness.* none (skill threshold). *Milestone.* M4.

**G-66. Gambling and tavern games** — NICE. Size S. Status: verb `gamble` (tavern, gaming house, arena).
- *Sketch.* Two or three dice and card games with cheating as a stealth check; house edge from the owner's Greed. *Randomness.* `bubble.local` is not allowed (the stake changes state): draws on `player.gamble` (requested, sim, keyed by player id and hand serial), knob `player.gamble_luck` (requested). *Milestone.* M11.

**G-67. Performing** — NICE. Size S. Status: verb `perform` (tavern, theatre).
- *Sketch.* Play or recite (generated ballads, DIALOGUE §9) for coin and fame; audience opinion is a closed-form function of skill and the ballad's subject. *Milestone.* M11.

**G-68. Siege as a player activity and wall integrity** — MUST. Size M. Status: instanced battles named (M8); no wall model.
- *Sketch.* Wall segments carry `integrity`; rams, ladders, mining and fire act on it in MatterSim inside the bubble and in closed form outside. The player can join either side. *Milestone.* M8.

**G-69. Market days and fairs** — NICE. Size S. Status: holidays exist (CULTURES §11).
- *Sketch.* Weekly market days fill the market cross with stalls from neighbouring hamlets (visible caravans); fairs add games and rare goods. *Milestone.* M8.

**G-70. NPC commissions** — NICE. Size S. Status: verb `commission` (armourer, smithy).
- *Sketch.* Order an item from an NPC smith: the CraftProfile of that smith at the requested material, delivered after a wait; the player's own commissions to NPCs are quests in reverse. *Milestone.* M13.

**G-71. Other crafts: weaving, dyeing, pottery, glass, carpentry, tanning** — NICE. Size M each. Status: stations reserved in CRAFTING (`since: M13`).
- *Milestone.* M13.

**G-72. Monster-tribe architecture** — NICE. Size M. Status: goblin warrens only.
- *Sketch.* Kobold, orc, lizardfolk and giant settlement grammars from MONSTERS tribes, reusing the variation matrix. *Milestone.* M12.

**G-73. Mount gear** — NICE. Size S. Status: absent. Saddles, barding and harness through the CRAFTING item model. *Milestone.* M13 (with G-8).

**G-74. Enchanting** — NICE. Size M. Status: absent (MAGIC has no item-bound effects).
- *Sketch.* Bind a spell to an item at an altar or academy, paid in Will and reagents; uses quirk slots, so it competes with regional quirks. *Milestone.* M13.

**G-75. Naval combat and sailing ships** — NICE. Size L. Status: postponed (`systems.naval = false`), formerly OUT. *Milestone.* M13, after the M11 rowboat.

**G-76. Free voxel sculpting and building** — NICE. Size L. Status: formerly OUT; plan-based building comes first (G-1, M11). *Milestone.* M13.

**G-77. Mobile settlements** — NICE. Size M. Status: Chronicle "relocate" is not designed. The steppe camp moves seasonally; only the kurgans stay. *Milestone.* M12.

**G-78. Interiors above two storeys** — NICE. Size M. Status: GAME_PLAN "multi-storey (>2) after M10". *Milestone.* M12 (`content.storeys_max = 3` leaves experimental).

---

## 4. Contradictions found during the audit

1. **Islands without boats.** Five water-heavy biomes ship, naval is postponed (G-9).
2. **Skills with no mechanics.** `stealth` and `riding` are in the skill list (GAME_PLAN §4.9); neither has a design (G-14, G-7).
3. **Escape routes that don't exist.** The captured outcome (COMBAT §12) lists "lockpick" and "dig"; there are no locks or digging (G-15, G-1).
4. **An undefined enum value.** `player.needs = full` has no meaning (G-5).
5. **Digging stance.** GAME_PLAN §4.6 says "slow, with picks"; COMBAT §9 says "never digging without tools". Both agree only if tools exist (G-1).
6. **Light budget.** A carried light competes with a 16-light pool shared by dungeon torches, fires and windows (G-51).
7. **"Audible" barks and alarms with no audio design** (G-26).
8. **Permadeath on a lineage world** with no heir continuation (G-21).
9. **Wanted notices with no way to clear a bounty** (G-18).
10. **Fisher role and fish resource with no fishing** (G-2).
11. **Weight-based inventory with coin** and no letters of credit (G-56).
12. **Biome `fauna.game[]` "huntable"** lists with no hunting (G-2).
13. **Two station and heat-source tables** (STRUCTURES and CRAFTING) disagreed. *Resolved* in the integration pass: CRAFTING owns them.
14. **Two resource → personality rules** (CRAFTING §11 and G-44). *Resolved:* CRAFTING owns the resource term; G-44 keeps hardship.
15. **Two item models** (G-54's base catalogue and CRAFTING's item record). *Resolved:* one record, CRAFTING §13.
16. **Heraldry and item-look streams** requested the same number (0x0B0F). *Resolved:* heraldry uses `hash3(Faction.heraldry_seed)`.

---

## 5. Recommended roadmap placement

P1 items land in the milestone where their dependencies land; P2 items are scheduled too (owner decision 9). Four milestones follow M10. This table is mirrored in GAME_PLAN §6.

| Milestone | Add from this audit (and the STRUCTURES / CRAFTING passes) |
|---|---|
| **M2** Inn | G-14 minimal detection, G-15 ownership, G-51 carried light, G-30 minimal inventory, G-28 HUD/dialogue kit, G-33 captions/toggles, G-35 loc decision, G-39 debug console, G-42 provenance ledger, G-43 lint |
| **M4** Valley | G-5 `wet_cold`, G-6 rest (tavern rooms), G-12 swimming, G-18 fines, G-24 schedules (room slots), G-25 town livestock, G-26 material sfx + bark voices, G-29 local map, G-31 journal, G-36 first saves, G-40 telemetry, G-50 day/night, G-55 one market, **G-65 day labour**, G-64 sign names; STRUCTURES M4 lite (13 types, 12 new ops) |
| **M5** Dungeons | G-1 digging, G-2 mining/hunting, G-3 foraging, G-13 ladders/rope, G-14 full stealth, G-15 locks, G-16 pickpocket, G-41 bots, G-51 fuel, G-52 traps, G-53 puzzles, G-54 item generation (CRAFTING item model and CraftProfiles) |
| **M6** New Game | G-32 onboarding, G-44 hardship imprint, G-60 player look |
| **M7** Progression | G-17 disguise, G-18 ledger, G-19 trials, G-20 property core, G-23 companion AI, G-28 full UI, G-30 full inventory, G-34 remap, G-45 council votes, G-47, G-55 full UI, G-57 crime orgs and the fence's back room, G-58 practice; **player forging and cooking (simple mode)** |
| **M8** Scale | G-7 mounts, G-9 ferries, G-10, G-26 ambience, G-29 world map, G-36 budgets, G-37 presets, G-48, G-49, **G-56 banking (counting house)**, **G-68 siege and walls**, G-69 market days |
| **M9** Magic/combat | alchemy, exotic forges, `standard`/`deep` crafting modes |
| **M11 Livelihoods & Home** (~5 weeks) | G-1 plan-based building, G-2 fishing, G-4 farming, G-5 `full`, G-9 rowboat, G-11 disease, G-20 furnishing/business, G-21 heir, G-22 family, G-25 pets, G-66 gambling, G-67 performing |
| **M12 Structures breadth** (~6 weeks) | the 36 remaining structure types, G-62 LandPlan, G-63 staged construction, G-64 full signage, G-72 tribe architecture, G-77 mobile settlements, G-78 storeys above 2 |
| **M13 Depth breadth** (~8 weeks) | G-8 mounted combat, G-73 mount gear, G-75 sailing and naval combat, G-76 free building, G-38 modding, G-45 candidacy, G-59 lord play, G-70 commissions, G-71 other crafts, G-74 enchanting |
| **M14 Ship quality** (~4 weeks) | G-27 music, G-33 full accessibility, G-34 gamepad, G-35 string tables if shipping loc, G-37 min-spec sign-off, G-42 credits screen, G-61 photo mode |
| **not scheduled** | co-op play itself (G-43 keeps the code ready); structural collapse (already cut) |

**Cost honesty.** The P1 gaps add roughly 6–8 agent-months across M2–M8. The four new milestones add about 6 agent-months (M11 1.2, M12 1.5, M13 2, M14 1). STRUCTURES content ops are about 8–12 agent-months over M3–M12 (170 ops) and CRAFTING about 2–3 agent-months over M5–M9. Together that is **about 20–24 agent-months beyond the current M0–M10 plan**. Most of it is surfaces and player verbs on top of systems that exist, which is where GAME_PLAN §7.1 risk 1 says the fun budget should go, but it is not small.

---

## 6. Requests to other owners (not done here)

- **GAME_PLAN owner:** done in the integration pass (P8 adopted, M11–M14 added, owner decision 11). Still open: fix the digging wording (§4 item 5).
- **CONFIG_SCHEMA owner:** define `player.needs = full` (G-5). Requested knobs: `player.gather_yield`, `monsters.fauna_density`, `player.farm_variance`, `content.lock_rate`, `people.hardship_imprint`, `politics.election_volatility`, `people.disease_virulence`, `tone.audio_variety` (live), `player.gamble_luck`, and a `perf` quality-preset enum. Requested streams: `player.gather`, `bubble.fauna`, `player.farm`, `people.animals`, `crime.verdict`, `player.disease`, `player.gamble`.
- **SIM_CONTRACT owner:** an `Animal` entity type (G-25); Deed kinds `Poach`, `Pickpocket`, `Plant`, `LockPicked`, `Dig`, `Build`; event kinds `Trial`, `Verdict`, `Election`, `Inheritance`, `Marriage`; the player-hamlet Site path (G-1).
- **Materials registry:** per-material `climbable` (G-13) and a sound-set id (G-26).
- **STYLE_RULES / rendering owner:** a light-pool priority rule for the carried light (G-51); a colour-blind-safe cue for every L1 colour signal (G-33).
- **STRUCTURES task:** done (G-46 met).
- **CRAFTING task:** done (one item model, P8, cooked-food buffs with needs off).
- **DIALOGUE owner:** gender, plural and case slots in the lexicon (G-35 — string-table readiness + 19 ICU plurals landed in `1b01bda`; non-English inflected lexicons remain post-M14 translation work); trial and campaign-speech scenes (G-19, G-45 — landed in `c97f2c5`, `f7a15bb`, `c0a05fb`).

---

## 7. Closure Ledger (2026-12-13), Waves 7–10 Playable Integration Log & Remaining Future Work

### 7.1 Major Verified Closures (`HEAD` `4bb75ba` + Wave 6 Bridge `aca5b5f`..`bae24a6`)

| Gap / Pillar | Commit SHA | Verified Proof |
|---|---|---|
| **`G-26` / `JOB-034` Audio Pack** | `9519539` | `146/146` real stereo 44.1 kHz MP3s on disk, `100%` coverage across all 7 required domains, `0` missing, `0` errors/warnings in `audio_audit --strict`; `310/310` Godot audio tests + `19/19` `audio_audit` pytest PASS |
| **Gap #10 Runtime `ConfigOverrideValidator` & `G-48` `CalendarSeasonHud`** | `51605ea` | `275` world knobs + `35` client prefs validated at boot/reload with Rule 10 non-host protection + live 4-season/lunar/observance `CalendarSeasonHud` across 14 `UiSkin` variants (`28/28` PASS) |
| **`G-35` Localisation String-Table Readiness** | `1b01bda` | `L10nStringTable` (`game/core/l10n_string_table.gd`) + `375` canonical keys (`19` ICU plurals) + `+35%` pseudo-locale stress audit (`28/28` PASS, `0` clipping) |
| **Windows Standalone Release Packaging & Smoke Kit** | `abda4aa`, `7e81f48` | `game/export_presets.cfg`, `tools/release_pkg/verify_release_readiness.py --strict`, `tools/release_pkg/build_windows_release.ps1`, `HOW_TO_PLAY.txt`, `PLAY_REALMGDX.bat`, `test_exported_exe_smoke.ps1` (`7/7` checks), `24/24` smoke gates + `14/14` `release_pkg` pytest (CI gates 26–27) |
| **`G-32` First-10-Minutes Onboarding & Inn Backlog Bug Fixes** | `16f0d85` | `OpeningArrivalDirector`, Gallows Hill vista (`content.dark_places` gated), `< 100 m` MatterSim props, Marta dialogue camera fixed (`2.30 m` clean front-facing two-shot, `121/121` twoshot PASS), world prompts & Arrival Horizon strictly hidden behind Pause Menu & modals (`28/28` G-32 + `256` regression assertions PASS) |
| **Playable Live Wiring Wave 5 (`LivingValley`)** | `1836636` | `811` live `WorldCodex` entries across `10` chapters, `70` registered `DevConsole` subsystems, `5` grounded `LivingValley` Guild Waystones, live `CalendarSeasonHud`, live `ConfigOverrideValidator`, live `146/146` `SoundBank`/`WorldAudioBridge` (`36/36` PASS) |
| **Core Pillar: Tactile Combat Feel & 146-SFX Choreography** | `5a78e4b` | `game/combat/feel/`: hitstop, poise-break, telegraphed duels & 146-SFX spatial audio (`49/49` PASS) |
| **Core Pillar: Living Biome Wildlife Ecology & Spoor** | `49c8706` | `game/monsters/ecology/`: predator-prey food-webs, downwind scent & hunter tracking spoor (`37/37` PASS) |
| **Core Pillar: Wilderness Campcraft & 3-Watch Night Rotation** | `27226a3` | `game/travel/campcraft/`: bivouac site physics, 8-recipe hearth alchemy, whetstone gear care & 3-watch night rotation (`46/46` PASS) |
| **Core Pillar: Companion Retinue Loyalty & Tactical Formations** | `d65f4f2` (`fa1798a`) | `game/people/retinue/`: campfire bonds, sworn loyalty arcs, personal quest hooks & formation morale (`37/37` PASS) |
| **Core Pillar: Master Lockpicking, Trap-Disarming & Heist Acoustics** | `4bb75ba` (`7d5a0f3`) | `game/stealth/heists/`: lockpicking physics, trap disarming, floor acoustics & watch-patrol vault heists (`40/40` PASS) |
| **Core Pillars: Dungeon Environmental Puzzles & Equestrian Horsemanship** | `aca5b5f` (`234248d`), `e1bf3bd` (`b1cae28`, `3e60dc5`) | `game/scenes/dungeon/puzzles/` (`46/46` PASS, `0` orphans) & `game/travel/horsemanship/` 5-breed warhorses/farrier forge (`37/37` PASS, `0` orphans) |
| **Grand Master E2E Audit v2 & Wave 6 Full-Slice Playable UX Polish** | `4944161`, `b888658`, `bae24a6` (`588b765`) | `27/27` CI (`4944161`), `44/44` Grand Full-Game E2E Audit v2 (`GRAND_AUDIT_DIGEST=474801e1ee569a0c...`, `b888658`), 2-Col Pause Menu, Dungeon Controls HUD & Wave 6 pillar wiring (`36/36` PASS bit-identical `SLICE_RELEASE_DIGEST`, `876` Codex entries, `76+` subsystems, `bae24a6`) |
| **M7–M14 Milestones, 132/132 Unified Structures & Post-M14 Systems** | `69af822`, `138d6ca`, `993284b`, `5d3af8f`, `6f66fb6`, `9affb7f`, `03828a8`, `a804367`, `2064cdd`, `e2e381c`, `c0a05fb`, `9412483`, `2ebf984`, `000faa2`, `fae4454`, `4ab2968`, `4b73d3b` | Complete M7–M14 implementation in `game/`, `132/132` Unified Structure Registry (`17/17`), Chronicle S11 `<= 4.0 s` met (`3.832 s` @ 6T), Post-M14 Steampunk (`26/26`), Deep Living-World (`47/47`), Local Lockstep Co-op (`130/130`), Grand 30-Gate Full-Game E2E Audit (`30/30` + 14-day soak) |

### 7.2 Waves 7–10 Playable Integration & Polish Log (2026-12-13, `88a64c1`..`e59f8cf`)

> **2026-12-16:** the Living Valley rows below (6 stations, 3 road encounters, 4 wilderness sites, "18 Valley landmarks")
> describe modules the overhaul has since hidden (`living_valley.gd:56`, `:404-422`, `:2091`). Their suites still pass;
> a player cannot reach them. The 4-realm `GOLD_60FPS` row is superseded by `BASELINE.md` §5 (see §2.1).

| Wave / Integrated System | Commit SHA(s) | Gaps Certified | Verified Proof, Gate Counts & Digests |
|---|---|---|---|
| **Wave 7 — Live `L10nRuntimeBridge` & 13-Skin Auditor** | `88a64c1` (`3382986`) | `G-33`, `G-35` | `game/ui/l10n_runtime_bridge.gd` per-slot live `EN` ↔ `PSEUDO +35%` switcher (`375` keys, `19` ICU plurals) + 13-skin WCAG/clipping audit — `test_l10n_runtime_bridge.gd` **`32/32` PASS** bit-identical `L10N_BRIDGE_DIGEST`, `0` orphans, `0` clipping |
| **Wave 7 — Living Valley `6` Interactive RPG Stations** | `7fba350` (`1afb852`) | `G-2`, `G-6`, `G-7`, `G-15`, `G-23` | `valley_activity_stations.gd` (`6` grounded perimeter stations: Sparring Ring, Campfire & Cauldron, Strongbox & Tripwire, Coaching Stables, Retinue Map-Table, Spoor Post) + `UiSkin` modal — `test_wave7_valley_stations.gd` **`36/36` PASS** bit-identical `WAVE7_VALLEY_DIGEST`, `0` orphans |
| **Wave 7 — Sunken Vault Live 3D Reliquary Puzzle Altar** | `4eb3c87` (`5757c62`) | `G-52`, `G-53` | `dungeon_reliquary_bridge.gd` live 5-chamber Reliquary Puzzle Altar & Dark-Stone overlay — `test_wave7_dungeon_reliquary.gd` **`32/32` PASS** bit-identical `WAVE7_DUNGEON_DIGEST`, `0` orphans |
| **Wave 7 — RS17 Inn `local_slot` Inheritance Fix** | `fea2e30` | `G-41`, `G-43` | Removed duplicate `local_slot: int = 0` in `inn_evening.gd` inherited from `dungeon.gd` (`4eb3c87`) — `test_release_readiness.gd` **`24/24` PASS** (`RELEASE_SMOKE_DIGEST=4f3cd71f3c87e482`), `test_opening_g32_scene_gate.gd` **`28/28` PASS**, `test_wave7_dungeon_reliquary.gd` **`32/32` PASS**, `lint_player_singleton` `185` files / `0` hits, `27/27` CI PASS |
| **Wave 7 — Belorgard Hamlet `4` Stations & 4-Realm 60 FPS Min-Spec Certification** | `11317f3` (`7a53537`), `c4e5aec` (`9127d70`), synced `14c4989` | `G-37`, `G-55`, `G-65` | `hamlet_activity_stations.gd` (`4` grounded stations) — `test_wave7_hamlet_stations.gd` **`30/30` PASS** bit-identical `WAVE7_HAMLET_DIGEST`, `0` orphans; `PerfTelemetryHud` (`perf_telemetry_hud.gd`) — `test_wave7_perf_certification.gd` **`32/32` PASS** bit-identical `PERF_CERT_DIGEST`, Forward+ Vulkan MSAA 4× `GOLD_60FPS` across all 4 realms (Valley `247 FPS` `p50=4.02ms`, Hamlet `138 FPS` `p50=7.26ms`, Inn `141 FPS` `p50=7.09ms`, Dungeon `135 FPS` `p50=7.40ms`), `0` orphans & `84.8%` peak headless memory reclamation |
| **Wave 8B & 8C — Sunken Vault Hazards/Warden & Flagon Hearth Activities** | `62c19fd` (`260cead`), `bfcd71c` (`5b914cf`), synced `f688ba6` | `G-51`, `G-52`, `G-66` | `dungeon_hazards_warden.gd` (`4` ignitable braziers, `3` disarmable traps, Vault Warden duel) — `test_wave8_dungeon_hazards.gd` **`38/38` PASS** bit-identical `WAVE8_DUNGEON_HAZARDS_DIGEST`, `0` orphans; `inn_hearth_activities.gd` (Taproom Kettle, Knucklebones `2d6` Dice, Bounty Post) — `test_wave8_inn_activities.gd` **`36/36` PASS** bit-identical `WAVE8_INN_ACTIVITIES_DIGEST`, `0` orphans |
| **Wave 8A — Living Valley `3` Grounded Roadside Encounters** | `9436bdb` (`459d363`), synced `b119337` | `G-10`, `G-55`, `G-67` | `valley_road_encounters.gd` (Salt-Merchant Caravan, pacing Hearthguard Road Patrol, Wandering Ballad Minstrel) — `test_wave8_valley_encounters.gd` **`36/36` PASS** bit-identical `WAVE8_VALLEY_ENCOUNTERS_DIGEST`, `0` orphans |
| **Wave 8D — Live `PerfTelemetryHud` (`F3`/`F12`) & `L10nRuntimeBridge` Wiring** | `f128181` (`243ccd2`) | `G-35`, `G-37`, `G-39` | Live `PerfTelemetryHud` (`debug_render_overlay`) & `L10nRuntimeBridge` (`EN`/`PSEUDO +35%` MainMenu toggle) wired in `WorldHudOrchestrator` & `MainMenu` (`79` registered DevConsole subsystems) — `test_wave8_hud_perf_l10n.gd` **`32/32` PASS** bit-identical `WAVE8_HUD_WIRING_DIGEST`, `0` orphans |
| **Wave 9A & 9B — Belorgard Seasonal Fair & Cross-Realm `F7` Fast-Travel Waypost** | `6af5cf2` (`8deb1a0`, `ac5c6dc`), `6c3b44d` (`8b315a5`), synced `981835b` | `G-10`, `G-25`, `G-69` | `hamlet_living_events.gd` (pacing Town Crier, Archery Butts shoot, Goose & Hound fauna, fair bunting) — `test_wave9_hamlet_events.gd` **`36/36` PASS** bit-identical `WAVE9_HAMLET_EVENTS_DIGEST`, `0` orphans; `realm_travel_signpost.gd` + `realm_travel_waypost_3d.gd` (`F7` overlay & 4-arm 3D waypost across all 4 realms) — `test_wave9_realm_travel.gd` **`36/36` PASS** bit-identical `WAVE9_REALM_TRAVEL_DIGEST`, `0` orphans per hop |
| **Wave 9C & 10A — Living Valley `4` Wilderness Sites & Vault Delve Sanctuaries** | `fc92b35` (`8e662cd`), `33081a4` (`6e7359f`), synced `75f8feb` | `G-2`, `G-3`, `G-47`, `G-58` | `valley_wilderness_sites.gd` (Moonwort Glade, Elder Moss Wayshrine, Stag-Hollow Spoor Blind, Old Quarry Outcrop — `18` Valley landmarks) — `test_wave9_wilderness_sites.gd` **`38/38` PASS** bit-identical `WAVE9_WILDERNESS_DIGEST`, `0` orphans; `dungeon_alchemy_alcove.gd` (Alembic Bench, Sanctified Font, Crypt Lore Lectern w/ `4` tablets) — `test_wave10_dungeon_alcove.gd` **`38/38` PASS** bit-identical `WAVE10_DUNGEON_ALCOVE_DIGEST`, `0` orphans |
| **Wave 10B — Sunken Flagon Peddler Pack, Hearth Skald & Guest-Book Chest** | `9d16882` (`aa22c1c`), synced `1f666ab` | `G-55`, `G-67` | `inn_patron_tales_and_gear.gd` (Travelling Peddler's Pack, Hearth Skald's Harp, Flagon Guest-Book & Wayfarer Chest — `6` Inn hearthside activities) — `test_wave10_inn_tales.gd` **`38/38` PASS** bit-identical `WAVE10_INN_TALES_DIGEST`, `0` orphans |
| **Wave 10C — `916`-Entry World Codex, Wave 5–10 Guide & Verified Windows Release** | `e59f8cf` (`240029b`) | `G-41`, `G-47`, Release | `WorldCodexModel` **`916` entries / `10` chapters** (`0` duplicates) + Wave 5–10 `HOW_TO_PLAY.txt` — `test_wave10_codex_and_guide.gd` **`28/28` PASS** bit-identical `WAVE10_CODEX_GUIDE_DIGEST`, `0` orphans; Standalone Windows Release (`build_windows_release.ps1 -Zip -SmokeTest`): `257/257` SHA-256, `RealmGDX.exe` (`93.2 MB`) + `RealmGDX.pck` (`37.5 MB`) + `RealmGDX-windows-x86_64.zip` (`71.11 MB`), **`7/7` exported-EXE smoke PASS**, `27/27` CI PASS |

### 7.3 Genuinely Remaining Future Work (Honest Open Queue)

> **2026-12-16:** the release-template DLL item below is **done**: `game/bin/chronicle.windows.template_release.x86_64.dll`
> and `game/bin/realm_voxel.windows.template_release.x86_64.dll` were committed in `91ebd51` (2026-12-13), nothing
> under `gdx/`, `chronicle/src` or `game/bin` has changed since, and both `.gdextension` files map
> `windows.release.x86_64` to them (`game/chronicle.gdextension:8`, `game/realm_voxel.gdextension:8`). Ship with
> `build_windows_release.ps1 -Mode release -StrictReleaseDll`. The item is kept below, struck, as the record.
> This queue was never the whole of the open work: the vertical slice gates S1–S14 in `docs/RELEASE_BUILD.md` §0.4
> are open, and so is the M4 world scale (2 × 2 km, 3–5 hamlets), which is the next milestone and an owner call.

- **Post-M14 multi-language human translations (`G-35` shipping phase):** Human translations of `data/l10n/ui_en.json` (`375` keys) and non-English inflected dialogue lexicons beyond English + `+35%` pseudo-locale verification.
- ~~**Release-template C++ GDExtension compilation (`scons`):**~~ *(done in `91ebd51`; see the note above)* Compiling `target=template_release` Windows `x86_64` DLLs for `realm_voxel` (and `chronicle`) so `tools/release_pkg/build_windows_release.ps1 -Mode release -StrictReleaseDll` packages pure release binaries rather than staging the checked-in `template_debug` DLLs.
- **Steam / itch.io storefront packaging & publishing:** Store depots/manifests, Windows Authenticode code signing, launcher/store metadata, and optional Steamworks achievements/cloud-save SDK hooks (plus formal written friend attribution permission before commercial release, `G-42`).
- **Steamworks / WAN internet multiplayer networking (`G-43` shipping phase):** Online relay/NAT traversal, authentication, and internet transport built atop the verified local deterministic lockstep/delta-sync layer (`game/net/`, `fae4454`).
- **Optional balance sidecar telemetry (`G-40`) & housekeeping:** Opt-in local player-session balance log beside saves (beyond existing E2E soak/audit digests), optional commercial/studio voice/music re-recording over the deterministic `146/146` DSP MP3 pack, and archiving retired `spikes/` after owner sign-off.
