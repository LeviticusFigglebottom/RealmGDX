# Saves: one envelope for every system

*Status: v1 spec, 2026-12-13 (OFFLOAD JOB-035). Implements GAPS G-36 on top of SIM_CONTRACT §15. Nothing here changes
SIM_CONTRACT; where this spec goes beyond it, the item is marked **proposed** and the questions that would change the
contract are in §6.*

**Tools:**

- `tools/save_audit/save_audit.py` finds every persistence entry point and checks the mapping table in §5.
- `tools/save_audit/envelope.py` is the reference reader, writer and validator for the envelope (the PC's test oracle).
- Run `python3 tools/save_audit/envelope.py validate <file>` on any `.rlmsav`, including today's Chronicle saves.

---

## 1. The finding

**The playable game has no save.** The only game data `game/` writes to disk is client preferences
(`game/scenes/inn/player_prefs.gd`, a `ConfigFile` per player slot). Besides that it writes a debug fall log, a
dungeon build cache and golden-test output. Everything else that `game/` can serialise (person store, blame table, actor
snapshots, dialogue memory, commands) is encoded in memory and never reaches a file.

**The spikes invented their own formats.** M4 to M8 were built as separate headless projects, and each one carries its
own persistence. The audit finds **223 entry points in 107 files**. The 16 formats that hold game state are below. The
remaining entry points are plan caches, render caches, perf reports and logs, which never belong in a save.

| # | Format | Where | Encoding | Checksum | 64-bit ints | Version | Per-slot |
|---|---|---|---|---|---|---|---|
| 1 | `RLMSAVE` format 2 | `chronicle/src/save.cpp` | binary, §15.1-style chunks | CRC-32 per chunk | native | format 2, contract 0.4, per-chunk | `PSLT` rows |
| 2 | `DLT2` deltas | `chronicle/src/save.cpp` | binary (§20.5) | base and target state hash | native | per-table `chunk_version` | `PSLT` keyed by slot |
| 3 | M4 valley bundle | `spikes/m4_quests/core/valley_save.gd` | `.rlmsav` plus a `.meta.json` sidecar | SHA-256 (bundle and binary) | `{"__i64__": "<decimal>"}` above 2^53 only | `realm-m4-valley-save` v1 | quest log keyed by slot |
| 4 | M4 quest log and director | `spikes/m4_quests/quests/*` | dict inside #3 | none of their own | decimal strings | `version` 1 | log yes |
| 5 | M5 density director | `spikes/m5_quests_director/quests/density_director.gd` | JSON | 64-bit `state_hash_hex` | hex strings | `realm-m5-density-director` v1 | yes |
| 6 | M5 item ledger | `spikes/m5_crafting/crafting/item_ledger.gd` | JSON | `state_hash_hex` | hex strings | `realm-item-ledger/1` | slots keyed `"0"`, `"1"` |
| 7 | M5 dungeon mechanics | `spikes/m5_dungeons/dungeons/dungeon_mechanics.gd` | JSON | `state_hash` (hex) | seed as decimal string, rest unguarded | `schema_version` 1 | `players` |
| 8 | M5 stealth and gathering | `spikes/m5_stealth_gather/core/sg_session.gd` | JSON, plus `base_voxel_b64` | `state_hash_hex` | hex strings | `schema_version` 1 | yes |
| 9 | M5 bestiary | `spikes/m5_bestiary/bestiary/{lair_sim,monster_ai}.gd` | dict | none | decimal-string keys, raw seed | lairs `schema_version` 1; monster AI none | yes |
| 10 | M6 notables v2 and politics | `spikes/m6_notables_v2/notables/*` | JSON | `state_hash_hex` | `{"$i64": "<16 hex>"}` on every int | `realm-m6-notables-v2` v1 | yes |
| 11 | M7 craft and crime | `spikes/m7_craft_crime/core/cc_session.gd` | JSON | `state_hash_hex` | hex strings | `schema_version` 1 (parts: none) | yes |
| 12 | M7 progression | `spikes/m7_progression/progression/*` | JSON, 5 nested formats | a checksum per part plus one overall | `*_hex` keys | 5 format tags, each v1 | yes |
| 13 | M8 scale and travel | `spikes/m8_scale_travel/core/m8_session.gd` | JSON | `checksum_hex` | `{"$i64": ...}` | `realm-m8-scale-travel` v1 (parts: none) | yes |
| 14 | Godot `var_to_bytes` | `game/people/person_store.gd`, `game/matter/blame_table.gd`, `game/core/commands/game_command.gd` | Godot Variant binary | none | native | `v` 1 | no |
| 15 | Actor snapshot | `game/actors/player/rig_actor.gd`, `combat/*` | dict with `Vector3` floats | none | unguarded | `STATE_VERSION` 1 | no |
| 16 | Client prefs | `game/scenes/inn/player_prefs.gd` | `ConfigFile` at `user://m2_prefs_<slot>.cfg` | none | n/a | none | file per slot |

**What the audit says, in one line each:**

- Three JSON conventions for 64-bit integers coexist: `__i64__` decimal tags, `$i64` hex tags and hex strings. Several
  dict formats have no guard at all, so any id or tick above 2^53 silently loses precision in JSON.
- There are 7 copies of a `hash_variant` and `to_hex64` helper (one `*_rng.gd` per spike). They have drifted apart:
  no two `hash_variant` bodies are identical, so one spike's checksum cannot check another spike's file.
- The monster AI dict and the parts inside formats 11 and 13 carry no version field, so they cannot be migrated.
- Format 8 embeds the whole base voxel volume as base64. SIM_CONTRACT §15.3 stores only deltas against the generator.
- Format 14 uses `var_to_bytes`. The game's own comment says Godot versions it, so a Godot upgrade could break a save.
  It must not reach disk.
- Chronicle's real saver already follows most of §15.1, but not all of it (§6 Q1 to Q3):
  - it writes format 2;
  - it uses a fixed header instead of TLV;
  - its loader walks its own chunk list, so an unknown chunk *between* its chunks fails the load, while anything
    *after* `JRNL` is silently ignored. Tested: a game chunk appended after `JRNL` loads; a format-3 file is refused
    with "unknown save format".

Measured on `old_empire` seed 7 with the current Chronicle (built from this tree, Linux):

- Year 3 (2 players): 1.3 MB.
- Year 100: 7.2 MB. The largest chunks are `EVNT` 2.6 MB, `BLDG` 1.4 MB, `HOUS` 1.3 MB and `SITU` 1.1 MB.
- zlib level 1 shrinks the year-100 save to 25 %.
- `envelope.py` parses and CRC-checks the 7.2 MB file in about 6 ms.

---

## 2. The envelope

**One file per save, one chunk per subsystem.** The envelope is the §15.1 `RLMSAVE` container. Chronicle keeps
writing its contract chunks. The game layer appends one non-contract chunk per subsystem. There are no sidecar files.

```
"RLMSAVE\0"  u32 format_version = 3  u16 contract_major  u16 contract_minor        §15.1 (decided)
u32 header_len; TLV records {u16 tag; u32 len; bytes}...; u32 header_crc32          field list §15.1; layout proposed
chunks: repeated {u32 FourCC; u16 chunk_version; u16 flags; u64 length; u32 crc32; payload}   §15.1 (decided)
END_ {u32 chunk_count; u64 end_offset}                                              proposed
```

**Byte layout:**

- Little-endian throughout (§15.1). CRC-32 is IEEE (zlib); `envelope.py` tests it against `save.cpp` bit for bit.
- A FourCC is stored as `t[0] | t[1]<<8 | ...`, the same as `save.cpp` `fourcc()`.

**Header TLVs:**

- Tags 1 to 9 are the §15.1 list: `world_seed`, `tick`, `theme_id`, `registry_hash`, `game_build`, `schema_version`,
  the canonical world knob table, `journal_cursor` and `player_slot_count`.
- Proposed additions (`0x100` and up) cover the save-list UI and recovery: `state_hash`, `save_serial`, `save_kind`
  (manual, auto, quick, ironman, exit), `ironman`, `wallclock_unix`, `label` and `world_id`.
- Readers skip unknown TLVs.
- The header CRC (proposed) closes a gap: §15.1 protects chunks but not the header.

**Chunk flags:**

| Bit | Name | Status |
|---|---|---|
| 1 | `CONTRACT` | §15.1; bit value from `save.cpp` |
| 2 | `OPTIONAL` | §15.1; bit value from `save.cpp` |
| 4 | `LZ4` | §15.1 provisional; bit value proposed |
| 8 | `JSON` | proposed |
| 16 | `SECTIONED` | proposed |

Exactly one of `CONTRACT` and `OPTIONAL` is set. Readers skip an unknown OPTIONAL chunk and refuse an unknown CONTRACT
chunk (§15.1).

**Payloads:**

- **Contract chunks and `JRNL`** are always the canonical binary rows (§15.1).
- **Game-layer chunks** may carry **envelope JSON** (proposed) during the transition. That is UTF-8, sorted keys,
  compact, no NaN or Inf, and any integer beyond ±(2^53−1) written as `{"$i64": "<16 lowercase hex>"}`. This is the
  M6/M8 convention, adopted as is. A chunk moves to binary by bumping its `chunk_version` and registering a migration.
- **SECTIONED payloads** are `u32 count` followed by `{u32 key; u16 version; u16 flags (JSON only); u32 length;
  bytes}`, with keys strictly ascending.
  - Per-player chunks key sections by **player slot** (0..N−1).
  - "Mixed" chunks add section **255** for world state. That matches journal slot 255 = host/system in §15.3.
  - `BUBL` keys its sections by subsystem FourCC.

**Chunk list:**

| Tag | Owner | Scope | Status |
|---|---|---|---|
| `KNOB` `MAP_` `PERS` `HOUS` `SETL` `BLDG` `PROV` `FCTN` `PRTY` `SITE` `ITEM` `EVNT` `INFO` `RELN` `SKIL` `SITU` `QUST` `POLI` `ROUT` `ANML` `PSLT` `DIRV` `NEWS` `TDAY` `HEIR` `RWTH` `PLCE` `STND` `SCHD` | Chronicle §6 tables (contract, hashed) | world | §15.2 (decided or staged) |
| `JRNL` | Chronicle journal of external input since the last keyframe | world | §15.3 |
| `KEYF` | Chronicle decadal keyframes, `DLT2` | world | §15.2 (staged) |
| `VOXD` | VoxelWorld edits per 64³ section | world | §15.3 (staged) |
| `BUBL` | Bubble: `ACTR` actors, `BLAM` blame table, `MATR` MatterSim, `MNST` monster AI, `STLH` stealth and pickpocket, `PSTR` local person store | world, sectioned by subsystem | §15.2 (staged); section split proposed |
| `LDGR` | per-player item ledgers (CRAFTING §13) | **per slot** | §15.2 (staged); since 2026-12-21 also `quickbar` (7 cells, written only when something stands on it) and off-body containers with a `place` (home chest `chest.*`, heaps `ground.*`; a bought house's chest is the container named by its deed's `storage_chest_id`, its goods and money (`money_cp`) in the container's `goods`, cloud W ledger) |
| `PLYR` | per-player UI: quest log, notes, map marks, recipes, dialogue memory, player-scope knob values | **per slot** | §15.2 (staged) |
| `QDIR` | quest director bindings, beat engine, density director | mixed | proposed |
| `DUNG` | dungeon mechanics per dungeon site (gates, keys, puzzles, traps, ladders) | mixed | proposed |
| `GATH` | forage nodes and regrowth, hunt tracks, mine hit counters | mixed | proposed |
| `LAIR` | lair growth and raiding parties; lairs each player has found | mixed | proposed |
| `NOTB` | notables v2 (ambitions, succession, elections); per-player political ledgers | mixed | proposed |
| `CRIM` | syndicates, heat and fence (world); trials, wanted, disguise, guild rank (per slot) | mixed | proposed |
| `PROG` | weapon skills, companion approval, property deeds, reputation (per slot); council votes (world) | mixed | proposed |
| `TRVL` | position, purse, mounts, saddlebags, ferry passages, news inbox (per slot) | mixed | proposed |
| `ECON` | siege and wall integrity, market days (world); bank accounts, loans, letters of credit (per slot) | mixed | proposed |
| `WARB` | an instanced war band battle | world | proposed |
| `RSCH` | Region-tier schedule overrides (the closed-form schedule itself is never stored) | world | proposed |
| `END_` | terminator: chunk count and its own offset | — | proposed |

Plots against a ruler (SIM_CONTRACT §20.12, 2026-12-21) add no chunk: a player's plot is an `SK_PLOT` row of `SITU`
that also fills `wanting[1]` (the claimant), `wanting[2]` (the organiser), `subjects[1..2]` (players in prison),
`due` (their release) and `close_event` (their sentence); members carry `PERS.plot`. `PlotDesk`
(`game/world/realm/plot_desk.gd`) saves nothing: its last result per slot is a view, and a price on a slot's head
reaches `TrialSim` (saved with the hub's crime state) as a bounty.

**Rules for the chunks:**

- **Order.** Chunks follow §15.2 table order, then the proposed chunks in the order above, then `END_`.
- **Required.** `KNOB`, `PSLT` and `END_` are required.
- **Not yet written.** A staged chunk is simply absent until its subsystem writes it.
- **Per-world vs per-player.**
  - Everything a player *is* in the sim (their Person, PlayerSlot, Standing, Skills) lives in the contract tables, as
    §15.2 already says.
  - Everything that belongs to one player but is not sim state lives in a slot section: their ledger, UI, purse,
    mounts, political ledger and so on.
  - Section 255 holds what the players share.
  - No chunk is keyed by "the player" (MULTIPLAYER_READY rules 1 and 9).
  - Client prefs (camera, sensitivity) stay outside the save in `user://prefs_<slot>.cfg` (rule 10). Player-scope knob
    values are mirrored into `PLYR`.

**Versions** (§15.5, implemented in `envelope.py`):

- **`contract_major` mismatch:** the load is refused, and the error names both versions.
- **Older `contract_minor` or `chunk_version`:** the load runs the registered `migrate_<TAG>_v<N>_to_v<N+1>` chain and
  refuses if a step is missing.
- **Anything newer:** refused.
- **Today's registry:** `migrate_PRTY_v1_to_v2` and `migrate_SITU_v2_to_v3`, which are the two migrations `save.cpp`
  implements.
- **Legacy format 2:** Chronicle's current file is read as legacy format 2 and upgraded (`format_v2_to_v3`):
  - the header becomes TLV;
  - `registry_hash` and `schema_version` default to 0;
  - `player_slot_count` comes from `PSLT`.

---

## 3. Policy

**Autosave triggers:**

- **Travel:** on arrival, after fast-travel or ferry compression ends.
- **Sleep:** on waking, after the sleep compression ends.
- **Entering a dungeon:** at the door, on the last tick outside.
- **Exit to menu:** writes an autosave with `save_kind` = exit.
- **Fallback timer (proposed):** every 15 real minutes if no trigger fired.

**Autosave limits (proposed):**

- Autosaves are debounced: at least 60 s of real time between them.
- No autosave while any slot is in combat (hostile aggro), falling, in dialogue or in a trial. A trigger that fires
  then is deferred until the state clears.
- In multiplayer only the host saves. Any slot's travel or dungeon entry fires the host's trigger. Sleep already needs
  every slot to agree (§20.6).

**Quicksave and quickload:**

- **Quicksave** (F5) writes `quick.rlmsav`.
- **Quickload** (F9) loads it. If it fails validation, keep-last-good picks the newest good save in the folder and the
  UI says so.
- Both are off in ironman.

**Slot folders:**

- Each world has its own folder: `user://saves/<world_id>/`.
- Autosaves **rotate through 3 files**, `auto.0` to `auto.2`. The writer replaces a missing file first, then a damaged
  one, then the oldest serial. It never replaces the newest good autosave.
- **Manual saves** are `manual.<n>.rlmsav`, with no fixed limit.
- `save_serial` in the header orders the saves in a folder (`envelope.py` `write_autosave`, `autosave_target`).

**Keep last good:**

- Every write goes to `<name>.tmp`, is fsynced, then renamed over the target. A crash leaves the old file or a
  `.tmp`, never a half file under the real name.
- After writing, the saver re-reads and validates the new file. That takes about 6 ms for 7 MB.
- Loading uses `pick_last_good`: the newest file by serial that passes every check (CRCs, header CRC, `END_`, versions,
  slot ranges).
- Damaged files newer than the one loaded are reported to the player, not deleted.
- `.tmp` files are ignored and cleaned up on the next successful save.

**Ironman** (when `combat.permadeath` = true):

- One save, `ironman.rlmsav`, with `ironman` = 1 in the header. It is written at every autosave trigger and on quit.
  There are no manual or quick saves.
- Keep-last-good still keeps `ironman.prev.rlmsav`, the previous good write. It is used only when the main file fails
  validation (a crash mid-write) and is never shown in the UI.
- On permadeath the character's save is closed out: the file is kept as a read-only chronicle and cannot be loaded to
  play.

**Saving without a frame hitch** (G-36):

1. At a tick boundary, after P3 and before the next P0, the main thread takes a **copy**. That covers Chronicle's
   tables, which are value types (copy-on-write or a memcpy of the table vectors), the voxel edit logs and each
   subsystem's chunk payload via `to_dict()`.
2. A **worker thread** serialises, CRCs, writes, fsyncs, renames and validates.
3. The main thread never waits on disk.
4. If the previous save is still writing, a new trigger is coalesced, not queued.

Targets (proposed):

- Copy: under 2 ms on the main thread for a medium world.
- Total time: under 1 s off-thread.
- Load: under 3 s.

**What a save leaves in memory** (measured 2026-12-22, Linux headless, `tests/saves/probe_save_memory.gd`):

A decoded save is about ten times its file: 4.7 MB on the disk is 37 MB decoded in the home valley, and 57 MB is
490 MB in "A Land at War" (its quest director holds 8,243 quests, 47 MB of the file). So nobody keeps one:

- The result of a save (`last_autosave_result`, `save_valley`) has an `envelope` without contents: the header, and per
  chunk its tag, version, flags, CRC, offset and size.
- "Is this file whole, and what is its serial?" (the ring, the next serial, the `.bak`, the check after a write) is
  `SaveGame.check_file`: every length, flag, version and CRC, but the JSON is not decoded. Its answer is remembered
  by the bytes (size and MD5, 32 of them, some 200 KB). A load still decodes and checks everything.
- What `validate_file` remembers for the title and the launcher is handed to the load, not copied, and let go once a
  journey has begun.
- The copy of the session goes part by part as it becomes words, and is written without a second copy in between.

`tests/saves/test_save_memory.gd` holds this: seven autosaves add at most 8 MB, ten saves with three F5 at most 40.

**Size budget** (proposed; §15.1 already plans LZ4 per chunk above 50 MB):

| Part | Budget | Notes |
|---|---|---|
| Contract chunks | ≤ 48 MB | 7.2 MB measured at year 100 on medium; §15.3 says "tens of MB" |
| `VOXD` | ≤ 32 MB | cap each 64³ section at 4096 runs, merge adjacent runs on save, drop deltas inside replaced plans (§15.3) |
| Game-layer chunks | ≤ 4 MB in total, ≤ 1 MB each | — |
| `PLYR` + `LDGR` | ≤ 256 KB per slot | — |
| `KEYF` | ≤ 10 decadal keyframes | thinned by `history.snapshot_interval_years` |
| Whole file | ≤ 100 MB | — |

When a file passes 50 MB, turn on `LZ4` for `EVNT`, `BLDG`, `HOUS`, `SITU` and `VOXD`. The CRC covers the stored
(compressed) bytes.

---

## 4. Migration plan: each spike format into its chunk

**A bridge that works with today's Chronicle.** The first save can ship before Chronicle adopts format 3. Let
Chronicle write its format-2 file as it does now, then append the game-layer chunks after `JRNL` (OPTIONAL flag, the
layout from §2). Today's Chronicle loader ignores them, and `envelope.py` already validates such a file as legacy
format 2. Both were tested on a real save. Once Q1 to Q3 are settled, switch the preamble to format 3, add the TLV
header and `END_`; `upgrade_legacy()` shows the conversion.

The shared steps for every spike:

1. Drop the spike's own `format`, `version` and `state_hash_hex` wrapper: `chunk_version` and the chunk CRC replace it.
2. Drop `world_seed` and `tick` copies: the header has them.
3. Convert 64-bit values to envelope JSON (`$i64`).
4. Split per-slot data into slot sections and shared data into section 255.
5. Ship one `tests/saves/` fixture per chunk version (§15.5).

| Spike format | Into | Specific steps |
|---|---|---|
| M4 valley bundle (#3) | the envelope itself | Write one file instead of `.rlmsav` plus `.meta.json`. The SHA-256 pair is replaced by chunk CRCs, the header CRC and `END_`. `delta_table` is dropped (deltas are `DLT2` in `KEYF`). Change `__i64__` decimal to `$i64` hex. |
| M4 quest log (#4) | `PLYR` slot sections, key `quest_log` | Its decimal-string ids become `$i64`. Its per-slot SHA-256 isolation hashes become test-only. |
| M4 quest director, M5 beat engine, M5 density director (#4, #5) | `QDIR` (255: bindings, beats, density; slots: per-slot density state) | Long term, these move into the `QUST`/`SITU` contract tables once Chronicle owns quests. |
| M5 item ledger (#6) | `LDGR` slot sections | Slot keys `"0"`, `"1"` become section keys. `promoted_cap` is the knob `crafting.promoted_cap` (in `KNOB`). `command_log` becomes `JRNL` entries. The global `next_item_seq` goes into each slot's section; see Q6. |
| M5 dungeon mechanics (#7) | `DUNG` (255: one entry per dungeon, keyed by Site id; slots: `players`) | Drop the decimal-string seed. Mechanism events that matter to the sim go out as Deeds (`JRNL`). |
| M5 stealth and gathering (#8) | split: `BUBL/STLH`, `GATH`, `VOXD` | `stealth_sim` and `pickpocket` go to `BUBL/STLH`. `dig_mine`'s voxel edits become `VOXD` runs, and its hit counters go to `GATH`. `forage_hunt` goes to `GATH`. **`base_voxel_b64` is dropped**: the base volume regenerates from the seed. |
| M5 bestiary (#9) | `LAIR` (255: lairs, raid parties; slots: discovered and cleared lairs), `BUBL/MNST` (monsters inside a bubble) | Add a version to the monster AI (missing today) and `$i64` to both. |
| M6 notables and politics (#10) | `NOTB` (255: notables sim; slots: political ledgers) | Already `$i64`, so the JSON moves over as is. Long term, ambitions, succession and elections live in `PERS`/`FCTN`/`SITU`. |
| M7 craft and crime (#11) | `LDGR` (`simple_craft_sim`: sessions and finished items as ledger records), `CRIM` (`trial_sim`, `disguise_sim`, `underworld_sim`) | Add versions to the 4 parts. Change hex strings to `$i64`. |
| M7 progression (#12) | `PROG` (slots: weapon skills, companions, deeds, reputation; 255: council votes) | Rename `*_hex` keys back to plain ints. Long term: `SKIL`, `STND`, `RELN` companion bond and `BLDG` owner contract rows. |
| M8 scale and travel (#13) | `TRVL`, `ECON`, `WARB`, `RSCH`; `world_silhouettes` is not saved | Store only `actor_override` and `last_tick` from `region_schedules` (role and phase are closed form). Silhouettes regenerate from Chronicle and the seed. |
| Godot `var_to_bytes` (#14) | `BUBL/PSTR`, `BUBL/BLAM`; commands into `JRNL` | Re-encode as envelope JSON sections. `var_to_bytes` is banned on disk. |
| Actor snapshot (#15) | `BUBL/ACTR` | Quantise `Vector3` to fixed point or keep it as floats in JSON (presentation state, outside the hash). |
| Client prefs (#16) | stays outside the save | Rename `m2_prefs_<slot>.cfg` to `prefs_<slot>.cfg`. Mirror player-scope knobs into `PLYR`. |

---

## 5. Mapping table (machine-checked)

Each row maps an entry point (`path`, `path::function`, or a glob where `*` stays inside a folder and `**` crosses
folders) to a chunk.

- **Chunk values:**
  - a tag;
  - `TAG/SECTION` for a `BUBL` section;
  - `ENVELOPE` for a composite writer that fills several chunks;
  - `none:<reason>` for something that must never enter a save. The reasons are `plan-cache` (§15.4), `derived`,
    `client-prefs`, `tooling`, `debug-log`, `data-loader` and `cache`.
- **Specificity:** the most specific row wins (an exact function beats a file, and a file beats a glob).
- **`--check`:**
  - fails on an entry point that no row covers;
  - fails on a row that no longer matches anything;
  - fails on an unknown chunk;
  - fails on a scope that disagrees with the `envelope.py` registry.

<!-- save-audit:map:begin -->
| Entry point | Chunk | Scope | Note |
|---|---|---|---|
| `chronicle/src/save.cpp` | `ENVELOPE` | - | Chronicle writes the preamble, header and contract chunks plus `JRNL`; becomes the envelope core |
| `chronicle/src/save.cpp::encode_delta` | `KEYF` | world | `DLT2` keyframe deltas (same bytes as the network) |
| `chronicle/src/save.cpp::apply_delta` | `KEYF` | world | `DLT2` keyframe deltas |
| `chronicle/gdx/src/chronicle_gd.cpp` | `ENVELOPE` | - | GDExtension `save_snapshot` / `load_snapshot` |
| `chronicle/src/knobs.cpp::load` | `none:data-loader` | - | reads preset JSON; the resolved table is saved in `KNOB` |
| `**/actors/player/rig_actor.gd` | `BUBL/ACTR` | world | game, hamlet |
| `spikes/m4_dungeon/actors/rig_actor.gd` | `BUBL/ACTR` | world | |
| `**/combat/action_fsm.gd` | `BUBL/ACTR` | world | game, hamlet, m4_dungeon, villagers |
| `**/combat/vitals.gd` | `BUBL/ACTR` | world | |
| `**/core/commands/game_command.gd` | `JRNL` | world | commands are journal entries (§15.3) |
| `game/core/data_root.gd` | `none:data-loader` | - | unified portable data root (`load_json`) |
| `game/themes/theme_data.gd` | `none:data-loader` | - | active-theme data paths over `DataRoot.load_json` (c-theme, B5) |
| `game/core/data_packs.gd` | `none:data-loader` | - | layered data-pack resolver over `DataRoot` (`load_json`); reads design data and packs, writes nothing |
| `game/core/client_prefs_store.gd` | `none:client-prefs` | - | per-slot `prefs_<slot>.cfg` and `host_prefs.cfg` outside world saves (MULTIPLAYER_READY rule 10) |
| `game/core/client_prefs_store.gd::to_dict` | `PLYR` | slot | mirrors player-scope prefs into `PLYR` slot section |
| `game/core/client_prefs_store.gd::from_dict` | `PLYR` | slot | restores mirrored player-scope prefs from `PLYR` slot section |
| `game/core/balance_telemetry.gd` | `none:debug-log` | - | opt-in local balance telemetry JSONL sidecar (G-40; never enters save) |
| `game/core/culture_registry.gd::_put` | `none:derived` | - | the folder a v2 world's Chronicle reads when mods bring peoples or lands (`user://chronicle_data/<hash>`): the game's files with the mods' rows after them; made anew from the pack or from the save's `pack_peoples` |
| `game/core/pack_presets.gd::_write` | `none:derived` | - | a mod's preset with all it inherits, written to the user's folder for the Chronicle to read at New Journey; made anew from the pack each time, and the journey's save carries the rules themselves |
| `game/core/input_binder.gd` | `none:client-prefs` | - | per-slot `bindings_<slot>.cfg` keybind overrides outside world saves |
| `game/ui/screens/onboarding_overlay.gd` | `none:client-prefs` | - | per-slot `onboarding_<slot>.cfg` arrival guidance state outside world saves |
| `game/ui/models/civic_cards_model.gd` | `none:derived` | - | Track 3b headless panel model: `snapshot` is a read-only view of the live sims for a panel and its tests, never saved |
| `game/ui/models/livelihood_hud_model.gd` | `none:derived` | - | Track 3b headless panel model: `snapshot` is a read-only view of the live sims for a panel and its tests, never saved |
| `game/ui/models/spell_composer_model.gd` | `none:derived` | - | Track 3b headless panel model: `snapshot` is a read-only view of the live sims for a panel and its tests, never saved |
| `game/ui/models/war_sea_cards_model.gd` | `none:derived` | - | Track 3b headless panel model: `snapshot` is a read-only view of the live sims for a panel and its tests, never saved |
| `game/ui/models/new_journey_model.gd` | `none:client-prefs` | - | per-slot New Journey panel state (discipline before Begin, first-evening beat) kept beside the save like `onboarding_overlay`; the discipline enters the world through `CreatorRules.finalize` |
| `game/ui/models/world_setup_model.gd` | `none:derived` | - | headless New Journey / Watch Mode / Adopt-Notable setup model: `snapshot` is a read-only view before `ValleySession.boot()`, never saved |
| `game/ui/models/war_band_model.gd` | `none:derived` | - | headless P5 war-band panel model: `snapshot` reads `WarBandSave`, never saved separately |
| `game/ui/models/companion_party_model.gd` | `none:derived` | - | headless M7 companion-party panel model: `snapshot` reads `ProgressionWorld.companion_party`, never saved separately |
| `game/ui/models/skill_tree_model.gd` | `none:derived` | - | cloud SK skill tree panel model: `snapshot` reads the session's `SkillBook`, never saved separately |
| `game/ui/models/character_sheet_model.gd` | `none:derived` | - | cloud SK character sheet model: `snapshot` reads the session (journey, skill book, law, band, homes) and the hero's body, never saved separately |
| `game/ui/models/atlas_travel_model.gd` | `none:derived` | - | headless M4/M8 world-atlas & fast-travel panel model: `snapshot` reads `ValleySession` travel state, never saved separately |
| `game/ui/models/site_dungeon_model.gd` | `none:derived` | - | headless Cloud K site-dungeon explorer model: `snapshot` reads `SiteDungeonSave` & `SiteDungeonRoster`, never saved separately |
| `game/ui/models/law_crime_model.gd` | `none:derived` | - | headless M7 law/bounty/trial/disguise panel model: `snapshot` reads `CcSession`, never saved separately |
| `game/ui/models/character_inventory_model.gd` | `none:derived` | - | headless core character/attributes/perks/inventory/equipment/crafting panel model: `snapshot` reads `ProgressionWorld` & `ValleySession`, never saved separately |
| `game/ui/models/journal_chronicle_model.gd` | `none:derived` | - | headless journal/quests/rumours/situations/chronicle/notices panel model: `snapshot` reads `ValleySession` & `Chronicle`, never saved separately |
| `game/ui/models/market_trade_model.gd` | `none:derived` | - | headless market/prices/trade/banking/property panel model: `snapshot` reads `ValleyMarket`, `BankingCouncil`, & `ValleyManor`, never saved separately |
| `game/ui/models/camp_gather_model.gd` | `none:derived` | - | headless wilderness campcraft & gathering panel model: `snapshot` reads `CampcraftHearthSim` & `SgSession`, never saved separately |
| `game/ui/models/election_campaign_model.gd` | `none:derived` | - | headless civic election campaign panel model: `snapshot` reads `ElectionCampaignSim`, never saved separately |
| `game/ui/models/crafting_workshop_model.gd` | `none:derived` | - | headless full crafting workshop panel model: `snapshot` reads `ItemLedger`, `SimpleCraftSim`, `M9AlchemyForge` & `EnchantingReservedCrafts`, never saved separately |
| `game/ui/models/homestead_family_model.gd` | `none:derived` | - | headless M11 homestead/farming/business/manor/family/pets/rowboats panel model: `snapshot` reads `LivelihoodsSession` & `ValleyManor`, never saved separately |
| `game/ui/models/stealth_heist_model.gd` | `none:derived` | - | headless stealth/lockpick/traps/pickpocket panel model: `snapshot` reads `LockpickTrapStealthSim` & `SgSession`, never saved separately |
| `game/ui/models/depth_realm_model.gd` | `none:derived` | - | headless M13 mounted/stables/naval/lordship/voxel-lots panel model: `snapshot` reads `M13Session` & `HorsemanshipStablesSim`, never saved separately |
| `game/ui/models/world_codex_panel_model.gd` | `none:derived` | - | headless player-facing Illustrated World Codex panel model (G-47): `snapshot` reads `WorldCodexModel`, never saved separately |
| `game/ui/models/court_politics_faith_model.gd` | `none:derived` | - | headless notables intrigue, Post-M14 religion/mind-magic/vassalage/epoch & astronomy panel model: `snapshot` reads live sims, never saved separately |
| `game/ui/models/settings_mods_save_model.gd` | `none:derived` | - | headless settings/controls/mods/saves/telemetry panel model: `snapshot` reads `ClientPrefsStore`, `InputBinder`, `DataPacks` & `AutosaveManager` |
| `game/ui/models/settings_mods_save_model.gd::write_enabled_manifest` | `none:client-prefs` | - | host-only atomic writer for `<mods_dir>/enabled.json` mod load-order manifest outside world saves |
| `game/ui/models/institutions_realm_model.gd` | `none:derived` | - | headless 26th UiPanelModel over the 12 Tier-2 institutional simulations: `snapshot` reads `InstitutionalRealmHub`, never saved separately |
| `game/ui/models/realm_enterprise_model.gd` | `none:derived` | - | headless 27th UiPanelModel over the 12 Tier-2 frontier/estate/craft/trade/mercenary simulations: `snapshot` reads `RealmEnterpriseHub`, never saved separately |
| `game/ui/models/realm_civic_martial_model.gd` | `none:derived` | - | headless 28th UiPanelModel over the 12 Tier-2 martial/civic/frontier simulations: `snapshot` reads `RealmCivicMartialHub`, never saved separately |
| `game/ui/models/realm_artisans_model.gd` | `none:derived` | - | headless 29th UiPanelModel over the 12 Tier-2 guild & artisan craft simulations: `snapshot` reads `RealmArtisansHub`, never saved separately |
| `game/ui/models/realm_agrarian_model.gd` | `none:derived` | - | headless 30th UiPanelModel over the 9 Tier-2 rural estate, harvest & agricultural works simulations: `snapshot` reads `RealmAgrarianHub`, never saved separately |
| `game/ui/models/realm_court_spectacle_model.gd` | `none:derived` | - | headless 31st UiPanelModel over the final 9 Tier-2 court luxury, sanctuary, fauna & civic spectacle simulations: `snapshot` reads `RealmCourtSpectacleHub`, never saved separately |
| `game/ui/models/tactical_combat_model.gd` | `none:derived` | - | headless M9 directional combat/armour, bosses, lairs, dungeon puzzles, wildlife spoor & hardship scars panel model: `snapshot` reads live sims, never saved separately |
| `game/core/game_session.gd` | `PLYR` | slot | `GameSession.Unclaimed`: not a store of its own: whatever part of a file, in any game chunk, belongs to a store nobody has registered, held as it came and written again as it came (6b) |
| `game/core/notice_feed.gd` | `PLYR` | slot | per-slot surfacing queues, notice boards, and journal log (bounded since the walked valley's soak: newest 64 toasts, 32 notices a board, 48 waiting items a place, 200 journal lines) |
| `game/core/save_game.gd` | `ENVELOPE` | - | unified RLMSAVE format-3 TLV envelope and format-2 Chronicle bridge |
| `game/people/notables/notables_v2_sim.gd` | `NOTB` | mixed | shared notables ambitions/succession/elections sim (255) |
| `game/people/notables/political_actions.gd` | `NOTB` | mixed | shared notables sim (255) + per-slot political ledgers |
| `game/travel/m8_economy_siege.gd` | `ECON` | mixed | shared fortifications/markets/embargoes (255) + per-slot banking/bounties |
| `game/travel/m8_session.gd` | `ENVELOPE` | - | composite: `TRVL`, `ECON`, `WARB`, `RSCH` |
| `game/travel/region_schedules.gd` | `RSCH` | world | sparse `actor_override` and `last_tick` only |
| `game/travel/travel_sim.gd` | `TRVL` | mixed | shared world travel state + per-slot mounts/ferries/encounters |
| `game/travel/warband_battle.gd` | `WARB` | world | active warband battle state |
| `game/crime/cc_session.gd` | `ENVELOPE` | - | composite: `CRIM` (`TrialSim`, `DisguiseSim`, `UnderworldSim`) + `LDGR` (`SimpleCraftSim`) |
| `game/crime/simple_craft_sim.gd` | `LDGR` | slot | per-slot craft sessions and finished item ledger records |
| `game/progression/progression_world.gd` | `PROG` | mixed | per-slot skills/companions/deeds/reputation + shared council votes (255). B2 cloud X (docs/cloud/x/companions.md): a `CompanionParty` member may carry `gear` `{item_id, base_id, name, family, archetype}` (the player's weapon a companion carries; the band member's kit in `valley_warband` matches it) and `last_camp_day` (the once-a-night camp nudge), both optional and validated on load. Audit 1 item 7 (`docs/cloud/x/companions.md`): a slot may carry `earned` `{companion_id: how}` (terms earned by a deed or a talk), written only once something is earned and validated on load. Cloud X friends (`docs/cloud/x/companions.md`): a slot may carry `heart` {wish, wish_from, wish_last, wish_by, asked, saw, met} and a member `stay` {key, until, wage, told, days} and `grudge` {n, stage, day, how, due, talked} (short text and whole numbers, optional, validated by `_clean_note`); residents asked along are `extra_catalog` rows `res_<key>#<n>`. Loyalty felt (`docs/cloud/x/LIFE_GAPS.md` plan 1): a member, or one sent away, may carry `deeds_today` `{day: int, kinds: [deed.Kind]}` (the kinds of deed whose approval they have counted that game day), optional and validated on load; the roster's copy of `loyalty_perk` is still written, but its words and numbers are read from the catalogue |
| `game/scenes/valley/valley_map.gd` | `TRVL` | mixed | 2x2 km Living Valley topology, caravans, and biome seed state |
| `game/scenes/valley/valley_session.gd` | `ENVELOPE` | - | composite Living Valley single-file Format-3 `.rlmsav` (`CHRN`, `PLYR`, `QDIR`, `TRVL`, `ECON`, `LDGR`, `PROG`, `CRIM`, `NOTB`, `VOXD`, `RSCH`, `KEYF`, `BUBL`, `GATH`, `LAIR`). `TRVL` "home_land_seed": the seed of Belorgard's ground, decided when the journey begins (1; its own seed when the country is on) and only read afterwards; a save without it stands on the ground of its own world_seed. `TRVL` "country_rev" (RegionSwitch): which country lies round the valley, decided when the journey begins and kept for life (-1 none, 0 the near country of the game of 24 December 2026, planned and searched by the rules of then for good, 1 the wide one, 2 the near one with twelve dungeon mouths); a save without it was played in the old valley and stays there, unless it carries a `region_lay` record. `TRVL` "rooms_rev" (RoomsSwitch): which rooms its houses have and which Flagon its first evening is in, decided when the journey begins and kept for life (0 as every build to 25 December 2026 had them, 1 the taproom of 29 December and the evening in the town's own hall, 2 with the landing and four rooms over it); a save without it is 0; a save with 1 goes on with 2 from its first opening (`RoomsSwitch.of_save`), and its hero or his laid-down things from the loft of before are set on the landing (`ValleyWorld.settled`). `TRVL` "home_land": the land that ground wears in the world's climate ("" the temperate meadow; HomeLand), decided when the journey begins; a save without it keeps the meadow. `TRVL` `pack_peoples` {gen, order, packs, peoples, lands, enabled}: the table of culture numbers of a journey that mods' peoples or lands are in, with what the Chronicle read of them (`CultureRegistry.record`), read before the Chronicle is loaded so that the journey opens with the mod off or changed; written only for such a journey, and a save without it gets the game's own table. "site_plans_rev" (SiteKept): by which published planner the dungeons of a save without kept plans were laid (1 = 21 December 2026, 2 = 23 December); written only when it is 1, and where it is missing `home_land_seed` tells the two apart. `TRVL` carries `own_rules`, the rows the player changed in New Journey; the world's own rules come from `preset_name` (`JourneyKnobs.world_rules`). A save without `own_rules` plays on by the rules it had and is not given the field. `TRVL` `pack_preset` {pack, doc}: a mod's world preset with all it inherits, written only for a journey begun in one; with the mod off the rules are read from it (`PackPresets.keep`); a save without it loads as before. `TRVL` `packs_played` {mod id: {name, brings: [kind ids]}}: every mod the journey was saved with, so that opening it without one says which mod is off and what went with it (`PackRoll`; words and kinds in `data/packs/registries.json` `brings`); written only when there is one, never taken out again, and a save without it loads as before. Its `journey` may carry `defeats` = [{slot, outcome, victor, coin_taken, hours, wound}] (ValleyDefeat, cloud T config; read back by `reapply_wounds`; journeys without it load as before; outcome `died` is an Ironman parent's death, after which the slot's rows carry no wound) and `captive` = {slot: {since, until, ransom, tries, tried_day}} while the outlaws hold him (ValleyCaptive, cloud X; Chronicle ticks and coin; absent: a free man). TRVL trip rows: `game/scenes/valley/valley_road_travel.gd`, w travel (docs/cloud/w/reach/travel.md): no adapter of its own. Each trip row of `ValleySession.travel_history_by_slot` (TRVL, per slot) gains `mode` (`road` / `ferry`), `fare_cp` and `encounter_outcome` (`none`, `met`, or the choice made: `paid_toll`, `won`, `fled`, `escaped`, `escorted`, `plundered`, `repelled`, `passed`, `paid_fines`, `refused`, `rode_with_watch`, `listened`, `helped`, `picked`); the counting house rides in the hub M8 `ECON` bank state; a road party still standing when the game is saved is not restored `TRVL` "journey" may carry `heir_wait` {slot, told {name, how, days, coin, deeds}} (lane N heirs, ValleyJourneysEnd): an Ironman hero is dead and nobody has the road yet; the card asks again after a load, and the key goes with the answer; absent otherwise `ECON` "market.board_bp" (cloud W): what the town's board asks per good, under the prices beside it (ValleySurfaces.settle_prices); a save without it asks the Chronicle at the first settling. |
| `game/scenes/valley/valley_extended_save.gd` | `ENVELOPE` | - | Wave 6–10 extended Format-3 adapters (`VOXD` M13+gather voxels, `RSCH` Post-M14+core pillars+all 66/66 M12 sims across `InstitutionalRealmHub`/`RealmEnterpriseHub`/`RealmCivicMartialHub`/`RealmArtisansHub`/`RealmAgrarianHub`/`RealmCourtSpectacleHub`, `KEYF` EpochScrubber, `BUBL/STLH` stealth+heist, `GATH` full gather, `LAIR` lairs, `PLYR` hardship+prefs mirror) |
| `game/world/institutions/institutional_realm_hub.gd` | `RSCH` | world | lazy facade over 12 flagship Tier-2 M12 institutional simulations (`to_dict`/`from_dict` with transactional rollback inside `ValleyExtendedSave` `RSCH`) |
| `game/world/enterprise/realm_enterprise_hub.gd` | `RSCH` | world | lazy facade over 12 flagship Tier-2 M12 frontier/estate/craft/trade/mercenary simulations (`to_dict`/`from_dict` with transactional rollback inside `ValleyExtendedSave` `RSCH`) |
| `game/world/civic_martial/realm_civic_martial_hub.gd` | `RSCH` | world | lazy facade over 12 flagship Tier-2 M12 martial/civic/frontier simulations (`to_dict`/`from_dict` with transactional rollback inside `ValleyExtendedSave` `RSCH`) |
| `game/world/artisans/realm_artisans_hub.gd` | `RSCH` | world | lazy facade over 12 flagship Tier-2 M12 guild & artisan craft simulations (`to_dict`/`from_dict` with transactional rollback inside `ValleyExtendedSave` `RSCH`) |
| `game/world/agrarian/realm_agrarian_hub.gd` | `RSCH` | world | lazy facade over 9 Tier-2 M12 rural estate, harvest & agricultural works simulations (`to_dict`/`from_dict` with transactional rollback inside `ValleyExtendedSave` `RSCH`) |
| `game/world/court_spectacle/realm_court_spectacle_hub.gd` | `RSCH` | world | lazy facade over the final 9 Tier-2 M12 court luxury, sanctuary, fauna & civic spectacle simulations (`to_dict`/`from_dict` with transactional rollback inside `ValleyExtendedSave` `RSCH`) |
| `game/scenes/valley/valley_economy_save.gd` | `ENVELOPE` | - | WS7 valley adapters: `LDGR` (per-slot item ledger), `PROG` (progression), `TRVL` (player position, facing, loadout; road, wilderness, station and caravan state). The per-slot player record is schema 2 (`PLAYER_SCHEMA_VERSION`): `pos_mm` is a world position, `frame` says whether that is the valley of hamlet `hamlet_idx` or the paged country's one frame, and the dungeon stands at x = 8192; a schema 1 record (dungeon at x = 1400) is migrated when read (`migrate_player_slot`, docs/slice/b1/SAFETY.md). Optional `mouth` (region on, in a dungeon slot entered by a dungeon site's mouth): `{id, pos_mm, yaw_mrad, place, slot}`, the way out of that dungeon (`SettlementEntrances.to_save` / `from_save`, docs/slice/b1/ENTRANCES.md); records without it load as before. Optional `vitals` `{hp_c, stamina_c, down}` (hundredths; `down`: saved lying beaten, wakes as after a fall at 40 % health); a record without it wakes him whole. Shared, optional `clock` `{day, sky_c, ahead_c}` (the sky's day; hundredths of a minute): the sky's time of day and how far it has run past the Chronicle's last whole step (`LivingClock.minutes_to_save` / `restore_minutes`); a save without it stands at the Chronicle's minute |
| `game/people/creator/creator_rules.gd` | `TRVL` | mixed | character creator chunk (`realm-creator/1`: name, appearance, lifepath, discipline, derived, digest) inside the shared section's `journey` (`creator`, `creator_slot`, per-slot `creator_slots`); docs/slice/creator/SCHEMA.md section 5 |
| `game/scenes/valley/valley_people_save.gd` | `ENVELOPE` | - | WS5b valley adapters (shared section 255, typed canonical JSON, no `var_to_bytes`): `CRIM` (Belorgard's PersonStore, dialogue memories, barks, deed log; Crime page `CcSession`; since the walked valley's soak the deed log keeps its newest 32 records, each with its `seq`, the store's journal its newest 64-127 entries, and events nobody remembers are forgotten after 60 days, `PersonStore.forget_events`; `silenced`: "person:event" -> 0 for a witness paid to keep quiet, or the tick a frightened one speaks again, dropped when the fear ends or the event is forgotten; a save without it loads with nobody silenced; `lives`: TownLives, the births, deaths and heirs of the walked people (docs/cloud/x/lives.md): the last day lived, birth days, who holds each post now, posts empty until when, burials, graves, children, what was told, said and attended per slot, bounded lists, and `away` {resident key: {slot, cid, since, minds}}, whoever walks with a player (`ValleyFriends`; optional); a save without it begins the town's lives on the day it loads), `NOTB` (notice board proclamations + M5 `SituationDensityDirector`; cloud MQ: `town_work` = {day, town_id, seen, rows} the town's own work as it was drawn, and `asked_state` = "slot:errand id" -> {taken, step, way, done, told} a resident's errand; a save without them draws the town's work anew; an `ends_state` of a save from 2026-12-23 is passed over: its people are the pleas now), `ECON` (Council `M8Session`) |
| `game/scenes/valley/valley_deed_consequences.gd` | `none:derived` | - | read-only Chronicle settlement/situation snapshot helper (`snapshot`) for deed-consequence tracking |
| `game/world/realm/realm_law_book.gd` | `NOTB` | mixed | section 255 `realm_laws`: the laws last cried in the town (realm, the town he stood in, ruler, tags, names) and the last change of them as the people tell it (`change`: tick, town, realm, ruler, rows; absent in an older save: nobody talks of one); per-slot `to_dict`/`from_dict`: licence to cast, hunter's leave, last alms, the night's curfew (`cloud-u-laws`). A save without it loads: the laws are read off the Chronicle and nothing is cried |
| `game/world/realm/realm_collectors.gd` | `NOTB` | mixed | section 255 collector schedule & per-slot `to_dict`/`from_dict` tithe/toll visit log (`cloud-m-all`) |
| `game/scenes/valley/we/horse_book.gd` | `TRVL` | mixed | cloud WE: a slot's dealings in horses, written inside `valley_mounts` as `goods` (no section of its own; the row below says what) |
| `game/scenes/valley/dg/earth_ways_save.gd` | `TRVL` | mixed | lane DG ways adapter `earth_ways` (typed canonical JSON, whole numbers, no `var_to_bytes`): shared, the lock-up's broken floor (found, when, laid in stone), the sap of one siege (its since tick, a bit for each run of stakes down, the day of the raid), the unburied man (lying or buried, by whom, when, kin told), the mounds (whole, open, mended; what was taken), the buried chest (taken), the mouths by which river water comes into ditches; per slot, the draws' counter, the spoon kept, the pick taken, an escape not yet found out (tick, minutes owed, the round), the curse of tongues (days left, the deed), the paper read, his own caches (cell, coin, goods, since when; `room` 1 when it lies in a cellar, `fish` how much of the food was fresh catch); shared too, the forgotten cellar (laid, opened, searched). Shared too, `places`: by place id the ground of an old place he has dug (begun, bare, taken, empty, mended; by which slot, the day, the cell, the deed, the thing's item id, the coin), absent while nothing was dug and in every save before it. The holes are `valley_earth`'s (ECON). A save without the section loads as a journey where nothing of this has happened |
| `game/scenes/valley/valley_mount_save.gd` | `TRVL` | mixed | prod-mount valley adapter `valley_mounts` (typed canonical JSON, no `var_to_bytes`): per slot the horses owned, each one's state (`stabled` / `at_large` / `ridden`), position (whole cm) and facing (mrad), stamina (tenths), and since lane N an optional `keep` {belly, shoes, owed, day, fed, told, nag} (whole numbers; cloud W: `fetch` {due, cp, paid, to, at} while somebody is out for her and `fee`, the copper owed for it, both only then; a save without it opens with her fed and shod that day); live capture `ValleyMounts.capture_slot`, applied after the world is ready. Cloud WE: optional `goods` (`HorseBook`, `game/scenes/valley/we/horse_book.gd`; absent when there is nothing to tell, so older saves open unchanged): another's horses and how they stand (home / taken / sold, the deed event, tick, known, named), which of his wear saddlebags (what is in them is the `LDGR` container `horse.<id>`), his own when she is taken (where from, where kept, told, vouched, found), the last sign, the last theft, the horse he means |
| `game/combat/warband/war_band_save.gd` | `TRVL` | mixed | P5 war band adapter `valley_warband` (typed canonical JSON, no `var_to_bytes`): per slot `WarBand.slot_to_dict`: the members (companions and hired retainers, health in tenths, kit), the order in force, the HOLD point (whole cm) and facing (mrad), battle morale (milli), how often a member went down since the morning (`falls`, `fall_day`; optional, cloud X), wages (each retainer's `wage_cp`, `owed_cp`, `unpaid_days`; the slot's `wage_day`, `wages_paid`, `deserted`, and `paid_ahead_cp`, wages paid ahead at the muster and taken at the dawns before the purse; older saves load with nothing owed and nothing paid ahead); sellsword contracts (members with source `sellsword` and their company; the slot's `contract` {company, swords, days, start/end day, advance, wage} and `merc` per company {refuse_until, debt_cp, contracts, breaches}, `SellswordContract`); the march with the realm's host (`march_army`, given back to `ValleyBattle` after a load); the men waiting at the muster's rail (`offers` {retainer kind: name}, S12, written once the slot has hired; an older save draws them); bodies are not saved, `ValleyWarBand` puts them back around the leader |
| `game/scenes/valley/valley_siege.gd` | `TRVL` | mixed | Walked-town siege subsystem `valley_siege` (`ValleySiege.State`, typed JSON, no `var_to_bytes`): shared, the Chronicle siege the walked town is under (settlement, besieging host and realm, start tick, breaches, relief days, whose host sacked it and the last Chronicle event looked at (both optional), the day's assault, the camp's side, grain smuggled in, engines' works, the day of a coming sally), sieges the player rode away from that still go on (`away`), and the closed sieges (outcome, breaches, the shortage left behind, the side: what the town shows for 20 days); per slot, the player's answers (truce until tick, the day's sneak, sneaks through/caught, assaults and the side taken, bargains, `lines` (the minute he first had this siege's card; absent before, then the siege is no matter in his journal: `WordGiven`), and `turns`: the storms of a town he has ties to that its watch still wants him for (deed event, town, the realm wronged, the host; at most 8; absent when there are none and in older saves: `SiegeTurncoat`)). The camp props and the shut market are re-derived from it and the Chronicle, never saved |
| `game/scenes/valley/n/valley_needs_save.gd` | `TRVL` | mixed | lane N needs adapter `valley_needs` (typed canonical JSON, no `var_to_bytes`): the shared section carries `{schema_version}` and, once a `player.needs = full` journey planned it, `outbreak` (Belorgard's fever, `NeedsOutbreak.to_dict`); per slot nothing (the player's hunger, thirst, fatigue, warmth and diseases are `FullNeedsDiseaseSim` state inside `valley_state.livelihoods_json`); live capture `ValleyNeeds.capture_shared`, applied after the world is ready |
| `game/scenes/valley/n/needs_outbreak.gd` | `TRVL` | mixed | lane N needs: Belorgard's fever (`phase`, `start_day`, `end_day`, `sick` key -> day well, `recovered`, `caught_by`), validated by `NeedsOutbreak.validate`, saved inside `valley_needs`' shared section |
| `game/scenes/valley/dg/valley_works_save.gd` | `TRVL` | mixed | lane DG build adapter `valley_works` (typed canonical JSON, no `var_to_bytes`): per slot what the player built piece by piece: `next_id` and `pieces`, each a `WorksRules` record of whole numbers and short names (`id`, `kind`, `form`, `mat`, `x`/`y`/`z` in quarter metres, `rot` quarter turns, `foot`, `step`, `tick`, `place` the settlement whose valley holds it), and only while a house burns `alight`, the numbers of the pieces on fire (at most 6), lit again after the load; live capture `ValleyWorks.capture_slot`, applied after the world is ready. Which pieces make a house is judged from what stands, never saved. A save from before has no such section and loads with nothing built |
| `game/scenes/valley/dg/valley_hamlet_save.gd` | `TRVL` | mixed | lane DG hamlet valley adapter `valley_hamlet` (whole numbers only): per slot the hearth's spot in the valley, the town whose valley it is, how far the Chronicle's news of the place has been told, the tick the ground rent was last taken, names thought over; a raid of the place still to be met (its number, tick and who; 0 none, absent in older saves); the place itself (name, people, store, realm) is the Chronicle's (`SETL`, `PLCE`); a save without it loads as a slot without a place |
| `game/scenes/valley/n/valley_share_save.gd` | `TRVL` | mixed | lane N share adapter `valley_share` (typed canonical JSON, whole numbers and strings, no `var_to_bytes`): per slot the loads it has on the carts (at most one on Tessa's cart, one on the Chronicle's caravan and one, `upland`, coming down from Halungard on Tessa's): cart, party and town ids as strings (larger than a JSON number holds), stage, goods, what was taken and sold, sum, paid, cost, leaving and coming home (minutes), guarded, lateness and why; and what Tessa still has to tell. Since the wishes (30 December) also one load on the cart of a town of the country (`village`), with the town it left in `from`, an id as a string; older saves have none. A slot with nothing on the road writes nothing; older saves have nothing. The walk beside a cart is not saved (it is the road's moment); live capture `ValleyShare.capture_slot`, applied by `ValleyShare.build` |
| `game/scenes/valley/n/valley_waking_save.gd` | `TRVL` | mixed | lane N waking adapter `valley_waking` (typed canonical JSON, whole numbers and strings, no `var_to_bytes`): shared, `road_day`, the day the sky's clock counts (the road's people and the market day are drawn by it; an older save has none and counts from 0 as before); per slot the night the journey began in, the last night a party broke, and, while one stands over him or the rest of the night is still to be slept, `over`: the stage (woken, fight, after), who (road party or band id as a string, kind, name, where from and to, number, distance), whether they found him, the minutes woken, slept and due, and the health still to be mended. Validated on load (`ValleyWakingSave.validate`); an older save has nothing, and its first night after the load is a quiet one. The fighters themselves are `WildEncounterLog`'s; live capture `ValleyWaking.capture_slot`, applied by `ValleyWaking.build` |
| `game/scenes/valley/n/valley_homestead_save.gd` | `TRVL` | mixed | lane N home valley adapter `valley_homestead` (typed canonical JSON, no `var_to_bytes`): per slot the plot owned (site index), the plan chosen, the stone/timber/iron stacked on site and not yet built in, the stage the builders are paid for and their days on it, the shop kind, and `places` (only when he moved something: the bed, chest, workbench or shelves set in their second place in the house); live capture `ValleyHomestead.capture_slot`, applied after the world is ready. The homestead (stage, furnishings) and the shop (price, counter, till, ledger) are `HomesteadBusinessSim` inside TRVL `livelihoods_json` |
| `game/scenes/valley/we/valley_sickness.gd` | `TRVL` | mixed | cloud WE sickness adapter `valley_sickness` (optional; a save without it opens): shared `{schema_version, told}`, `told` = settlement id -> the day the player was told of the plague there. Who is sick on a day is not saved: a pure function of seed, town and day while the Chronicle's own plague lasts (`ValleySickness.sick_today`). The hero's hours wet and chilled through are the optional `chill_h` (0 to 12, absent = 0) of `FullNeedsDiseaseSim`'s slot in `valley_state.livelihoods_json` |
| `game/world/earth/earth_ledger.gd` | `ECON` | mixed | lane DG: the changed cells themselves, written and read only through `valley_earth_save.gd` (next row) |
| `game/scenes/valley/dg/valley_earth_save.gd` | `ECON` | mixed | lane DG digging, adapter `valley_earth` (typed canonical JSON, no `var_to_bytes`): the shared section is `EarthLedger.to_dict()` {format, plots [[x, z, runs]]}, only the 0.25 m cells hands have changed, by 8 m plot, as base64 of runs (skip, length * 32 + material; ten thousand ragged cells are about 7 KB), empty while nobody has dug; per slot the digger's clods, the cells towards his next measure of a good and the minutes he still owes the clock. A torn or unknown record is refused whole. Saves without it load with whole ground. Live capture `ValleyEarth.capture_shared` / `capture_slot`, applied in `ValleyEarth.build` behind the loading card |
| `game/scenes/valley/n/valley_land_save.gd` | `ECON` | mixed | lane N land adapter `valley_land` (typed canonical JSON, whole numbers, no `var_to_bytes`): shared section the day last counted, the race's, the quarry face's and the wood's stocks, the market's glut and the board's own multipliers (bp) per good (every market good since cloud W's audit-1 trade repair; the glut is the town's the player stands in, `glut_sid`, and other towns' gluts wait in `glut_away` {sid: {good: bp}}, written only once the player has traded in another town, so older saves keep their shape; since cloud W's AUDIT_2 luxury bound a glut may be negative: a dearth left by the player's buying, same field, no shape change); per slot the strip's lease (last day; a right, not a thing carried), hens, goats, the day last fed, eggs and milk waiting, counts and sales, `bunches` {good: n} (a crop short of a measure, kept for the next harvest; absent in older saves); since cloud W's one inventory the rod, pick and bow are ItemLedger items (`kit.fishing_rod`, `kit.quarry_pick`, `kit.hunting_bow`) and the creel is the ledger's Meat & Fish stacks with `fresh_tick` (`fresh`/`salted`, src `n_land`), both saved in `LDGR`; an older save's `tools` {rod, pick, bow} here and fish in the livelihoods' `fish_creel` move into the ledger once on load (`tools` is written again only while a tool waits for a ledger); the strip's crop stays in the livelihoods (`ECON`); live capture `ValleyLand.capture_slot` / `capture_shared`, applied after the world is ready; once a neighbour has asked for something, the slot's order, the wishes gone by and the thanks still to come (`ValleyOrders`; absent before, so an older save opens unchanged; a wish of a country town, and its thanks, carry that town's settlement id `sid` and the asker's name `who`, absent at home); once he has hired somebody, `hands` (`ValleyHands`): the hands' own day count, the danger about the fields, the crop last sown (and `usual`, the one a promised crop stands in for; absent otherwise), the goods put by in the shed, who left him and for how many days, who was spoken for, and each hand's key, job, wage and whole-number counters (a zero is not written; absent before, so an older save opens unchanged; the hands' persons are in the people's store, `CRIM`); the millpond's stock beside the others (a save without it finds it full) and the slot's biggest fish `best_g`, absent before; the beasts killed and the day each is made good (shared `culled` {id: day}, at most 160) and dressed meat short of a measure (`scraps`), absent before; once Halungard has asked for the slot, `upland` (`ValleyUpland`): whether the pines are his, their own day count, the wood standing, the stack, the till and the village's purse, his orders, the lord last seen (an id as a string), siege, dearth and seal, how well he is known and when he was last there, a wish and who asks it, word on the road ([day, text]) and the last that came, the reeve and four names, and the hand: key, name, age, eight traits, wage and ValleyHands' counters (a zero is not written). Absent before, so an older save opens unchanged. What he does in Halungard itself is not saved until he is home (the village keeps no save); once he has hired somebody, `hands` (`ValleyHands`): the hands' own day count, the danger about the fields, the crop last sown, the goods put by in the shed, who left him and for how many days, who was spoken for, and each hand's key, job, wage and whole-number counters (a zero is not written; absent before, so an older save opens unchanged; the hands' persons are in the people's store, `CRIM`); the millpond's stock beside the others (a save without it finds it full) and the slot's biggest fish `best_g`, absent before; the beasts killed and the day each is made good (shared `culled` {id: day}, at most 160) and dressed meat short of a measure (`scraps`), absent before Since 30 December a slot may have `pines`: his wood by a town of the country (`CountryPines`), the same record as `upland` with the town's id as a string in `sid`; written only once he has bought one Lane N, the pen by his own house (`HomePen`): per slot `home_pen` {hens, goats, fed_day, eggs, milk, warn, at [x, z in mm]}, absent until he has put it up, so an older save opens without one |
| `game/scenes/inn/inn_evening.gd` | `BUBL/ACTR` | world | InnEvening quick-save bubble state adapter (`AutosaveManager` -> `BUBL`) |
| `game/combat/m9_armour_materials.gd` | `BUBL/ACTR` | world | M9 material-derived armour wear, denting & conductivity state |
| `game/combat/m9_directional_combat.gd` | `BUBL/ACTR` | world | M9 4-way directional combat guard/poise/stamina state |
| `game/combat/systems/*` | `none:derived` | - | b-combat-sys tick state and reaction memory: snapshots feed tests and `CombatSys.digest()`, never a save (a fight does not survive Continue) |
| `game/magic/m9_alchemy_forge.gd` | `LDGR` | slot | M9 alchemy & exotic forge session/item state |
| `game/magic/m9_caster_law_morph.gd` | `BUBL/MATR` | world | M9 regional magic law, NPC caster policy & deed morphology state; per slot also `marks` (cloud SK `BodyMarks`): for each mark on the body `off` (deeds that have worn off, been washed off or were over the day's measure), `t` (tick of the last), `day` and `n` (counted that day); ints; absent in an older save: nothing has worn off, so its counted deeds show |
| `game/magic/m9_spell_composer.gd` | `BUBL/MATR` | world | M9 systemic spell runes, wards & MatterSim arena state. Cloud SK magic: the walked valley's spell bridge (`ValleyM9SpellBridge.export_state_dict`, beside its runes and wards) carries `ice`, only while there is any (absent: open water): per patch a spell laid on open water (`RiverIce.pack`) its caster's slot, `left_ms` and the square metres it covers, as whole numbers; its height is the water's when it is laid again; and `traces`, only while there are any (absent: nothing left lying): what spells left in the country (`SpellTraces`), per row `kind` (`scorch`, `ford`, `beacon`), the caster's slot, its Chronicle tick, its place in centimetres and its own numbers |
| `game/magic/m9_world_state.gd` | `BUBL/MATR` | world | M9 composite magic/combat world coordinator (`BUBL/MATR`) |
| `game/dialogue/talk_menu.gd` | `PLYR` | slot | PEOPLE, the talk's menu (subsystem `talk_menu`, schema 1): `names` he knows, what he has `asked` and was `said`, `kept` rows, `turn` and `log` of each talk, `tries` at talking somebody round (TalkStakes), `stood`, `lately`, `sets`, `seq`, `today`. A save without it has asked nobody anything; a talk itself is never saved |
| `game/dialogue/talk_scenes.gd` | `PLYR` | slot | PEOPLE, talks a story owns (subsystem `talk_scenes`, schema 1): `scenes`: per scene the node it stands at, whether it is over, the rows `used` and `seen`; `keep`: rows that stay with a person until their task is settled. A save without it has begun no scene; a scene whose file or owner is gone does not run |
| `game/quests/ways/ways_book.gd` | `PLYR` | slot | cloud SK, the three first lessons (subsystem `ways`, schema 1): per way (`magic`, `bow`, `hand`) the minute each fact became so (`told`, `taken`, `did`, `done`, `lent`) and, where the thing to be done has a place, that place in centimetres (`x_cm`, `z_cm`). A slot that has heard of none writes nothing; a save without it has begun none of them |
| `game/magic/spell_craft.gd` | `PLYR` | slot | cloud SK magic (subsystem `spell_craft`): per slot the schools and shapes learned, the day rot was last used, the casting licence's end tick, how many spells were cast, whether the town has warned him once (absent: not warned); `owed` and `favour_day`: lessons a tutor owes him for a favour and the day of the last one (absent: none);  `laid`: the first staff has laid the known spells on the quick keys (absent: not yet); `pouch`: how many written spells of each school his reagents still feed (absent: none); `now`: Will left, the hush on it, a standing mantle, a burn and a chill's limp (absent: Will whole, nothing on him); `seals`, `bound`: [{seal, school}] and `blade_day`: the spells bound to his blades that keep Will back, how many he ever laid, the day the town last answered for one drawn (absent: none; at most `binding.max_held`); `marks`: what the places of magic left on him (`PlaceMagic`): debt, bowl {day, at}, witch {day, jar} (whole numbers and ids; absent: none); a save without it knows only the start (`data/magic/walked.json`); ids the data no longer has are dropped |
| `game/livelihoods/family_heir_pets.gd` | `PROG` | mixed | M11 courtship, family, playable heir succession, pets & tavern state. A `lineage_history` row carries `spouse_id` (cloud X: the heir's other parent, not to be courted; optional, an older save is judged by the Person's own `spouse`). Lane N repair (docs/cloud/n/reach/fix_barrel_dog.md): a pet may carry `fed_day` (the valley day its loyalty last grew from a meal) and a performance `night` (the performing night it paid, once a night), both inside the saved `pets` / `performances` and optional on load. A performance or a round of `gambling_ledger` in a country town carries `town` (its settlement id; absent at home), so that a song is stale and a table shut only there (lane N by role). The spouse's record (weave, cloud X) carries `home_moved_day` (the day the family last moved into a house of their own), `home_told` (the home lot last told, so a move is told once) and `home_shut` (the bought house a repossession shut on them, until it opens again), optional on load. Lane N tavern (docs/cloud/n/reach/tavern.md): a gambling round may carry `sleight` ("unseen" / "caught") and `call` "cards", a performance `subject`; older saves have none and read as straight play and no song Lane N household (docs/cloud/n/reach/household.md), all optional, an older save opens without them: `spouse` may carry `guests` (keys of who came to the wedding), `treat`, `wed_min`, `told` (who has spoken of it), `talk_day`, `supper_day`, `ill` `{since, days, care, kind, sat, healer}`, `ill_last`; a child `sex`, `bond` (0 to 100), `play_day`, `supper_day`, `vigil_day`; a suitor `late` `{day, key, sid, name, why, wed_day, told, stood}`: the husband or wife who has died. Where the family's people are is reckoned from these, never saved. Lane N heirs (docs/cloud/n/reach/heirs.md), optional: a child `passed` `{cp, day}` (passed over for the road: the share asked for, gone when it is paid or the road is handed on again); a pet `at` [x, z in mm], where it was told to stay, gone when it follows; an older save's staying pet sits beside the hero as before |
| `game/livelihoods/farming_fishing.gd` | `GATH` | mixed | M11 seasonal crop plots, soil fertility & biome fishing ledgers |
| `game/livelihoods/full_needs_disease.gd` | `PLYR` | slot | M11 per-slot `player.needs = full` vitals, buffs & disease state; a meal's row in `cooked_buffs` may carry its `slot` (one meal at a time, optional) and acts at every needs setting |
| `game/livelihoods/homestead_business.gd` | `ECON` | mixed | M11 homestead plans, furnishings & Chronicle-driven player businesses |
| `game/livelihoods/livelihoods_session.gd` | `ECON` | mixed | M11 composite livelihoods & home coordinator (`GameSession` `ECON` chunk) |
| `game/depth/enchanting_crafts.gd` | `LDGR` | slot | M13 enchanting runes, 6 reserved crafts & NPC commissions ledger; the pieces ordered from the town's smith are commissions too (`master_id` orin_forge, `craft` smithing, `spec` {recipe, quality}, `due_cp`, `cost_cp`, `settlement_id`; StationCraft `station_order` / `station_collect`) |
| `game/depth/lord_election_modding.gd` | `NOTB` | mixed | M13 lord play holdings/edicts, signed elections, free voxel lots & mod DAG state |
| `game/depth/m13_session.gd` | `ENVELOPE` | - | M13 composite depth coordinator (`TRVL`, `LDGR`, `NOTB`, `VOXD`, `PLYR`) |
| `game/depth/mounted_combat.gd` | `TRVL` | mixed | M13 mount barding, saddlebags, lance poise & directional horseback combat state |
| `game/depth/sailing_naval.gd` | `TRVL` | mixed | M13 longship/cog hulls, wind physics, crew stations & naval combat state |
| `game/surfaces/needs_sim.gd` | `PLYR` | slot | per-slot `wet_cold` wetness, cold, and chill bark state; cloud WE: `heat` (0..100, optional: a save without it opens with 0; schema unchanged) |
| `game/surfaces/swim_controller.gd` | `PLYR` | slot | per-slot breath, submerged depth, and swim state |
| `game/surfaces/valley_surfaces.gd` | `ENVELOPE` | - | composite valley surface state (`PLYR` coin/rent/journal/pins/fines + `ECON` local prices); outlying markets and inns (`load_places`; a market's optional `day` is when it was last refilled, its optional `settlement` the town it belongs to, as a string) |
| `game/world/dungeons/dungeon_grammar.gd` | `none:plan-cache` | - | §15.4 deterministic dungeon plan cache |
| `game/world/dungeons/mission_graph.gd` | `none:plan-cache` | - | §15.4 deterministic M5 MissionGraph plan cache |
| `game/world/dungeons/dungeon_mechanics.gd` | `DUNG` | mixed | shared dungeon mechanism states (255) + per-slot keyrings/discoveries |
| `game/world/dungeons/dungeon_barrow_save.gd` | `DUNG` | mixed | WS8b valley adapter "barrow": the Hollowbone Barrow's occupant faction (255: alive/dead, hp, coarse cell, facing, loot taken, skeleton rise; lair silk/straw/ash cells) + per-slot kills and hoards taken; staged until ValleyWorld mounts the barrow. WS8c (schema 2; 1 still loads): + per lair its flame cells, fuel cells alight, whole-degree temperatures of non-ambient cells and the spell's focus; + per occupant its awareness (awake, quarry slot, hurt-by slot, AI state, aggro x1000, last sight in whole cells) and, only while there are any, `spells` (cloud SK magic: who laid them, each status with its ms left, ms to its next beat and thousandths of armour gone; absent: none); a load whose save has no barrow resets it to the fresh faction. Schema 4 (12-22, the halls widened; 1 to 3 still load): an older save keeps who lives, their health and their loot, and puts them at their places in the new halls; a player saved where a level has no floor now stands at its entrance (`ValleyWorld.dungeon_stand_ok`) |
| `game/world/region/region_lay.gd` | `TRVL` | mixed | GameSession subsystem "region_lay" (schema 1), 255: by "world seed:focus settlement", the settlement rows and town facts the country was first laid from, as JSON text with every digit (about 11 KB); ids as strings. From 25 December 2026 also "places" and "nests": the country's wild places and dens as they were first found, so that a later rule moves none of them; a record without them gets them at the next opening, by the rule of its `country_rev`. `TRVL` "country_shape" (valley_state): the RegionDesign.VERSION the save was made on (missing: 6); where a later shape has moved the ground, the hero, his horse and his heaps are set on it as it is now (ValleyWorld.settled). "grown": that a journey of `country_rev` 0 was given the places on ground of their own, and how many. Also the plan itself (`plan`, base64 of the shelf's bytes with their own sum, about 200 KB), so that a journey keeps its roads, river, hamlets and sites whatever the planner learns; not whole or absent: planned from the rows, by the rule of its `country_rev`. "valley": in a journey of `country_rev` 0 or -1, the ids of the places inside the valley that stay without a body, because somebody was there before places had bodies. Absent in older saves: the next build writes it |
| `game/world/dungeons/site/site_dungeon_save.gd` | `DUNG` | mixed | cloud K site dungeons, GameSession subsystem "site_dungeons" beside "barrow" (schema 1): 255 `plans` {site id: {rev, plan}}: the plan of every site with a record, packed (SiteKept; a record without one is as old as its save says, TRVL `site_plans_rev`, and gets that build's planner; a plan whose kind came with a mod that is off now is kept in the save with `away` true and today's plan is laid in its place; whoever was down there stands at the entrance); 255 keyed by site id: locks opened, secret doors opened, traps sprung, reward rooms emptied, packs slain (`level/room/species`), shortcut opened, boss slain, cleared; per slot keyed by site id: keys taken, secrets found, rewards taken, packs slain, levels visited, errand stage (`""`/`open`/`done`). Sorted sets, whole numbers and strings only; a bad section is refused without touching the state. Registered only when the region is on (docs/slice/site-dungeons/WIRING.md 1); with it off nothing is written. Cloud DB bosses: optional sets written only when non-empty (older saves byte-equal): 255 `boss_end` per site (how its boss was settled other than by the sword: an ending id, `sealed@<day>`, `starved`); per slot `boss_known` per site (where that player learnt its weakness: `rumour`, `record`, `survivor`). A boss ending also marks the boss pack in `packs_slain` (and, a forfeited hoard, its room in `rewards_looted`); named live kills go into `boss_state` (BossEncounterSim, `RSCH`) with a `live_key`. docs/cloud/db/BOSSES.md |
| `game/world/dungeons/site/site_dungeon_save.gd` | `DUNG` | mixed | site dungeons adapter "site_dungeons" (schema 1, canonical JSON, no `var_to_bytes`): 255 = per site id the locks opened, secret doors opened, shortcut opened, traps sprung, reward rooms emptied, packs slain, boss slain, cleared; per slot = per site id the keys taken, secrets found, levels visited, rewards taken, packs slain and the errand stage (`""`/`open`/`done`); docs/slice/site-dungeons/STORY.md. Cloud S (written only when not empty, so older saves stay byte-equal): 255 `puzzles_solved`, `puzzles_skipped` (puzzle ids); per slot `clues_read` (clue, lore and mark ids); docs/cloud/s/REACH.md. Puzzles worked by hand: 255 `puzzle_marks` (`<puzzle id>=<numbers>;<what is carried>;<blows>`, SitePuzzleHands.write; one line a puzzle, dropped when it stands as at first), bus action `puzzle_mark` |
| `game/world/dungeons/site/site_dungeon_save.gd` | `DUNG` | mixed | cloud DB life after (`game/world/dungeons/db/site_after.gd`) (written only when a site has a row, so older saves stay byte-equal): 255 `after` = `{day, sites: {site_id: {state, since, gen, who, faction, occ, clears, secured, prev}}}`: the state a cleared or half-fought site has moved to over the days (`entered cleared looted resettled guarded quiet reinforced haunted retaken`), the day it got there, how many changes the world made, who lives there (`who`, a theme key), who holds it after a change of hands (`faction`, its pack plan's seed fork `occ`), times the player cleared it, whether the player secured it, and the state before; `day` is the last world day the model ran. Whole numbers and strings only; a row with an unknown state, a non-whole number or a missing field refuses the section. The changes it made are in the same 255 section (rewards emptied, packs and boss standing again, `cleared` 0). docs/cloud/db/AFTER.md |
| `game/world/dungeons/site/site_dungeon_save.gd` | `DUNG` | mixed | cloud DB difficulty (game/world/dungeons/db/delve_record.gd), inside SiteDungeonSave "site_dungeons" (no new subsystem, schema 1; written only when not empty, so older saves stay byte-equal): 255 `delve_falls` per site id (`s<slot>:<nn>:<story>`: every fall the place remembers, story one of dragged_out, found_by_passerby, robbed_at_mouth, taken_prisoner); per slot `delve_marks` per site id (`supply:L<nn>`: the delve setting's supplies found on that level, once; `fall:<nn>:<story>`: his falls there). Written by the bus op `site_dungeon_progress` actions `delve_supply` / `delve_fall` (DelveRecord.apply); docs/cloud/db/DIFFICULTY.md. Also TRVL `valley_state.journey.delve_setting` (string, one of `dungeon.delve_setting`'s options), written at New Journey only when the journey chose a setting (DelveSettings.stamp_journey; a loaded session has no config overrides, DelveLive.setting_of reads it back), so an untouched journey's save is byte-equal |
| `game/world/dungeons/site/site_dungeon_save.gd` | `DUNG` | mixed | cloud DB loot (rows: `game/world/dungeons/db/site_loot_book.gd`) (docs/cloud/db/LOOT.md), optional `loot` written only when not empty, so older saves stay byte-equal: 255 `loot` = `taken` {unique or keepsake id: site id; since P24 also `hist:<event hex>`, a killing of the world's past that a found thing has told (`game/world/dungeons/db/site_history.gd`; older saves have none), and `hist:<place id>` for a place outside the roster that gave its one} (found once, gone from the world, never repeated) and `boss` {site id: player slot} (the boss hoard granted once a site); per slot `loot` = `promises` {keepsake id: {owner (valley_cast key), name, item (hex item id), state `open`/`returned`/`kept`/`sold`, day, site}}, `charted` [site ids the slot's charts show], `rings` [site ids where the key ring's one lock was spent]. Sorted keys and arrays, strings and whole numbers; a bad row is dropped on load |
| `game/world/dungeons/site/site_dungeon_save.gd` | `DUNG` | mixed | cloud DB trophy (`game/world/dungeons/db/site_trophy.gd`; docs/cloud/db/LOOT.md "The trophy"), inside SiteDungeonSave "site_dungeons" (schema 1; written only when not empty, so older saves stay byte-equal): 255 optional set `trophy` per site id: `at:<level>:<x>:<y>:<z>` (whole cells of the level's own frame, where the one thing of the slain boss lies), `item:<loot.json trophies id>`, and `taken` once somebody has it. A site whose boss was slain before this has none. A row without a whole spot or item lies nowhere. Written by the bus op `site_dungeon_progress` `trophy_lay` / `trophy_take`; the item itself is in LDGR (`craft_profile.db.cls` `trophy`) |
| `game/world/dungeons/site/site_dungeon_save.gd` | `DUNG` | mixed | cloud DB a fight in the middle (`game/world/dungeons/db/db_boss_live.gd`; docs/cloud/db/BOSSES.md "A save in the middle of the fight"), inside SiteDungeonSave "site_dungeons" (schema 1; written only while a fight is past its first phase, so every other save stays byte-equal): 255 optional set `boss_phase` per site id: one entry, the phase from 1 (`["1"]`). Anything else reads as none. Written by the bus op `site_dungeon_progress` `boss_phase`; cleared when the boss falls or is settled, and when the player leaves by a door or a stair or falls |
| `game/world/dungeons/site/site_dungeon_save.gd` | `DUNG` | mixed | cloud DB a lord's hall (`game/world/dungeons/db/lord_event.gd`; docs/cloud/db/LORDS_THREE.md), inside SiteDungeonSave "site_dungeons" (schema 1; written only where a hall was laid out with pieces and its lord has been met, so every other save stays byte-equal): 255 optional set `boss_hall` per site id: `<piece id>=<state>` for each piece that is not as it was, `seen=1`, in a fight past its first phase `hp=<share>`, and `stone=<x>_<z>_<yaw>` when the lord himself stands there as a pillar. At most 24 entries of 48 characters; what is not of that form is left out, an unknown state reads as the piece's first. Written by the bus op `site_dungeon_progress` `boss_hall`; goes back to `seen=1` when the player leaves or falls before the lord does, and stays for good once he has fallen |
| `game/world/dungeons/site/site_dungeon_save.gd` | `DUNG` | mixed | cloud DB, the barrow every journey has (`game/world/dungeons/db/db_barrow.gd`; docs/cloud/db/HOME_SITE.md): no new section and no new version. Dungeon slot 0 is written into SiteDungeonSave "site_dungeons" (schema 1) under the site id `hollowbone_barrow`, region on or off, as soon as something of it is worth keeping: 255 `boss_slain`, `packs_slain` (`0/<room>/<species>`), `boss_end`, `trophy`, and SiteLootBook's `boss` for its hoard; per slot `boss_known`. The faction beside it stays in "barrow" (DungeonBarrowSave), byte for byte as before: its boss is a guest of the bestiary and is not in that state. A save without the row loads and finds the boss on his seat; one made in the middle of his fight finds him whole and seated |
| `game/world/dungeons/site/site_dungeon_save.gd` | `DUNG` | mixed | cloud DB riddles and the thing of its own, inside SiteDungeonSave "site_dungeons" (schema 1; no new field): 255 `puzzles_solved` may also hold `own:<id>`: the one thing that place has of its own was used, by whoever, once (docs/cloud/db/OWN.md); per slot `clues_read` may hold `riddle:<riddle>:<room>`: this player has read what that riddle needs. Which riddles a place has is worked out from its plan, by the plan's own mark `rev` (`SitePuzzles.REV`): a kept plan without one has those it had. |
| `game/world/dungeons/site/site_dungeon_save.gd` | `DUNG` | mixed | cloud DB posts (`game/world/dungeons/db/site_posts_save.gd`; docs/cloud/db/POSTS.md), inside SiteDungeonSave "site_dungeons" (schema 1; written only when not empty, so older saves stay byte-equal): 255 optional set `posts` per site id: `paid:<room>` (a weight or a light given), `pried:<room>` (the prize forced), `dark:L<nn>` (that level's fires are out for good), `rest:L<nn>:<k>` (the k-th rest by its fire: the k-th watch stands on the level), `den:trap:hit\|miss`, `den:riddle:right\|wrong`. A riddle answered well also writes `boss_end` `riddle` and the boss pack into `packs_slain`; a watch that fell is in `packs_slain` as `watch:L<nn>:<k>`. A tag is written only after it is checked against the plan (bus op site_dungeon_progress, action `post`); erased when the site changes hands (SiteAfterLive). |
| `game/world/dungeons/site/site_dungeon_record.gd` | `none:plan-cache` | - | frozen site dungeon record (plan input) normalised from a world site row; regenerated from the world records, never saved |
| `game/crafting/item_ledger.gd` | `LDGR` | slot | per-slot `(slot, seq)` minted item ledger |
| `game/crafting/item_ledger.gd` | `LDGR` | slot | cloud DB loot: items found in site dungeons carry `craft_profile.db` = {cls (unique/set/tool/lore/chart/keepsake/relic/trophy/history), id, site, and by class set + ward, tool, book_teaches, owner, chart_site, for history event + how + killer + victim + year + place (all strings; its line is the item's last history entry)} (strings only; saved with the item's craft_profile, no new field); commands `add_site_find` and `return_keepsake` (SiteLootGrant) |
| `game/crafting/item_ledger.gd` | `LDGR` | slot | cloud SK magic: a weapon with a spell bound in it carries `craft_profile.binding` = {school, left, max (blows), seal, lasts_m, k_m} (whole numbers and strings; saved with the item's craft_profile, no new field; bounded when written, `SpellBinding.clean`); command `set_binding`; the binder's half is `spell_craft` (`PLYR`) |
| `game/crafting/station_craft.gd` | `ECON` | mixed | cloud W craft (subsystem `valley_craft`, typed canonical JSON, no `var_to_bytes`): section 255 each town's station buyers (glut, copper spent today, day; since W crafts two also the weaver's and the potter's, keys `loom` and `wheel`, absent from older saves); each slot's section its way of working (simple / standard / deep), practice per station, the day's sales and keeper lots, pieces made and an open hands-on loop (forge, pot or still; the forge's also `mode` and `process`: the work at the anvil that waits, its billet, swing and blows in `simple_craft_sim`; the loom's and the wheel's `process`, `temp_c`, `stirs`, `good_stirs`), the slips of iron left of a cut bar (`slips`, optional: written only when he has some); the pieces themselves are `LDGR` items carrying `craft_profile.w_station`; a cooked dish also `craft_profile.cooked_tick` (the minute it was cooked, optional: an older journey's dishes count as cooked when it is opened), a piece its owner mended `condition.patched` |
| `game/crafting/item_model.gd` | `LDGR` | slot | item instance record inside a slot's ledger |
| `game/gather/dig_mine.gd` | `GATH` | mixed | hit counters in `GATH`; voxel edits in `VOXD` |
| `game/gather/forage_hunt.gd` | `GATH` | mixed | forage nodes, wildlife tracks, and gathering cooldowns |
| `game/gather/sg_session.gd` | `ENVELOPE` | - | composite: `BUBL/STLH`, `GATH`, `VOXD`. Cloud W ledger: in the walked valley the forage's flora (`herbs`, `mushrooms`, `wild_berries`, `resin_bark`) is no longer in a slot's `ledger.items`: it is `LDGR` goods (`src` `w_gather`); an older save's flora there moves into `LDGR` once on load (`ValleySession.migrate_gather_flora`) |
| `game/monsters/lair_sim.gd` | `LAIR` | mixed | shared lairs/raids (255) + per-slot discovery/clear ledgers |
| `game/monsters/monster_ai.gd` | `BUBL/MNST` | world | active bubble monster state |
| `game/stealth/pickpocket.gd` | `BUBL/STLH` | world | stealth pickpocket state; crime records leave as Deeds |
| `game/stealth/stealth_sim.gd` | `BUBL/STLH` | world | light, sound, and witness awareness state |
| `game/quests/player_quest_log.gd` | `PLYR` | slot | per-slot quest journal, bookmarks, and rumours. An entry may carry `followed_by_hand` (cloud MQ: he pressed "follow" on it in the journal, so no word given goes before it on the goal line) and `task` (cloud MQ: aim, who, why, scale, due day and hour, what happens if he does not come: PlayerQuestLog.TASK) and `own` {id, kind, v, row, sid, pos} (lane N own tasks, ValleyOwnTasks: what his house, land or family asks of him, in an entry `own:...`; an older save gets such entries at the first look); absent: as before; `hinted` (optional, absent when empty and in older saves): hints said once in a journey; `heard_until` (optional, absent before he first looked): up to which tick he has read what was heard |
| `game/quests/orientation/orientation_line.gd` | `PLYR` | slot | prod-quest: the orientation questline "The Road In" (subsystem `orientation`): per-slot step, counters, discipline flavour, steps done / set aside, rewards paid (coin total, item ids as hex), pins, the first hour's new systems met (`met`, optional: absent in older saves, ignored by older games); canonical JSON, no `var_to_bytes`; `read_slot_from_save` reads it back from a save for the Flagon's interior card |
| `game/world/onward/onward_log.gd` | `PLYR` | slot | cloud Y the land calls him onward (subsystem `onward`): per slot the day the journey began and its home town, the day the last thread began and the last day the town spoke of one, and per thread met its run (state offer / open / done / lapsed, days, the choices' marks, the end, the start and the meeting's spot in whole centimetres, the place it leads to, who tells of it where and what was answered, how long its danger holds on the roads); whole numbers only, canonical JSON, no `var_to_bytes`; an older save without it begins the threads the day after it is loaded; a thread no longer in the data is let go |
| `game/world/wild/wild_encounter_log.gd` | `PLYR` | slot | cloud Y encounters on the road (subsystem `wild_encounters`): per slot the encounter log (kind, choice, trace, purse moved, text, rumour, species, road or travel; capped), the short memory of kinds met, metres walked outside town, the last encounter's metres and game minute, the director's check counter and next id; the slot's play clock (`play_ms`) and when each kind was last met on it (`recent_ms`, `last_play_ms`, kind -> ms; the no-repeat hour, `pacing.repeat_window_play_min`; absent in older saves, which load with nothing recent); in the country (REALM_REGION=1) a log row also carries `biome`, `town` (nearest town's settlement id) and `town_m`; `live`, only while one waits or is being fought: the encounter before the player (`id`, `kind`, `state`, `road`, `pos` in mm, `age_mmin`, `sid`, `met`, `seen`, `cast`, `hook`, `facts`, `vars`, `ground`, `face_mrad`; in a fight `fight_choice` and one row per fighter: `dead`, `gone`, or `hp_m` and `at`), taken up by `WildEncounters` on the first tick after a load; one already answered is only in the log; saves without the key load with nobody on the road (`docs/cloud/y/ENCOUNTERS.md`, "The live encounter in a save"); `evening`, only for a journey begun with New Journey: the world's own road meeting (`due`, `from_min`, `wait`, `kind`, `echo`; `WildEvening`, `docs/cloud/y/EVENINGS.md`), saves without the key are owed none; `sights` (cloud PR, `TownSights`): what stands in the walked town's square because of the world (`kit`), the names and number of its lost, and his part in its custom (`day`, `times`, `did`, `tied`, `been`, `owed`, `won`; `town` is the settlement id as text), absent in older saves: made anew on the first tick; `way` (cloud WE, `RoadWeather`, `docs/cloud/we/between.md`): which of the weather's meetings came on which day (`day`, `met`; `came`, `times`: when each kind came last and how often) and who knows him again after one (`bonds`: `id`, `name`, `who`, `how`, `kind`, `where`, `day`, `last`), absent in older saves: none yet; canonical JSON, no `var_to_bytes`; a fighter's row may carry `spells` (as the barrow's) and a caster's `will_m` and `dry` (cloud SK magic; absent: nothing on him, Will whole) |
| `game/world/roadlife/road_life_log.gd` | `PLYR` | slot | cloud U road life (subsystem `road_life`): per slot the road's people met (party id -> name, kind, from, to, road, first and last valley minute, times met, what was done: greet / news / way / trade / help / threaten, goods bought from the pack, helped, harmed; capped at `talk.remember_cap`), where travellers fled (road, s, x, z, valley minute, level, what; capped at `talk.danger_cap`; thins that road until it fades) and the parties running back the way they came (the model's saved delta; pruned after a day or when the valley clock went back); optional `den` (cloud W, `RoadDen`: how far the Chronicle's log is read, the last cart beasts stopped by the home town, where a lost one lies in mm, told / done / said, the day the den was emptied and what grain cost then; an old save has none and begins to listen). Where a party is is not saved: it follows from the valley time and the world (`RoadParties`); canonical JSON, no `var_to_bytes` |
| `game/world/realm/plot_thread.gd` | `PLYR` | slot | cloud U plot (subsystem `plot_thread`): how far the slot is drawn into the realm's own plot: the stage (offer, warn, task, meet, strike, idle, news), the plot and realm (Chronicle ids, as strings), who speaks and who is to be won, the ticks each is due and lapses, how often asked and missed, who was asked already (16 at most), the plots already met (16 at most), the rest until another may come, the event index it was last seen open at, and the end not yet told (`news`: outcome, sentence, sum, names). The plot, its people, odds and sentences are the Chronicle's. Absent in older saves: nobody has spoken to the slot. No body is saved: whoever has an errand sets out again. Canonical JSON, no `var_to_bytes` |
| `game/world/realm/war_campaign_log.gd` | `PLYR` | slot | cloud U war (subsystem `war_campaign`): per slot what the realm's war has told it (key -> Chronicle tick: the declaration, the pledge, the host's march, scouts' warning, each battle's count, terms refused, the peace; capped at 96, the oldest first), the realm's treasury when each war was first seen (the peace says what it cost), and a march with the host in progress (army, hours, start tick, the realm when it is not the town's own). Its cards asked and not yet answered (kind, war, the words of a card that only tells or the news its bringer has not told yet, when he set out; capped at 6; absent in older saves), a battle's word still on the road to the ruler (`word`: text, tick; absent in older saves) and the realm the slot last ruled (`reign`: 0 = none; absent in older saves), so that the end of a reign is told once. The war itself, its hosts, score and terms are the Chronicle's (directives, armies, events). Canonical JSON, no `var_to_bytes` |
| `game/combat/service/service_log.gd` | `PLYR` | slot | cloud U enlist (subsystem `war_service`): per slot the service in a realm's host: status (none / serving / deserter), the realm and its name, rank, first and last day, the bounty taken, marks, battles, enemies counted, drums missed, pay owed and the day it is reckoned to, the day the roll was last answered, whether the pay is late, the drum not yet answered (the two hosts, or the host and the town it lies before, and the hour), the march in the line, a card not yet read, a deserter's fine, days and deed, warnings given (capped at 16), the hosts called for (capped at 16), past terms (capped at 12). Entity ids as decimal strings; a slot that never served writes `{}`; a malformed section is refused. A battle in progress is not saved (as ValleyBattle). Canonical JSON, no `var_to_bytes` |
| `game/world/townlife/town_life_log.gd` | `PLYR` | slot | cloud CT town life (subsystem `town_life`, docs/cloud/ct/TOWN_LIFE.md): per slot, per business (`<town sid>:<kind>`) the shelves as this slot last left them (row id -> n; each day they move back toward their mean), the till, the day last seen, the keeper's friendship (-100..100), the acts done today, the slot's act serial there (replays the same dice), debt; timed buffs (id -> label, until valley minute); fame per town; the bag (small things kept); and `parts`: `saved_for` (cloud W, docs/cloud/w/WORTH_WANTING.md: which thing hangs in which place of the country {sid: ids}, what he set his heart on {sid, id, told}, the day each was bought and each share last collected {"sid|id": day}, who has spoken of theirs [resident keys]; absent: chosen anew by the places' niches), `pride` (country town sid -> what it is proud of, TownPride; a town keeps it when its trade changes; missing: given anew by the seed), `penance` ({who, name, day} while a word is owed to somebody he wronged), `bank` (accounts per town {bal, day, rob_day, guard_until}, debts per town {bid, principal, owed, due, late_weeks, deed, told, fine, call {the collector's: stage, from, until, paid, asked, extra}; the last three absent in an older save: he is told first}, `robbed` [day, copper], letters of credit [<=5], ventures [<=3], marks, the weighing game, serial, tick_day), `guild` (cloud X, whose roll he is on: rolls {"<town sid>|<trade>": {until, out, told}}, day), `pledge` (cloud X, what he left for coin: rows [<=3 {iid, bid, house, town, n, due, told}], day; the things themselves stay in his item ledger in the house's AWAY container `pledged_<n>`), `own` (businesses owned or founded: bid, kind, town, building, pos, price paid, markup, till, staff [<=3 with traits], the rival, the last 4 weeks' ledger, bad run, a buyer's offer; cloud W: the Chronicle settlement with its people and its prices on the day it was bought, the weekly rent of a lease, the weeks it went unpaid and what is owed for them (`owed`; absent in an older save: the weeks times the rent), the week the owner last looked at the books, the founded stall's place, `pitch` true for a stall let by the week (absent for the rest) and there `guild` (cloud X: what the guild of its trade puts on its rent or takes off, basis points; absent: read anew); each ledger week also what his own goods brought, the rent, the thief's take; an older entry without them starts its count at the load. Goods laid in the storeroom are not here: they are the ItemLedger's AWAY container `own_shop:<bid>`), `stand` (cloud W, the day he keeps a stall himself, TownStand: `t` the day as StallDay lays it (its dice, the rows on the table with their prices, who stands there, what is sold, lost and asked for in vain; {} on any other day), its town, stage, rent and place, the last line said, `last` {town: day he last stood there}, `asked` {town: goods}, `weeks` {town: {week: copper over the stalls}} (3 at most); absent in older saves), `rhythm` (feast and market-stall choices taken today), `arena` (see the arena part), `duty` (cloud PR, one who serves a household: role, who gives the work, the town as text, first day, last day settled, day last worked, days missed in a row, days served, the open task {id, day, step}; made once from `journey.service` in `TRVL` on a fresh journey, so an older save has neither and plays on without it), `kin` (cloud PR, whoever of the player's past comes on the first evening: v, the town as text, the kind of tie, the Chronicle person as text or the key of a townsman standing in, name and trade, what they think of the player (-100..100), state due / asked / taken / done / refused / late / over, whether the errand's place has been done, first day, day of the last word, the minute it may begin; made once from `journey.kin` in `TRVL` on a fresh journey, so an older save has neither and nobody comes), `blessing` (the last day a shrine blessed the slot and that shrine's kind; the blessing itself is the timed buff `day_blessing`). `matter` (per town the matter under way: id, beat, side, choice, day, its three businesses, the rest, the mark on prices and its last day, at most 24 towns; per keeper the different days visited, at most 80). Capped at 200 businesses (the longest unseen goes). Canonical JSON; numbers are made ints again on load (`TownBank.norm`, `TownOwn.normalize`, `TownMatter.norm`) `parts.city` (lane N, TownCity): `line` {business id: the day he last stood in the line before that baker's door}, `fire` the day he last carried water to a burning house, `curfew` {night, told (minute), fined}: what the watch had to do with him in the last night under a curfew; absent in older saves. `parts.homes` (P50, HomeVisits): `seen` {home site: [piece kinds looked at]}, `woken` {home site: the night its sleepers were last woken}; absent in older saves. `parts.fair` (A110, TownFair): `day` the fair it is of, `paid`, `shots` [points], `waited` and `waited_at`, `ring_paid`, `ring_won`, `duel` (the bout under way, the arena's shape), `told`, `wins` {butts, ring}; begun anew at each fair but for the wins; absent in older saves. `parts.own_life` (cloud X, ValleyOwnLife, docs/cloud/x/OWN_LIFE.md; made once from `journey.own_life` in `TRVL` on a fresh journey that takes over a life, so an older save has neither and plays on without it): `v`, `group` (the station), `role`, `pid` (the Chronicle person who comes, as text, "0": nobody), `caller`, `sex`, `age`, `home` (the site of the house handed over, "" for none), `state` due / told / over, `matter` (the notice's id, "duty" for the day's work) and its `title`, `answer` "" / yes / no, `day` it was made. `parts.election` (TownElection): `told`, the last election day whose outcome this slot was told; absent in older saves. The election itself is saved by the session (`election_state`). The vote is `ElectionCampaignSim`'s campaign in the session's `election_state` (valley shared section), a town's campaign with `town_day`, `held` (not to be counted before the town's hour), `limits` {speeches, bribes}, `cried` (named on the notice board) and `by_slot` {slot: {speech {candidate_id, delta_bp, against}, bribes [{elector_id, candidate_id, bp, scandal_bp, seen}], ballot}}; a seat keeps its last 4 counted ones. The town's chair is `chair` ({id, name, role, traits} or {slot, name}) on the settlement's row of `faction_ledger` (`PROG`, shared), the councillor it seats carries `town`; the promise is an effect of `faction_council` marked `pledge`; `kept` says whether it was new. All absent in older saves. |
| `game/world/wayside/wayside_log.gd` | `PLYR` | slot | cloud U life beside the road and animals crossing it (subsystem `wayside`): per slot the last day each once-a-day choice (rest, help, pray, drink) was taken at each site (capped 64), the scenes opened (journal written once), a capped log of choices and their text, metres walked outside town, the last sighting's metres, the animals' check counter and next id, a capped list of sightings (species, count, day, hour, road), and the ids already reported to the rumours provider; the scenes are not saved (derived from the seed, the valley clock and the Chronicle); crossing herds are not saved (a load lets them go); canonical JSON, no `var_to_bytes` |
| `game/world/rumours/rumour_book.gd` | `PLYR` | slot | cloud U part 4 rumours (subsystem `rumours`): per slot the rumours heard (subject, the claim and what the teller meant, teller kind and id, day, the claim and map words, state open / true / exaggerated / false / faded; closed ones capped at resolved_keep), how many each teller told that day (capped tellers), what the player saw on the road (hear_event, capped), wares bought (the valley map, the traveller's book), the next id; canonical JSON, no `var_to_bytes`; a malformed section is refused |
| `game/world/mapknow/map_knowledge.gd` | `PLYR` | slot | cloud U part 5 the map's knowledge (subsystem `map_knowledge`): per slot the ground he has seen as a bit grid of 16 m cells (512 x 512 over -4096..4096 m, base64); the save holds only the window he has seen, and `fog_window` {cell_m, origin_m, size} says where that lies (a save without it is the first form, 128 x 128 over -1024..1024 m, and is laid into the grid cell for cell; schema stays 1), known roads (class, how known), marks in the teller's words with their state, the player's notes and pins, danger as last heard (level in thousandths, the tick heard), the wild places he has stood at (`been`: place id -> tick, written only when there are any), all capped; `snapshot` is a read-only view for the map UI, never saved; a malformed section (window, fog length, unknown state or road class, over its bounds) is refused whole |
| `game/world/chroniclers/chronicler_shelf.gd` | `PLYR` | slot | cloud MQ G025 (subsystem `chroniclers`, docs/cloud/mq/CHRONICLERS.md): per slot the living person who keeps each town's F11 book for this reader (settlement id -> name, role, age, home, realm, traits, voice, foes, the dead one they took over from), and the other side's books bought (title, writer, the leaves as told on the day of the sale, the people as judged; at most 4, one a town, so a bought book reads the same for ever); canonical JSON, no `var_to_bytes`; absent in older saves (the writer is then chosen afresh); a malformed section is refused whole |
| `game/scenes/valley/valley_rank_verbs.gd` | `PLYR` | slot | P5 rank verbs (subsystem `rank_verbs`): per slot the last Chronicle day each rank verb was used (cooldowns), paid shifts and their pay, unpaid watches, requisitions; cloud X rank: `regard` (optional; an older save has none), the rank and the fall the town has already spoken of, the day's asks, the shift promised to the watch; canonical JSON, no `var_to_bytes` |
| `game/progression/skill_book.gd` | `PLYR` | slot | cloud SK skill trees (subsystem `skill_book`): per slot attributes, focus, skill XP and levels, chosen perks, free points, total XP and character level, books read, `taught`: who has given him a lesson on the last day he took one (`{day, by}`, at most 32 names; absent: nobody ever, so older saves keep their bytes), `schools` (the country's teachers who took him on: `{id: {who, in, n: {skill: lessons}, last}}`, at most 48), `steps` (skills whose step a teacher has shown him) and `drill` (the one he is at: `{at, what, skill, do, left}`), all three absent until he is taught in the country, practice by source and a bounded change log; canonical JSON; `from_dict` rebuilds from a blank slot so new skills appear and unknown skills or perks are dropped; a save without it is seeded once from the creator, WeaponSkills and ItemLedger |
| `game/scenes/valley/valley_homes.gd` | `PLYR` | slot | B2 property (subsystem `valley_homes`): per slot the walked town's houses' furnishing sets, lodger, weeks of unpaid upkeep and repossession notice, and the weekly reckoning's first day and weeks done, and, only while there are any, the weeks a lodger has paid ahead (`ahead`, cloud SK acts), and `last`, the last week settled (its day, rent in, upkeep paid; lane N, absent before the first); the deed, hearth and arrears themselves live in PropertyDeeds (`PROG`); the chest's goods live in the owner's `LDGR` container `storage_chest_id` (cloud W ledger; the deed's `stash` is saved empty, and an old save's non-empty `stash` is moved into that container once on load); a companion's own house, their will and its probate are the deed roll's `npc_owner_id`, `npc_alive`, `probate_open`, `will_heir_slot` (`PROG`, no new key; an old save gains the house on load, and a holder already dead is settled from `companion_party` `departed`); canonical JSON, no `var_to_bytes` A home may carry `pieces` (the furniture the player set down: kind, place in whole centimetres from the doorway's sill, quarter turns; at most 12 with the store) and `store` (kind -> bought and put by); absent in older saves, which load a bare room |
| `game/scenes/valley/valley_skill_lessons.gd` | `PLYR` | slot | B2 skills (subsystem `skill_lessons`): per slot the drill-master's lessons, the Chronicle day of the last lesson, lessons that day, lessons taken and copper spent; the day's bounds (`bounds`: the tick a shift, a grooming and a lesson open again, AUDIT_1 item 4, AUDIT_2 #6, and since S12 the tick the practice pieces teach again: `pin`, `feel`, `trap`, `ring`; written only once one was taken); canonical JSON, no `var_to_bytes`. The XP itself rides in `PROG` (WeaponSkills) and smithing in `LDGR` (ItemLedger knowledge) |
| `game/scenes/valley/valley_council.gd` | `PROG` | mixed | B2 cloud X factions (subsystem `faction_council`): shared section 255 = the council's enacted effects in town (motion kind, realm, day enacted, peak bp, days), the last outcomes cried (since V91 with `votes` [[councillor id, name, vote]] and `words` [{slot, side, won ids, counted}]), the last day seen, sittings and `sat_for` (V91: the sitting day whose council voted already, the evening before; 0 in older saves); per slot = the councillors the slot lobbied on each motion (64-bit ids as strings), dues paid and `spoken` (V91: {motion id: {side, sway {councillor id: moved}}} of the motions still open; absent in older saves); ranks, motions and policies stay in the ledger's own `PROG` rows; canonical JSON, no `var_to_bytes` |
| `game/scenes/valley/valley_law.gd` | `PLYR` | slot | cloud X B2 law (subsystem `valley_law`): per slot (cloud SK acts) the tick his word to the watch holds until (`word_until`, only while one is given or broken), the day of his last penance (`atoned_day`, optional, cloud X), the sentence being served (start and release tick, hours, reason, `sid` the country town that holds him: 0 the home valley and in every older save, the pack's goods held by the watch, and its wares as ItemLedger goods rows `held_goods` taken out of the one inventory; a pre-cloud-W `held_items` list loads into `held_goods`), whether a disguise is owned, which TrialSim crime answers which Belorgard crime event, the fence job in hand, the day bounties last wore off, and (optional, cloud X stealth) `thief`: whose purse was tried on which day, the stall strongbox (which lock, open, empty, since when), thefts whose owner has yet to miss them, whether the eye was explained; cloud SK magic: in the sentence `bars` (how many are eaten through) and `watched` (tick until which the guard stays at the rail), and `owed` once he broke out (minutes left, `held_inv`, `held_goods`; both absent in older saves: sound bars, nothing owed); canonical JSON, no `var_to_bytes` (bounties, disguise, fence and heat stay in `CRIM`) |
| `game/text/line_memory.gd` | `PLYR` | slot | cloud X voice (subsystem `line_memory`, docs/cloud/x/VOICE.md): per slot the lines the player heard today and yesterday (key: pool and the hash of the line as written; value: day x 1000000 + the slot's running count) and that count, so no line is said to the player twice in a game day across a save and a load; older days are dropped when saved; a slot that heard nothing writes nothing, and a save without it loads as before (nothing heard); canonical JSON, no `var_to_bytes` |
| `game/world/theme_sites/theme_sites_ledger.gd` | `PLYR` | slot | B5 the active theme's places (subsystem `theme_sites`, schema 2): per slot the part of a unit of each barter good not yet whole (`fraction`, good index -> [0, 1)), the trades made (`trade_history`, at most 64) and whether the theme's newcomer pack was given (`seeded`); the whole goods are ItemLedger goods stacks (`LDGR` `commodities`, src `t_theme`, by the theme's good id). Schema 1 (`inventory`, good index -> quantity) still loads: it waits as `inventory` (written back as such if saved before it moves) and moves into the ledger once, the first time the slot is asked after the load; canonical JSON, no `var_to_bytes`; a slot that has lived in a theme with its own days also has `life` (ThemeLife): `flags` (what was done -> the world minute it was done), the work in hand and what of a day's gathering is used, the works done (`works`), what each person has told (`told`) and on which morning he last spoke of the slot's deeds (`said`), what the people have put by (`store`), the last morning reckoned (`morning`) and the evening's sky and the night's worst weather (`eve`, `night`); missing in an older save it reads as a fresh life; a slot with no state writes only `schema_version` |
| `game/scenes/valley/valley_manor.gd` | `ECON` | mixed | P5 manor live (subsystem `manor`): section 255 the ManorEstateSim counters, settlement roll, command history and raid log; each slot's section its own estates, retainers (hex64 keys, `$i64` ids) and the wrapper's numbers (days, levy, last weekly sheet, raid risk, road dues taken, and since 30 December `seat`, the house that goes with the estate (its number on the deed roll), and `short`, the weeks its books have stood in the red, and `robbed`, what raiders took since the last reckoning; both absent in older saves, where a house is looked for when the books are opened); staged and re-imported slot by slot |
| `game/world/wild/places/wild_places.gd::load_json` | `none:data-loader` | - | reads data/surfacing/wild_places.json and the biome POI lists (cloud Y parts 3/4) |
| `game/world/wild/entering/entering_log.gd` | `PLYR` | slot | cloud Y the troubles opened when a player came into a town of the wide country (subsystem `entering`, docs/cloud/y/ENTERING.md): per slot, per settlement id: `day` it was opened, `crisis`, `quest` (the density director's quest id), `matter` (the town's) and `n` (matters begun there before), `heard`, `took`, `open`; at most 24 towns. Absent in older saves: nothing was opened. The director's own snapshot (`QDIR`, through the notice board) gains settlements marked `by_entry`, which its own draws leave alone |
| `game/world/killing/land_dead.gd` | `CRIM` | mixed | GameSession subsystem "land_dead" (schema 1), 255, shared by all slots: cloud U, who of the country's hamlets, villages and towns was killed (docs/cloud/u/KILLING.md). `fallen` (key: name, pos, yaw, day, searched) who still lies where they fell; `dead` (key: place, settlement as text, name, sex, age, role, work, culture, day, tick, event as text, found, named, buried, gen, heir_day or -1) whose place is empty; `heirs` (key: of, name, sex, age, gen, kin) who has it now; `graves` (at, rec, sid, name, sex, age, day, culture, key; 8 a place); `kin` (dead, place, sid, culture, day, met) whose house will send somebody to meet him on a road; `stain` (slot: tick) since when there is blood on him; `fell` (place: days) and `left` (place: from, back) the toll, and a place whose people have gone for a time; `hurt` (key: day) who got away wounded. A key is a row of the place's cast (`<place>_p<n>`, the same for a journey) and counts only while that row bears the written name. A save without it has no dead; nothing is migrated. Optional `road` (`game/world/killing/road_dead.gd`, written only when not empty; a bad row is dropped on load): who was killed on the roads: `broken` (party id: road, tick, kind, to, town as text, slot, `away` who saw it and lives, `dead` names, `evs` [event as text, named], due, told) a party that is on no road any more, `fallen` (key: name, pos, yaw, day, searched, sid, i, id as text, role, kind, to, tick) who still lies there, `graves` (name, to, pos, yaw, tick; 24), `turns` ("valley:<group>" or "wayside:<group>": how often others have come in place of those of a daily group; optional) |
| `game/world/settlement/town_memory.gd` | `PLYR` | slot | cloud X what the people of the country's towns remember of a player (subsystem `town_memory`, docs/cloud/x/voices.md): per slot, per settlement id, per person's name (or `*`, the whole place), per kind (met, bought, sold, slept, paid, caught, robbed, helped, mount, house, and of the whole place loss, crime, beast (a beast of the wild was among the houses, cloud U; what: "a wolf\|where"); `said:<kind>` for who has told what the whole place knows): [times, last tick, what in words, day last told, times told]; at most 24 towns and 40 people a town. Absent in older saves: nobody has had to do with him yet |
| `game/world/wild/villages/villages_log.gd` | `PLYR` | slot | cloud Y the towns down the road while the wide country is off (subsystem `villages`, docs/cloud/y/VILLAGES.md): per slot, per settlement id: `met`, `regard` (-5..5), the last trouble answered and the choice, the day of it, whether its end was told, how many were answered. Who lives there and which trouble comes next are not saved (the seed, the settlement, the Chronicle and the count give them); an old save lacks it and every town is then new; canonical JSON, no `var_to_bytes` |
| `game/world/wild/places/wild_places_store.gd` | `LAIR` | mixed | cloud Y parts 3/4 wild places (subsystem `wild_places`): section 255 each wild place's state (tended / laid / looted / cleared until a day; `mo_...`: the numbers of its moment, `PlaceMoment` (docs/cloud/y/MOMENTS.md): `mo_tale` which tale it tells, `mo_end` how it ended, 0 or none while open, `mo_end_day`, and the kind's own; `shelters`: the six-hour turn in which somebody came in out of the weather, cloud WE; cloud SK magic, `PlaceMagic`: the days the hanged man was `cut` down, the altar `bled`, `broken` and `thanked`), each nest's and hunting ground's population and the day it was lived to, a short log; each slot's section its discoveries (places, and since QA audit 1 nests and grounds), what it used today (also `<place>|reveal` and `vantage:<id>|look` days), boons and their last day, snares, hunts and tracking (grounds read, and nests watched from cover); since the country places (REALM_REGION=1) the same maps also hold country places (`wc:<poi>:<x>_<z>`), nature set pieces' acts (`n:<kind>|<act>` in `used`, `nat:<kind>:<key>` in the shared states) and cold-camp traces (`trace|<kind>|<x>|<z>` -> day in `used`): since the country nests the `nests` map (and a slot's `discovered`, `tracked`, `hunts`, `snares`) also holds the wide country's own dens and hunting grounds by kind (`country_<kind>`), which an old save lacks and which then begin on the day it is loaded; no new field, old saves load unchanged; since the hunt (docs/cloud/y/HUNT.md) section 255 also holds, once there is any, what lies killed and undressed (`lies` [{id, species, x, z, yaw, at minute}]) and what the produce buyer took of hides and game lately (`hides` {day, n}), absent before; the grounds' herds and their prints are set down again from the seed, the day and the population; since the picture stone and the dark place (orders A96, G143) their two entries in the shared states (`wp:dk:stone:<town>`, `wp:dk:dark:<town>`) also hold the event each tells as plain text and whole numbers (`event` {index, kind, year, tick, told, names, arms, shades, pick}) and what was done there (`clean`, `struck`; `stage`, `how`, `since`, `done`, `sent`: days), and a slot's `used` holds `dk:read|<event>`, `dk:word|<event>`, `dk:talk` -> day; an older save has none and both are chosen on the day it is loaded; canonical JSON, no `var_to_bytes`. The plan itself (where the places stand) is derived from the seed and the Chronicle and not saved. Cloud WE: per slot optional `hunting` (`ValleyHuntingLaw`): licence and bribe until a day, the last unlicensed kill (event, tick, found), until which day sellers are asked, kills done in a shortage; cloud WE: a slot's `used` may hold `<camp id>\|camp`, the day it last knew where a camp that moves with the season stands (absent in older saves; where it stands is never saved); cloud SK, the old rites (`OldRites`, docs/cloud/sk/MAGIC_PLACES.md): a place's shared state may hold `rite_<id>`, the day that rite was done there (kept for good), and a slot's `used` `<place>\|deaf`, the day a wrong spell was last remarked on (both absent in older saves); since batch 11 a place's shared state may hold `first_<act>`, the day somebody found the one thing that lay there (an act's `first`; absent in older saves, where it lies there still) |
| `game/world/wild/villains/villain_roll.gd` | `LAIR` | mixed | cloud Y villains (subsystem `villains`): section 255 the villains cast from the Chronicle (person `$i64`, kind, followers, heat, support, lair, state), vacuum days, spent people, told notices; each slot's section its grudges, evidence, band membership, bounties, levy day and captive, and once it has done a crime `ear` (`villain_ears.gd`: word on its way to which villain with the robbed keeper's id `$i64`, the messenger waiting, quiet, licences, the job or favour owed, the last four answers); a save without `ear` loads unchanged |
| `game/world/wild/villains/valley_villains.gd::snapshot` | `none:derived` | - | the live Chronicle's rows read into VillainRoll's input each day; never saved |
| `game/world/stories/story_engine.gd` | `LAIR` | mixed | cloud MQ stories (subsystem `stories`): section 255 the shared marks the great lines' endings left, the record of endings, songs, the town's story mood and price terms, the game minute last seen (`now_min`, the hour night meetings keep); each slot's section its line runs (stage, cast with person `$i64`, vars, clock, history, notes; of an ended one how many of the town's words about it he has heard and the day of the last, `town_n`, `town_day`; of one offered how many words of its trouble, `hook_n`, and whether its asker has called out, `called`), the lead on offer, renown, the effects queued for the provider, by which answer a run came to its stage (`from`; absent: the stage's own reason is told), the first hour's end (`quiet_until`, game minute) and whether the player has asked for work (`asked`); saves without these load with no quiet hour |
| `game/world/hamlets/hamlet_book.gd` | `PLYR` | slot | cloud MQ, what is going on in the hamlets of the near country (subsystem `hamlets`, docs/cloud/mq/HAMLETS.md): per slot a run for each hamlet he has ridden into: its record and its neighbour's, their 64-bit ids as text, the matter, state (seen / asked / ended / said), the day it began, what he knows (`marks`), who it concerns (resident id, name, hours), the two neighbours who talk of it, which line one who never comes round said last and on what day (`ever`, from 30 December 2026; an older run has none), the sums, the names, the place outside in whole centimetres, how often it was overheard, how and on what day it ended with its sentence, the days its people last spoke of it and which travellers told it (two at most); and `posts`: the day of the last notice at home, how many there were, and the small errands (id, kind, for whom, hours, pay, state, day); at most as many runs as there are hamlets, errands of thirty days; a save without it begins them when he next rides in; from 25 December 2026 a run may also have `said` {role: the row they said last}, `hands` {way, role, done} while he is at a piece of work with his own hands, and `end_tick`, the minute it ended; absent in older saves; from the same day one run may have the id `road_<hamlet>` (whom he met on the road: `path`, the way in centimetres, and `hands.m`, the metres they have gone together), `spoke_day` is the day somebody told him of it, and `posts.minds` what a village keeps in mind of him for others; an older game drops the road's run and keeps the rest |
| `game/world/pleas/plea_book.gd` | `PLYR` | slot | cloud MQ, what people ask of him (subsystem `pleas`, docs/cloud/mq/GENERATED.md): per slot a run for each notice of his town he can end: quest id, scene and variant, title, the town's 64-bit id as text, state (open / asked / ended / lapsed / said), who it concerns (name, Chronicle id as text, anchor, spot in whole centimetres; a townsman's stopped wish, WISHES.md, has the template (`wish`), the two residents' keys and first names, where each was last and whether out of doors, and the people's event it was settled by), the sums, what he has heard (`marks`), how and on what day he ended it, the sentence it was proclaimed with, and which of two words waits a week later; at most 16 kept; and `left`: his first day, the notices he has read or taken (`seen`), the ends of those he left that nobody has told him yet (`words`: day, how, the sentence) and the last day one was told; and `met`: per scene how many he has stood before (`n`) and which of its stories he has come across (`had`, the latest last; at most the scene's own number of stories), with the run's own story (`cause`) and which of its kind it was to him (`nth`); a save without `met` counts the runs he had met as told in the scene's own words, and a run without `cause` keeps those words; a fight that is on is not saved (it is offered again); a save without it begins with the notices that hang there |
| `game/world/carters/grain_carts.gd` | `TRVL` | mixed | cloud MQ, grain on the carts to other towns (subsystem `grain_loads`): section 255 only: the running number and each load (slot, the town's id as text, its name, measures sent and left, when it left and is due, the cart's traffic id, carter and road, whether and when it is fallen upon and how that ended, whether he walked beside it); a fight in the middle is fought again after a load; a save without it has no loads |
| `game/world/matters/town_matters.gd` | `LAIR` | mixed | cloud MQ, what the town quarrels about (subsystem `matters`): section 255 only: the day last seen, the matter that is on (`cur`: id, day begun and day it is decided, the town's own lean, who said and did what by slot, names on a paper, the council's motion id, the days it was heard), the rest after it, the last 12 endings with who has been told, the words still to be brought to a slot (`news`), who has the guild seat and until when (`seat`, `seat_until`; an older form, one dictionary with `key` and `until` and the matter's name `trades_seat`, loads as well), and the deeds already named to a slot (`named`, the people's event ids as text), the last day a quarrel or a runner came to a slot of itself (`came`: OneVoice), who wants the realm's chair and has been named to a slot (`claim_told`, person numbers as text; optional), the great event people speak of (`ev`: id, the herald's or the feast's ref, its words, who sided with whom), the refs and days of those before it (`ev_seen`, `ev_days`), the last day two people had anything out (`talk_day`), and how far the Chronicle's events were read for a lost caravan (`ev_index`, `lost`); a save without any of these has none; a save without it begins with a quiet day |
| `game/world/matters/valley_matters.gd::snapshot` | `none:derived` | - | the Chronicle's price bands and situations and the council's motions read into TownMatters' input each day; the two on the square and the runner are transient (a load lets them go) |
| `game/world/stories/valley_stories.gd::snapshot` | `none:derived` | - | the live Chronicle's rows and the journey's opening read into StoryEngine's input each day; never saved |
| `game/scenes/valley/valley_court.gd` | `CRIM` | mixed | W lord play, the court (subsystem `valley_court`, typed canonical JSON, `$i64` person ids, no `var_to_bytes`): section 255 per town (settlement id) the docket (cases: accused and plaintiff store ids, charge, source deed/yield/watch, fine), the roll (last 12 verdicts), the ticks of the cases heard in the rolling week, who is in the stocks until when, the gaol roll, the bench's repute (mercy, severity, venal), the store deed ids already made into cases; optional since cloud X night (absent in older saves): `sentences`, the law's one record of townspeople under a sentence (ValleyLaw.sentenced: person id, resident key, name, held/stocks/gaol, charge, from and until tick, who judged, town), of which each town's stocks and gaol rows are the bench's reading (rows without it are taken into it), and `night` (ValleyNight: the curfew's reason, start and end, and its town where that is not the home valley's (`sid`), each slot's stop, word and reminder of the night and what he saw, the night's roll and affair, the deeds nobody told of, whom the bench had when); each slot's section the cases that slot has heard; staged (cleared) before a load. The prisoner's body is not saved: the stocks are re-drawn from it |
| `game/quests/quest_director.gd` | `QDIR` | mixed | shared Chronicle situation-to-quest bindings |
| `game/quests/m5_beat_engine.gd` | `QDIR` | mixed | multi-beat quest stage progression and resolutions |
| `game/quests/density_director.gd` | `QDIR` | mixed | shared density director + per-slot pacing state |
| `game/dialogue/dialogue_memory.gd` | `PLYR` | slot | keyed by player id today; becomes a slot section; `spoken` = the sentences heard today and from whom (cloud X, optional: an older save has none and starts the day afresh) |
| `**/matter/blame_table.gd` | `BUBL/BLAM` | world | |
| `**/people/person_store.gd` | `BUBL/PSTR` | world | until Chronicle owns these rows (`PERS`/`INFO`/`RELN`); snapshot `meta.town` = [pressure, mood, reasons, `town_story`, `town_names`] (the last two appended by cloud P, presentation only and never hashed; a three-entry `meta.town` loads with no story); `silenced` beside `handled` (witnesses paid or frightened, never hashed; a snapshot without it loads empty). `meta.lives` beside them (TownLives; a snapshot without it loads with none begun, never hashed). A person's `ambitions` rows (PeopleAmbitions: what they are after) also carry `moved`, `cause`, `sit`, `last` (the one just over) and, on the first, `done` (what they have come by); absent in older snapshots, where the wishes begin on the first night. The valley's `CRIM` captures the same fields by name |
| `**/world/plans/building_plan.gd` | `none:plan-cache` | - | §15.4 |
| `**/world/plans/dungeon_plan.gd` | `none:plan-cache` | - | §15.4 |
| `**/world/plans/npc_look.gd` | `none:plan-cache` | - | regenerated from the person's seed |
| `**/scenes/dungeon/dungeon.gd` | `none:cache` | - | region build cache (`store_var`) |
| `game/core/shipped_cache.gd` | `none:cache` | - | P1 perf: copies a freshly written field, craft or dungeon cache into the export's `res://shipped_cache/` (bake mode only, `REALM_BAKE_SHIPPED`); read-only in the game |
| `game/world/grammar/voxel_craft_job.gd` | `none:cache` | - | grown building volumes (`user://cache/craft_<key>.bin`, zstd), keyed by every script under res://world and the biome, culture and structure data; and their finished meshes (`user://cache/craftpf_<key>.bin`, same key plus the native library's stamp); rebuilt when missing |
| `game/world/grammar/voxel_overworld.gd` | `none:cache` | - | P1 perf: finished valley terrain meshes (`user://cache/voxel_terrain_<key>.bin`, zstd), keyed by the field's source key, the mesher script and the engine version; written on a worker and renamed into place, rebuilt when missing |
| `game/world/grammar/voxel_terrain_field.gd` | `none:cache` | - | valley voxel field cache (`user://cache/voxel_field_<key>.bin`, zstd), keyed by its inputs; rebuilt when missing |
| `game/world/region/region_plan_shelf.gd` | `none:cache` | - | region plans (`user://cache/plan_<key>.bin`, zstd, their own sha-256 in the head), keyed by everything the planner is given and by the planner itself; the twelve last used are kept; planned anew when missing or not whole. A journey keeps its own plan in its save (`region_lay`), so losing the cache changes nothing |
| `**/actors/player/fall_net.gd` | `none:debug-log` | - | |
| `spikes/rig/scenes/rig/rig_village.gd` | `none:debug-log` | - | fall log |
| `game/scenes/inn/player_prefs.gd` | `none:client-prefs` | - | MULTIPLAYER_READY rule 10 |
| `game/combat/feel/tools/fight_log.gd` | `none:tooling` | - | P3 fight log text and JSON summary under the out folder; temp saves and prefs, never the player's |
| `game/world/dungeons/db/delve_bot_run.gd` | `none:tooling` | - | proof bots: writes the results section of docs/cloud/db/BOTS.md; never player state |
| `game/tools/audio/closed_eyes.gd` | `none:tooling` | - | lane AU: the recorded mix and its list of seconds under the out= folder; temp saves and prefs, never the player's |
| `game/world/region/tools/plant_list.gd` | `none:tooling` | - | lane nature: a list of the plants of a plan under the out= folder, for comparing two trees; never the player's |
| `game/tools/audio/dump_loops.gd` | `none:tooling` | - | lane AU: decoded loops for the joint gauge, under the out folder; never player state |
| `game/tools/audio/heard_gauge.gd` | `none:tooling` | - | lane AU: one JSON line a sound that a session plays, to the path given; never player state |
| `game/tools/audio/heard_session.gd` | `none:tooling` | - | lane AU: the scenes' marks and recordings under the out folder; temp saves and prefs, never the player's |
| `game/tools/audio/town_walk.gd` | `none:tooling` | - | lane AU: what sounds on a walk through a town, look by look, and its recording, under the out folder; temp saves and prefs, never the player's |
| `game/world/structures/tools/dump_forms.gd` | `none:tooling` | - | lane DG: forms as raw voxels under the out= folder, for tools/form_sheet.py to draw; never player state |
| `game/world/region/tools/plant_list.gd` | `none:tooling` | - | the list of Belorgard's plants at a commit, to the out= path given, to compare two commits; never player state |
| `game/world/dungeons/db/tools/run_db_bots.gd` | `none:tooling` | - | proof bots, measured run: one JSON line a run to the --out file; never player state |
| `game/world/dungeons/db/tools/run_db_first.gd` | `none:tooling` | - | the first places near a home: one JSON line a row to the --out file; never player state |
| `game/world/dungeons/db/tools/run_db_form.gd` | `none:tooling` | - | foes, ways, clues and rooms of the generated places in numbers: one JSON line a row to the --out file; never player state |
| `game/world/dungeons/db/tools/run_db_lords.gd` | `none:tooling` | - | how each lord fares against a reader and one who only swings: one JSON line a row to the --out file; never player state |
| `game/world/dungeons/db/tools/run_db_fifteen.gd` | `none:tooling` | - | proof bots on real places, run by a developer: one JSON line a run to the --out file; never player state |
| `game/world/dungeons/db/tools/bake_mouths.gd` | `none:tooling` | - | writes what each entrance piece takes of the land (theme data, `mouth_pieces.json`), run by a developer; never player state |
| `game/world/dungeons/tools/write_blueprint_sums.gd` | `none:tooling` | - | writes the shipped room blueprints' proofs (theme data), run by a developer; never player state |
| `game/people/creator/tools/capture_creator_game.gd` | `none:tooling` | - | P5 creator evidence: the capture log beside its frames; saves and prefs go to the folders given |
| `game/rig/figure/tools/figure_stage.gd` | `none:tooling` | - | people lane: numbers beside its pictures, under the out folder |
| `game/rig/figure/tools/face_dump.gd` | `none:tooling` | - | people lane: the figures' faces as binary, to the dump= path; developer tool |
| `game/rig/tools/make_styles.gd` | `none:tooling` | - | |
| `game/world/dungeons/tools/s_sampler.gd` | `none:tooling` | - | cloud S: the 200-dungeon sample report (Markdown) to the `--out` path given; never the player's |
| `game/scenes/menu/tools/bake_title_backdrop.gd` | `none:tooling` | - | writes the title backdrop crop (`res://scenes/menu/backdrop/title_backdrop.res`) |
| `game/scenes/menu/tools/capture_title_screens.gd` | `none:tooling` | - | scratch saves under the capture folder, never the player's |
| `game/world/dungeons/tools/site_room_frames.gd` | `none:tooling` | - | cloud K: headless room frames and their cameras.json under docs/slice/site-dungeons/frames |
| `game/tools/creatures/bake_creatures.gd` | `none:tooling` | - | prod-creatures: writes the baked animal models into res://creatures/baked |
| `game/tools/creatures/creature_dump.gd` | `none:tooling` | - | prod-creatures: poses as JSON for tools/creatures/preview.py |
| `game/tools/golden.gd` | `none:tooling` | - | |
| `game/tools/golden/oracle.gd` | `none:tooling` | - | |
| `game/core/load_trace.gd` | `none:debug-log` | - | b-load: in-memory per-phase load timing trace (`snapshot()`) |
| `game/rig/figure/tools/face_board.gd` | `none:tooling` | - | People lane: a picture tool; writes a sheet of faces to the path given on its command line |
| `game/tools/combat_anim/pose_dump.gd` | `none:tooling` | - | weapons lane: joint positions of a pose, binary dump to compare two trees |
| `game/tools/combat_anim/saddle_dump.gd` | `none:tooling` | - | weapons lane: the same for a rider fighting from the saddle |
| `game/tools/perf/title_save_notice.gd` | `none:tooling` | - | perf: plants a damaged save in a folder of its own and photographs the title |
| `game/tools/perf/shipped_bake.gd` | `none:tooling` | - | P1 perf: writes the shipped caches' `manifest.json` at export (run by `tools/perf/bake_shipped_cache.gd` from `tools/ci/shipped_cache_check.sh`, and by `tests/prod_perf/test_shipped_cache_fresh.gd`) |
| `game/tools/perf/load_digest_probe.gd` | `none:tooling` | - | b-load: load digest probe writing JSON report |
| `game/tools/perf/loaded_scripts_probe.gd` | `none:tooling` | - | b-load: loaded scripts probe writing text report |
| `game/tools/perf/draw_call_report.gd` | `none:tooling` | - | cloud D: headless draw-call report, JSON to the path in `DRAW_CALL_JSON` (docs/slice/b1/DRAW_CALLS.md) |
| `game/tools/perf/visual_digest_probe.gd` | `none:tooling` | - | cloud D: digest of what the overworld draws; node lines as text to the path in `VISUAL_DIGEST_DUMP`, to compare two runs |
| `game/tools/perf/settlement_draw_calls.gd` | `none:tooling` | - | cloud D: settlement views' draw calls by source, before and after, JSON report (docs/slice/b1/DRAW_CALLS.md section 10) |
| `game/tools/perf/slow_frames.gd` | `none:tooling` | - | perf: who makes the slowest frames, CSV files (frames_<place>.csv) under its out= folder |
| `game/tools/rooms/audit_rooms.gd` | `none:tooling` | - | rooms: every kind of interior measured, a report as JSON to its out= path (docs/ROOMS.md) |
| `game/tools/perf/days_digest.gd` | `none:tooling` | - | perf: the parts of several days' saves written apart, one file each, to compare an old build with a new one |
| `game/tools/perf/inn_fight.gd` | `none:tooling` | - | perf: a fight in the inn frame by frame, a table as text |
| `game/tools/perf/swing_table.gd` | `none:tooling` | - | perf: what each cut of each weapon costs, a table as text |
| `game/tools/perf/long_ride.gd` | `none:tooling` | - | perf: the long ride's own numbers, to the file it is told |
| `game/world/settlement/tools/tier_frames.gd` | `none:tooling` | - | worldgen: `dump=` writes the parts of a run's towns, for town_lab.gd to grow into the craft cache before pictures |
| `game/world/settlement/tools/town_lab.gd` | `none:tooling` | - | worldgen: plans of real Chronicle places as JSON, for tools/worldgen/town_plan_draw.py |
| `game/world/worldgen/tools/site_plans_dump.gd` | `none:tooling` | - | worldgen: a Chronicle's site plans as JSON (settlement/tests/site_plans.json) |
| `game/tools/visual_audit/capture_contact_sheet.gd` | `none:tooling` | - | |
| `game/tools/visual_audit/draw_call_calibration.gd` | `none:tooling` | - | |
| `game/tools/visual_audit/door_perf.gd` | `none:tooling` | - | P1 perf: doors.json and frames under its out= folder; scratch saves under it (--saves-root), never the player's |
| `game/tools/visual_audit/s10_spell_frames.gd` | `none:tooling` | - | dungeons lane: s10_perf.json and frames under its out= folder; scratch saves under user://s10_frames, never the player's |
| `game/tools/visual_audit/dump_valley_info.gd` | `none:tooling` | - | |
| `game/world/nature/tools/dump_plants.gd` | `none:tooling` | - | |
| `game/tools/visual_audit/fp_combat_frames.gd` | `none:tooling` | - | |
| `game/tools/visual_audit/mount_b_frames.gd` | `none:tooling` | - | mount-b: mount_b_measures.json and frames under its out= folder; scratch saves under user:// |
| `game/tools/visual_audit/prod_ui_frames.gd` | `none:tooling` | - | |
| `game/tools/visual_audit/prod_ui_journey.gd` | `none:tooling` | - | |
| `game/tools/visual_audit/route_perf.gd` | `none:tooling` | - | |
| `game/tools/visual_audit/scene_census.gd` | `none:tooling` | - | |
| `game/tools/visual_audit/physics_probe.gd` | `none:tooling` | - | scenes lane: physics_probe.json under its out= folder |
| `game/tools/visual_audit/scenes_lane_frames.gd` | `none:tooling` | - | scenes lane: frames and scenes_perf.json under its out= folder |
| `game/tools/visual_audit/ui_owed_shots.gd` | `none:tooling` | - | |
| `game/tools/visual_audit/town_map_dump.gd` | `none:tooling` | - | |
| `game/tools/visual_audit/ws3_talk_frames.gd` | `none:tooling` | - | WS3 frames: the S09 measures beside the PNGs |
| `game/tools/visual_audit/talk_face_frames.gd` | `none:tooling` | - | talk-face frames: the facing / hold measures beside the PNGs |
| `game/tools/motion/roll_film.gd` | `none:tooling` | - | MOTION: what a roll did, written beside the run; no player data |
| `game/tools/motion/ride_probe.gd` | `none:tooling` | - | MOTION: what the rider and his lens did on a ride, written beside the run; no player data |
| `game/tools/motion/ride_side_film.gd` | `none:tooling` | - | MOTION: what the cloak and the rider did on a ride seen from the side, written beside the run; no player data |
| `game/tools/walkability.gd` | `none:tooling` | - | |
| `game/world/fauna/tools/fauna_frames.gd` | `none:tooling` | - | cloud L fauna: numbers beside its frames, under the out folder |
| `game/world/region/tools/biome_look_frames.gd` | `none:tooling` | - | cloud L looks: numbers beside its frames, under the out folder |
| `game/world/region/tools/biome_look_sheets.gd` | `none:tooling` | - | cloud L looks: the sheet's numbers beside its pictures, under the out folder |
| `game/world/region/tools/region_tour.gd` | `none:tooling` | - | look lane: its live mode's ready and done marks beside its frames, under the live= folder |
| `game/world/region/tools/flora_pictures.gd` | `none:tooling` | - | cloud L flora: numbers beside its pictures, under the out folder |
| `game/world/roadside/tools/roadside_dump.gd` | `none:tooling` | - | cloud L roadside: the dump of a design's roadside, under the out folder |
| `game/tools/ui_plates/dump_models.gd` | `none:tooling` | - | ui lane: the models and pages the plate engraver draws from, written as JSON under its out= folder; no player data |
| `spikes/chronicle_view/hash_check.gd` | `none:tooling` | - | |
| `spikes/chronicle_view/main.gd` | `none:tooling` | - | captures |
| `spikes/cottages/tools/gates.gd` | `none:tooling` | - | |
| `spikes/hamlet/hamlet/building_state.gd` | `none:derived` | - | read from the building's Chronicle history |
| `game/world/hamlet/building_state.gd` | `none:derived` | - | read from the building's Chronicle history |
| `spikes/m4_quests/core/valley_save.gd` | `ENVELOPE` | - | the M4 prototype bundle this spec replaces |
| `spikes/m4_quests/quests/player_quest_log.gd` | `PLYR` | slot | |
| `spikes/m4_quests/quests/quest_director.gd` | `QDIR` | mixed | |
| `spikes/m5_bestiary/bestiary/lair_sim.gd` | `LAIR` | mixed | |
| `spikes/m5_bestiary/bestiary/monster_ai.gd` | `BUBL/MNST` | world | |
| `spikes/m5_crafting/crafting/item_ledger.gd` | `LDGR` | slot | |
| `spikes/m5_crafting/crafting/item_model.gd` | `LDGR` | slot | one record inside a slot's ledger |
| `spikes/m5_dungeons/dungeons/dungeon_mechanics.gd` | `DUNG` | mixed | |
| `spikes/m5_quests_director/quests/density_director.gd` | `QDIR` | mixed | |
| `spikes/m5_quests_director/quests/m5_beat_engine.gd` | `QDIR` | mixed | |
| `spikes/m5_stealth_gather/core/sg_session.gd` | `ENVELOPE` | - | composite: `BUBL/STLH`, `GATH`, `VOXD` |
| `spikes/m5_stealth_gather/gather/dig_mine.gd` | `GATH` | mixed | voxel edits themselves go to `VOXD` |
| `spikes/m5_stealth_gather/gather/forage_hunt.gd` | `GATH` | mixed | |
| `spikes/m5_stealth_gather/stealth/pickpocket.gd` | `BUBL/STLH` | world | crime records leave as Deeds; bounties in `CRIM` |
| `spikes/m5_stealth_gather/stealth/stealth_sim.gd` | `BUBL/STLH` | world | |
| `spikes/m6_notables_v2/notables/notables_v2_sim.gd` | `NOTB` | mixed | |
| `spikes/m6_notables_v2/notables/political_actions.gd` | `NOTB` | mixed | |
| `spikes/m7_craft_crime/core/cc_session.gd` | `ENVELOPE` | - | composite: `LDGR`, `CRIM` |
| `spikes/m7_craft_crime/craft/simple_craft_sim.gd` | `LDGR` | slot | |
| `spikes/m7_craft_crime/crime/disguise_sim.gd` | `CRIM` | mixed | |
| `spikes/m7_craft_crime/crime/trial_sim.gd` | `CRIM` | mixed | |
| `spikes/m7_craft_crime/crime/underworld_sim.gd` | `CRIM` | mixed | |
| `spikes/m7_progression/core/data_root.gd` | `none:data-loader` | - | |
| `spikes/m7_progression/progression/companion_party.gd` | `PROG` | mixed | |
| `spikes/m7_progression/progression/faction_ledger.gd` | `PROG` | mixed | optional, absent in older saves: a motion's `tabled_by` (the councillor who put it for the town), a town's `chair` and the councillor's `town` and `pledge` (the motion a chosen councillor was chosen on) |
| `spikes/m7_progression/progression/progression_world.gd` | `PROG` | mixed | coordinator of the four `PROG` parts |
| `spikes/m7_progression/progression/property_deeds.gd` | `PROG` | mixed | |
| `spikes/m7_progression/progression/weapon_skills.gd` | `PROG` | mixed | |
| `spikes/m8_scale_travel/battle/warband_battle.gd` | `WARB` | world | |
| `spikes/m8_scale_travel/civic/m8_economy_siege.gd` | `ECON` | mixed | |
| `spikes/m8_scale_travel/core/m8_session.gd` | `ENVELOPE` | - | composite: `TRVL`, `ECON`, `WARB`, `RSCH` |
| `spikes/m8_scale_travel/scale/region_schedules.gd` | `RSCH` | world | overrides only |
| `spikes/m8_scale_travel/scale/world_silhouettes.gd` | `none:derived` | - | regenerated from Chronicle + seed |
| `spikes/m8_scale_travel/travel/travel_sim.gd` | `TRVL` | mixed | |
| `spikes/perf/tools/dump_palette.gd` | `none:tooling` | - | |
| `spikes/perf/tools/perf_a.gd` | `none:tooling` | - | |
| `spikes/perf/tools/perf_common.gd` | `none:tooling` | - | |
| `spikes/rig/tools/make_styles.gd` | `none:tooling` | - | |
| `spikes/stream/stream_run.gd` | `none:tooling` | - | |
| `spikes/world/scenes/slice/slice.gd` | `none:cache` | - | |
| `spikes/world/scenes/walk/walk.gd` | `none:tooling` | - | |
| `spikes/world/tools/collision_job.gd` | `none:tooling` | - | |
| `spikes/world/tools/collision_test.gd` | `none:tooling` | - | |
| `spikes/world/tools/ecore_prefab.gd` | `none:tooling` | - | |
| `spikes/world/tools/matter_ab.gd` | `none:tooling` | - | |
| `spikes/world/tools/perf_common.gd` | `none:tooling` | - | |
| `spikes/world/tools/world_parity.gd` | `none:tooling` | - | |
| `game/scenes/valley/n/valley_water_save.gd` | `TRVL` | mixed | lane N water adapter `n_water` (typed canonical JSON, no `var_to_bytes`): per slot `hire` (the skiff hired at Wade's Boats: `boat_id`, `deposit_cp`, `{}` for none) and `gear` (the horse gear bought, `owned` ids, and the `fitted` set by gear slot) and `body` (health, wind and how wet his clothes are, thousandths); live capture `ValleyWater.capture_slot` / `ValleySaddle.capture_slot`, applied after the world is ready. The boats themselves save in the livelihoods state (`RowboatSim`, `valley_state`) |
<!-- save-audit:map:end -->

**CI line** for `tools/ci/data_tools_ci.sh`. It is not added here, because that file is outside this job.

```bash
gate "save_audit pytest" $PY -B -m pytest -q -p no:cacheprovider tools/save_audit/tests
gate "save_audit mapping" $PY -I -B tools/save_audit/save_audit.py --root . --check docs/SAVES.md --out "$OUT/saves.md" --json "$OUT/saves.json"
```

---

## 6. Questions for lead

Each of these would change SIM_CONTRACT §15. None has been edited here.

1. **Format version.** §15.1 says `format_version (=1)`, but Chronicle writes 2 ("2 = contract v0.3"). This spec uses
   **3** for the TLV-header envelope and reads 2 as legacy. Should §15.1 say 3?
2. **Header shape.** §15.1 says "header TLV" with `registry_hash`, `schema_version` and `player slot count`. Chronicle
   writes a fixed-order header without those three fields, and with `state_hash`, which §15.1 does not list. Should
   Chronicle adopt the TLV header plus header CRC defined here, and should `state_hash` join the §15.1 field list?
3. **Unknown chunks.** `save.cpp load_bytes` reads chunks strictly in its own order:
   - an unknown chunk between its own chunks fails with "expected chunk", where §15.1 says skip it if OPTIONAL;
   - bytes after `JRNL` are never looked at, so trailing garbage is not detected either.

   Game-layer chunks come after `JRNL`, so they already ride along. Should Chronicle (a) skip unknown OPTIONAL chunks,
   (b) return the offset where its chunks end so the game layer reads the rest, and (c) check `END_`? Or should the
   GDScript loader own the file and pass Chronicle only its byte range?
4. **Chunk headers are not covered by any CRC** (§15.1 CRCs the payload only). A flipped length or version byte is
   caught only by structure checks. Should the CRC cover the 16 header bytes plus the payload, adding the header CRC
   and `END_` defined here?
5. **New flag bits and payload kinds.** Should §15.1 adopt flag bits `LZ4 = 4`, `JSON = 8` and `SECTIONED = 16`, the
   section table, slot 255 as the shared section, and the proposed game-layer chunk tags (`QDIR DUNG GATH LAIR NOTB
   CRIM PROG TRVL ECON WARB RSCH END_`) in §15.2? Is JSON acceptable in non-contract chunks as a transition, with a
   deadline (say M9) to go binary?
6. **Item record ids.** The M5 ledger uses one global `next_item_seq` across all slots, but `LDGR` is per slot
   (§6.10). Should records be keyed `(slot, seq)` with a per-slot counter, or should the global counter live in `SCHD`
   with the other serials?
7. **`PSLT` row width.** Chronicle writes `u16 compression` after `flags` (32-byte rows). §6.11 and §20.1 do not list
   that field. Should it be added to the contract?
8. **New knobs.** The policy needs `save.autosave_slots` (3), `save.autosave_interval_min` (15) and
   `save.autosave_min_gap_s` (60), with `combat.permadeath` meaning ironman. Should they go into `data/config/schema.json`
   as host-scope knobs (not world knobs, so they stay out of `KNOB` and the hash)?
9. **`--verify-replay` vs autosave cadence.** §15.3 replays the journal from the last keyframe. Autosaves at every
   trigger make journals short, but the keyframe cadence (`history.snapshot_interval_years`) is decadal. Should an
   autosave also write a `KEYF` delta, or is a full snapshot per save enough?

---

## 6b. A store that registers late (cloud SK, 2026-12-31)

A load gives each part of a file to the store registered under its name. **Every store of the walked journey is registered in
`ValleySession._register_session_subsystems`**; `test_every_store_read_back` SB0 reads the code for others and fails. Up to 31
December `spell_craft` was not there: Continue passed its part over, and the next save wrote it out empty.

What a file holds under a name nobody is registered by is no longer dropped: `GameSession.Unclaimed` stands in the store's place,
is written again unchanged, and hands its part over when the store registers after all (`GameSession.unclaimed()` lists them). It goes
with the next load or a new world. Chunks of the contract (the Chronicle's) are not touched by this.

A save that has already lost its `spell_craft`: the schools and shapes of the spells he had written are given back at the load
(`SpellCraft.mend_from_book`; the written spells stand in `valley_state`). What he had learnt and never written with, the licence, the
pouch, debts and marks are not in such a file any more; an older file of the same journey still holds them and is read whole now.

## 7. Released formats (B9, cloud T, 2026-12-21)

Every save a released build wrote, and what today's build does with it. Fixtures, made by the code of each tag, are in
`game/tests/saves/fixtures/released/` (manifest `released_formats.json`); `tests/saves/test_save_released_formats.gd`
proves each row; `tools/save_audit/released/gen_playtest_fixture.gd` is the generator run inside the playtest checkout.

| Tag | Date | Game save | Chronicle snapshot | Client prefs | Today |
|---|---|---|---|---|---|
| `proto-0.1` | 2026-12-10 | none | format 1, contract 0.2 (CLI only) | none | refused with "format_version 1 is not readable"; the Load shelf shows it as unreadable; nothing is overwritten |
| `proto-0.2` | 2026-12-11 | none | format 2, contract 0.3 (CLI only) | `m2_prefs_<slot>.cfg` | loads (BLDG/SITE/ANML, PRTY v1, SITU v2 migrations), plays on, re-saves as format 3 |
| `m2-0.1` | 2026-12-12 | none | format 2, contract 0.3 (byte-identical to proto-0.2's) | `m2_prefs_<slot>.cfg` | as proto-0.2 |
| `m3-0.1` | 2026-12-12 | none | format 2, contract 0.4 | `m2_prefs_<slot>.cfg` | loads since B9 (see below), plays on |
| `playtest-2026-12-18` | 2026-12-18 | `.rlmsav` format 3 (ValleySession: Chronicle chunks + LDGR PLYR QDIR DUNG NOTB CRIM PROG TRVL ECON) | inside the save | `prefs_<slot>.cfg`, `host_prefs.cfg` | loads since B9 through the Title's Load Journey, same tick, people, notices and player; plays on |

**Fixed in B9:** a contract-0.4 save written before knobs were appended to `data/config/schema.json` (m3-0.1 and every
playtest save: 275 knobs then, 324 now) was refused with "knob table does not round-trip through the schema". The
subset rule pre-0.4 saves already had (every saved knob line must appear unchanged in today's table) now applies to every
minor; a same-minor save is still checked against its own saved hash before it takes today's knob table. A changed
knob line is still refused (planted fault F5). Chronicle C++ changed: the PC rebuilds the Windows DLL.

**Not migrated, on purpose:** format 1 (proto-0.1). It predates per-chunk versions; its PERS, FCTN, EVNT, SITU and KNOB
chunks are v1 layouts that no loader since has decoded, and the build that wrote it had no player save (only
`chronicle_cli --save-at`). A decoder would be C++ for five retired layouts with no player file to read.
