<!-- Written by a reviewing agent of QA from the code alone; AUDIT_12.md says what was then shown in play. -->
# Review of 726e0b76d1..fed5ee5cde (first commit dc921def2c skipped) against 86ae59887d
Read and traced only; nothing was run. Paths are under game. Worst first.

## Faults

### 1. A tax debt already on the roll is wiped by staying out of town for one visit. NEW, traced (c6031c836d)
world/realm/realm_collectors.gd:401-404, with :430-440 (`assess`) and world/realm/realm_arrivals_view.gd:175-182.
- Player: refuse the collector (or pay short, or be "absent"): N copper is written against him. The visits are 7 days apart (politics.tithe_every_days). On the next visit day he is more than 260 m from the market cross, or in another town, from 09:00 to 17:00. The whole old debt with its surcharge is gone, unspoken.
- Why: `_open_visit` calls `assess` for every slot, present or not; assess moves `st.arrears` into `due.arrears_with` and sets `st["arrears"] = 0`. The new away branch in `_close_visit` sets `outcome = "away"` and `continue`s before `st["arrears"] = left`. The old tree wrote the total back.
- Correct would be: drop only `due.tax`, put `due.arrears` back.
- Also: nothing is told in the away branch, though `_open_visit` has just sent him the notice that the collector asks.
- Show: `rc.summon_collector(60)`; `rc.tithe_act(0,"refuse")`; assert `slots[0].arrears == N > 0`. Close it; `rc.set_slot_in_valley(0,false)`; `rc._new_visit`/`summon_collector` for a LATER day (assess keys on the day; run the Chronicle on 1 day first); `rc.step(visit.leave_tick)`. New: arrears 0, outcome "away". Old (no set_slot_in_valley call there): arrears >= N.

### 2. The morning's quest round works from a snapshot. Load, sleep or a deed during it leaves wrong quests. NEW, traced, narrow window (f014707baf)
world/clock/living_clock.gd:529-546 (`_sync_quests`, `_quest_slice`), quests/quest_director.gd `sync_slice_begin/step`.
The old round kept a list of PLACES and read each place's situations fresh from the Chronicle when its turn came. The new one reads all situations once and words them 8 or 4 ms a frame. By the code's own note (700 quests = 2 s) that is some hundreds of frames, about 8 s at 60 fps. It begins at every midnight AND after every arrival in a settlement by travel (living_valley.gd:3342 `refresh_quests`). `_quest_slice` is emptied only by `bind_session` and `refresh_quests`; F9 calls neither.
- a) **F9 inside it.** action_quick_load keeps the LivingClock and its ValleySession; load_valley swaps the Chronicle under it. The slice goes on writing the ABANDONED time line's situations into the loaded journey: `_quests[q_N]` for things that have not happened, and by `_sync_one_closed` -> `record_transition_for_subscribers` a taken quest is closed as failed/moot/completed in the loaded save.
  Steps: hold a quest whose term ends at midnight; quicksave at 23:50; as midnight passes press F9 within a few seconds.
- b) **Sleep, waiting or the Flagon inside it.** `_moved` calls `_queue(&"quests")`, but "quests" is already in `_jobs`, so nothing is queued and the slice from BEFORE the sleep is finished with its old tick and list. What opened, escalated or ran out in the night is a day late (until the next midnight, a deed's sync_all or another arrival).
  Steps: travel to a town (or let midnight pass) and within about 8 s lie down past the next midnight. In the old tree only the places already done were a day late.
- c) **A deed inside it.** The deed's `sync_all` marks the quest resolved; the slice then writes the stale "open" row over it: `state = "active"` again, back among the open quests on the board; its stale closed row says "open" too and is skipped. The journal is safe (its entry is no longer active). The board stays wrong until the next sync, which may then proclaim it done a second time (ValleyQuestBoard.on_sync; that last step likely).
- d) `cancel_passage` clears `_jobs` but not `_quest_slice`: next midnight's job finishes the old slice instead of beginning a new round.
- Saves: a save does not finish the round either, but that was so before (catch_up returns early when no hour is owed). Not new.
- Show: `clock._queue(&"quests"); clock.pump()` until `_quest_slice` is non-empty; `clock.advance_minutes(2880); clock.flush_jobs()`; compare `quest_director.save` dict / ids with a fresh `sync(chronicle, log, 0)` on a twin. New differs for all places; old only for places already done. For a): same start, then `session.load_valley(older)`; `flush_jobs()`; compare `_quests.keys()` and `quest_log` with the same load without a slice.
- Cure: empty `_quest_slice` and requeue in `_moved` when days > 0, in `cancel_passage` and after a load.

### 3. A harmful spell is now heard through walls and by turned backs up to 12 m; a "quiet" one too. NEW, traced (95fd850fce)
magic/magic_law.gd:166-180, called :217; people/crime_witness.gd:100-111 (`heard` skips cone and clear line).
- Player: cast a harmful spell behind a house, 5 to 12 m from a townsman on the other side of the wall. Old: heard only within 4 m, else unseen. New: crime with a witness.
- With the `quiet` modifier the radius is cut (25 -> 10 m) but hear_mult = radius/4 = 2.5, so it is heard at all of those 10 m. The file's own header says "so a quiet spell is quiet"; data/magic/deeds.json says the tell is heard within HALF the radius. `maxf(hear, mult)` also cancels creeping (hear < 1).
- May be intended for loud spells ("casting is loud"); the wall and the quiet case are not covered by that. The commit made a red test green this way.
- Show: `MagicLaw.eyes([{pos=(9,0,0), awake=true, hear=0.5, facing away}], ZERO, 10.0, true)` then `CrimeWitness.witnesses` with a los that returns false: 1 witness (new) / 0 (old, 3 arguments).

### 4. Osric's thanks are lost if the four hours cross midnight. New feature, half, traced (c6031c836d)
scenes/valley/n/valley_water.gd:918-925: `rescue()` stamps `day = _today_day()`; living_valley.gd:1957 calls it BEFORE ValleyPassage passes the hours (valley_defeat.gd:23 `rescued` = 4 h). `wade_rescued_today` asks for the same day.
- Player: drown in the pond after 20:00 -> wakes after midnight: no greeting, no "Thank him", no neighbour's word; exactly AUDIT_11 row 4.
- Show: Chronicle at 21:00, `ValleyWater.rescue(host, plan)`, `clock.advance_minutes(240)`, `w.wade_rescued_today(0)` -> false (at 12:00 -> true).

### 5. Voices: a refused mutter uses up everybody's turn. NEW, traced; small to the ear (726e0b76d1)
audio/world/folk_voices.gd:272-283, people_voice.gd:855-863, voice_conductor.gd `request_ambient`.
- Permission is granted and booked (1.8 s for all, 4.5 s for the speaker) BEFORE `utter`/`chat` decide whether anything sounds. These still refuse for "farther than 15 m", "voice not read yet", "same take", "rested < 1.2 s". So a bark let through 30 m away, itself silent, mutes the one beside him.
- By design as well: at most one ambient mouth (was 2). What is refused is dropped, never delayed.
- **Bubbles and captions are NOT lost**: FolkVoices only listens to `AmbientBarkGate.said` / the inn's bark signal after the words are out; SoundBank.play_voice still emits its caption when refused.
- Show: `fv._ambient_utter(who_a, "x", at 40 m)` (false, "far"), then at once `fv._ambient_utter(who_b, "x", at 3 m)`: new false, refused.full+1; old `utter` twice: second true.

### 6. "Nearest town" is now nearest by its middle, not by its edge. NEW, traced, small (f014707baf)
world/wild/wild_encounters.gd:1571-1603. Old: `RegionPlaces.nearest` = distance minus radius. New: smallest d². Between a big town and a small village `town_idx/town_sid/town_m` name the village although the town's edge is nearer. `in_town` itself is right.
- Player: on the road in a strip about half the difference of the two radii wide: the encounter reads war and hunger from the wrong town (wild_world_read.gd:110), the wrong town's bell sounds (town_rhythm.gd:363), free_goal.gd:34 speaks of the wrong one.
- Show: hamlet_places [{pos (0,0) r 54},{pos (600,0) r 140}] (radii up to 140 in wide_country.json), ask at (290,0): old idx 1 (edge 170 against 236), new idx 0.

### 7. The harvest fair of a running journey can come twice; one feast is still after its fair. Traced, small (c6031c836d)
world/townlife/parts/town_fair.gd:154-160.
- Fairs that lay 1 to 3 days before the feast now lie 4 to 6 days after it. A journey saved between the two days has had its fair and gets it again 7 days later.
- When the next market day falls out of the season the fair goes back BEFORE the feast (`fd -= every`): fjordfolk's winternights (autumn 0.95), for 3 of 7 market days. Row 6 still stands there. All other cultures' feasts leave room.
- Show: `TownFair._work_out_year(seed, town, "fjordfolk", 0)[2].day` against the feast's day 266 (0-based) over seeds.

### 8. An inn lets a bed whatever it is shut for. Traced, slight (c6031c836d)
world/townlife/town_life.gd:597, :641, :884. `_late_bed_ok` asks kind, ban and keeper's manner, not WHY it is shut. By the data an inn is open all day and is shut only by a curfew or by a crisis' own hours (inn.json: unrest), so it shows only then. The door still reads "shut: opens at 06:00", so he must open a card that seems pointless to find the bed.

### 9. Villains' news of the same day can wait till next morning. Traced, rare (f014707baf)
world/wild/villains/valley_villains.gd:119-123: news of the day is told only when `r.log.size()` changed. VillainRoll trims its log to 64 (villain_roll.gd:466), so after 64 events the size stays 64: "you slew the outlaw" (notice, rumour, board) appears at the next day's step. The same after F9 if both logs are of one length.
- Show: fill `r.log` to 64, `sync`, `r.log` append + trim, `sync`: `r.posted` lacks the new key (new), has it (old).

### 10. Places new to the road after a day's change are not reckoned with. Traced, slight (f014707baf)
world/wild/wild_encounters.gd:204 `if _by_road.size() < pn`: `_by_road` keeps ids of places no longer in the plan (war places come and go), so with as many old ids as new places the new ones are never measured: an encounter may be set just before such a place. Old: `has(id)` for each. ValleyLife.tick has the same test.

### 11. Guesses / harmless as far as I see
- valley_companion_life.gd:181 `_place_cache` is keyed by the ValleyWorld node, and F9 / region-off travel keep that node and build other land in it: waiting companions keep the old height (dug ground, another hamlet with the region off). In the open country an F9 of the same journey gives the same land. Guess.
- Same key in valley_ways_down.gd `_spot_cached`. Guess.
- valley_mounts.gd `_we_ice_checked`: if the first hoofbeat comes before ValleyWeIce exists, ice never sounds like ice. Guess.

## Suspected, traced, and dropped
- **Bubbles gone because the voice was refused:** no (see 5).
- **Greetings / town news lost:** only on the one opening where a village matter is told; `_news`, `_trouble`, `_voice` are returned before they mark anything as said, so they come at the next talk. The hello itself is dropped on that opening: he begins with the confession (intended).
- **Horses at walls and doors:** house walls are asked of physics by ray at every step, nothing is cached across steps; `_clear_ray_ok` lives one step and one direction. Clear disk: 18 m asked, farthest probe is guarded by `<= 18`, kept only within its slack; let go on another landscape, region design, dug plot (`_top_ver`), ditch, ice. Negative coordinates: `cx >> 5` and `floori(x * 0.125)` agree. EarthLedger's outer box never shrinks, which is only slower.
- **Midnight in valley_life / town_life / valley_places:** nothing is deferred there; only memos keyed by day, seed, design, digest, crowd. ValleyPlaces' index follows plan_list/nest_list by identity and size and is laid again after memory.refresh.
- **DataRoot / ThemeData:** `shared_version` and the theme id both empty the fast tables; a pack change goes through forget_shared. No caller found that writes into the now shared TownFair.coming / fairs dictionaries (outward ones are copies).
- **Wages once a day:** a band's slot appearing on that day changes the slot count and is settled; a second man hired changed nothing before either.
- **WarBand's early return, companions' pose, stand_tick:** same outcome; nothing but standing bodies.
- **TownLife towns/candidates, visitors, prides, road, board, city, ways down (`deep_of` is a world rule, constant), horse dealings, stories (light path only skips the snapshot):** same answers as before.
- **SettlementCrowd `a.town = null`:** the lists are rebuilt in the same tick; the only outside holder (PeopleVoice) goes through who_of, which checks it.
- **Inn staging:** the sound bridge is one step later, before collision and long before control. **World parking:** the pause is put back.

## AUDIT_11 rows by the code
| Row | Verdict |
| --- | --- |
| 1 story and gossip in one breath | **Half.** settlement_talk.gd:196-220 cures it for lines of kind "deed" (who tells the matter, and the word a week after). Left: the base talk's kind "town" lines (dialogue_service.gd:256-275: town's trouble, feast) are kept before the confession; other villagers' talk of the matter is kind "place" (valley_hamlets.gd:588, :620) and still gets news, trouble and voice hung on it |
| 2 locked out of bed | **Cured on the card** (bed offered and sold after ten; pack theft gone from outside; evening row high up). The door's words still say only "shut: opens at 06:00". See 8 |
| 3 forgotten overnight | **Cured** outside Belorgard: `met` noted for each sitter and for the place, friend +10. In Belorgard itself (sid "valley") only the +10 |
| 4 Wade | **Cured by day, not after 20:00** (4) |
| 5 "(strike 2)" | **Cured** (ChronicleFormat.told; "escalates" -> "grows more bitter") |
| 6 fair before feast | **Cured**, but fjordfolk's autumn; see 7 |
| 7 debt while away | **Half, with a new hole** (1). Away the whole visit: nothing owed. In town at 09:05 and gone before he met him: still a debt. "Say nothing" / closing is still a refusal, now with a hint |
| 8 trophy still to take | **Cured** (the waiting line is dropped when it is taken) |
| Small | "Set out with", capital in the road's sentence, "Sit down" up the list, "(a level below)": done. The price of a round is untouched |
