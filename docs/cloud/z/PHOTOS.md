# PHOTOS: what the PC photographs on `claude/cloud-z-all` (2026-12-22)

**Every render from the cloud was headless (llvmpipe or no display). Nothing below is GPU-verified. The PC takes
every photo on Windows / Vulkan.**

**Before the first photo:** `chronicle/` changed in three lanes (R: plots and realm rise; V: the map's `road`
layer in `chronicle_gd.cpp`; T B9: `save.cpp` `load_bytes`). **Rebuild the Windows chronicle DLLs first**, or New
Journey runs on old native code (and old saves are still refused).

**Conventions.** "NJ" = Title -> New Journey -> Begin (Quick Begin is fine). Unless the entry says otherwise:
preset Old Empire, seed 11 (most lanes used it). A journey opens at **15:00 on day 1** (18:00 before 22 December: wait with the rest key for the evening shots). Coordinates are valley
world (x, z) in metres; Belorgard's notice board is at (6.5, -22.5), the market cross (-6, -22), the Sunken
Flagon's hall (-23, -23.25) with its forecourt to the south around (-22, -14.4), the training yard centre
(34.75, 16.5), the forge yard (21.75, 15). E = interact. "Sleep" = a night at the Flagon or own bed.
**CLIP** = two lanes put things within about 3 m: check for overlap and for the wrong prompt winning the E key.
**KEYGATE** = since Z's merge, systems that read E themselves yield to a nearer valley thing (ValleyKeyGate):
check the right prompt shows from where you stand.

Lanes: R realms/plots, V map, P town voices/crisis, X life (skills, factions, companions, property, law),
Y encounters/villains/places, W war/travel/lordship/craft, N land, needs, home, family, water, T CI/settings/theme/mods/B9.

**Clip and key checks at a glance:** Flagon forecourt (entry 1: companions, dice/barrel, hatch); forge (8: W craft,
X shift, stables at the anvil 2.6 m); Bram by the timber post (11); notice board, wanted post, Maren (17); counting
house wanted on the faction hall's cottage (19); the well's drink and drop prompts (29); healer and wise-woman 3.5 m
apart (30); boat post and ferry landing (37); two justice spots ~12 m apart (31, 32).

**New on the batch of 23 December, to photograph first** (none seen on a graphics card):
- **The square at 15:00**, day 1: 29 sun shadows are lit there; count the frame time with them on.
- **The skill sheet (K)**: six attributes, twenty skills, perk pairs, at 1080p and with text at its largest.
- **The Flagon's step**: words "Enter the Sunken Flagon" on it, "Rest at the tavern" one pace back.
- **The war**: the declaration's card at the map table, the host mustering, the march at 08:00, the battle, the terms.
- **The defeat's fade** in the open and in a dungeon: the card "Darkness" in and out, no black frame left behind.
- **The quarrel on the square** (next4, MQ): from day 2 in the morning, two residents near the market cross; how they walk up, face each
  other and speak; then the card at E. Later the runner who comes to you: does it feel like being told, or followed?
- **The card over long hours** (next4, X): a sleep at the Flagon 21:00 to 07:00 ("Night"), a forge shift ("Work"), the cell ("Waiting").
- **A companion's card** (next4, X) with its two new lines "Bond" and "What it gives": do they wrap? At 1080p and with the largest text.
- **The family at Eastgate Cottage** (next4, X), (32.75, -11.75), after a wedding: the door card at 22:00, the spouse on the seat by the door.
- **The way to the Flagon** (next4, Z), guided road, day 1: walk past Vespera, the hound and the barrel; only the first one shows words.
- **Windows and lamps by day** (next5, Z): the square at 15:00, at 19:15 and at 21:00. Lamp glass and panes are out by day (`voxel_glow.gdshader`
  `day_pane` 0.22: too dark, too bright?) and burn from early dusk; the forge's coals glow as before. In all six presets and in the country's towns.
- **Travellers on the roads** on their own legs; prop solids beside the road (nobody walks through a cart).
- **The country's towns** (`REALM_REGION=1`): what each is known for, a keeper in every house of a trade, the road post that leads on.
- **The road post and the waystone** while the country is off: they say why no trip is offered.

---

## 1. The Sunken Flagon: forecourt, hatch, yard and back alley

1. **Forecourt at evening, everything in one frame** (X, N, P). Flagon forecourt, door side, 18:30-21:00 day 1.
   NJ, walk to the forecourt, stand ~10 m out facing the door. In frame: Hilda Hearthguard and Ser Alden (6 m either
   side of the door, 2 m out), the dice table and the performer's barrel (6 m out, 4 m either side), the stray hound
   and cat (9 m along the front), the evening crowd (a town in plenty sends three residents to the Flagon).
   **CLIP:** Hilda/Alden to the dice table/barrel is ~4.5 m, and the serving hatch is ~3.6 m from Hilda: check
   bodies, tables and prompts do not overlap. **KEYGATE:** stand between Hilda and the dice table: the nearer one
   must own E (Hilda wins if nearer than the dice table).
   Sources: `docs/cloud/x/companions.md` photo 2; `docs/cloud/n/reach/family.md` photo 1.
   Then E on Hilda: card notice "wants 2500 copper ... Your purse holds 130".
2. **Serving hatch card** (N, Needs: Full). NJ with World rules -> Advanced -> Needs: Full. Stand 3 m left of the
   Flagon door: the hatch prompt and card (meal / ale / room). Source: `docs/cloud/n/reach/needs.md` 3.
3. **Dice and the barrel in use** (N). 19:00: E at the dice table (house limit 100, 8 rounds a night); E at the barrel
   to perform: the crowd, tips toast. Source: `docs/cloud/n/reach/family.md` 1.
4. **The hooded fence behind the Flagon** (X). About (-28, -29), 19:00-05:00, he holds a lantern. E: the fence card;
   by day the same spot gives the empty-alley card. **His body was never built headless: check he stands, faces
   the Flagon and holds the lantern.** Source: `docs/cloud/x/law.md` 2.
5. **Flagon yard kitchen** (W). (-13.8, -24.2), 09:00 day 2 (sleep once). Table, barrel, crate, bench on the ground,
   reading as a kitchen (no hearth model exists: owed). E: craft card. Source: `docs/cloud/w/reach/craft.md` 3.
6. **Tobble's inn seat** (P). Inside the inn scene, first frame on arrival: Tobble's seat moved back 0.3 m (x 222.5);
   check he does not clip the bench/table. Source: STATUS_P part 4.
7. **Unpaid rest wording** (X fix). With under the room price, "rest" at the Flagon: the toast names the room price
   (it used to say you slept). Source: STATUS_X "Fixed at the merge".

## 2. Smithy, forge yard and training yard

8. **Forge card at dusk, three lanes on one forge** (W, X, N). (23.2, 13.6) facing east to the hearth, 18:30 day 1.
   `[E] Work at the forge`, then the card (simple mode: "Forge a knife"). Then step to ~4.5 m from the forge and E for
   X's forge shift: smith's line, ~2 s later "Your smithing improves ... adds 2 copper". **CLIP / KEYGATE:** the
   farrier (stables) card at the anvil is 2.6 m away, and N notes the stables card takes E at the anvil: check which
   prompt wins from each spot. Sources: `docs/cloud/w/reach/craft.md` 1; `docs/cloud/x/skills.md` 4;
   `docs/cloud/n/reach/home.md`.
9. **Deep crafting mid-work** (W). NJ with crafting complexity = deep. Forge card -> "Start the work by hand", pump
    the bellows: the iron's temperature line and swing bar at 1080p and 2560x1080. Source: craft.md 2.
10. **Training post, stamina groove and skill toast** (X). Morning (sleep once). Timber post ~(31.4, 13.3). Third
    person, swing the arming sword, then press 2 (dagger) and swing: two grooves; 3-4 dagger swings: "Your
    short-blade work improves: level 1." ~2 s later. Source: `docs/cloud/x/skills.md` 1-2.
11. **Bram Ironheel waiting** (X). 18:00 day 1, yard centre + (-6, -5) = ~(28.75, 11.5): `[E] Ask Bram Ironheel to
    join you`, card (terms: none). **CLIP:** ~3.2 m from the timber post (entry 10): check his body and the post.
    Source: `docs/cloud/x/companions.md` 1.
12. **Drill-master prompt and card** (X). ~(43.5, 17.4), 3.6 m toward the smithy from the tilting pell (47.1, 17.6):
    `[E] Ask the drill-master for a lesson`, the six lessons; blade lesson (120): "A Hard Hour" then toast; second
    try: "No Pay, No Lesson". No body stands there (follow-up). The war band's muster no longer shares this ground:
    since Z it stands at the training yard's south rail (entry 14). Source: `docs/cloud/x/skills.md` 3.
13. **Sellswords' camp** (W). NJ "A Land at War", seed 7, 10:00: yard centre + (-9, 0, +7.5) = ~(25.75, 24): tents,
    grey banner, the captain; E: contract card (3 or 7 days); after hiring, the band panel "Contract:" line and the
    company in column. Source: `docs/cloud/w/reach/war.md` 6.
14. **Muster card wages** (W). At the war band's muster post, the training yard's south rail level with Ser Aldric's
    post, ~(35.5, 23.6) (moved by Z, INBOX_Z item 6): card with Wages/Owed and "Pay the wages
    you owe"; band panel's first line. Source: war.md 4.
15. **Couched lance through the yard** (N). Buy a war saddle (Harrow's Stable, entry 41), take an ash spear from the armory
    rack; west of the yard on z = 16 gallop east at the straw man: the lance toast (no swing animation: known). Source:
    `docs/cloud/n/reach/water.md` 7.
16. **Bram given a sword; camp at night** (X). Bram's card -> "Give a weapon" (arming sword): he carries sword and
    heater shield. Then after 18:00 anywhere outside, E on a follower -> "Make camp here": voxel fire 1.6 m ahead,
    party round it; banter toast at 07:00. Source: companions.md 5-6.

## 3. Market square, notice board, granary and the north-east cottage

17. **Notice board cluster at noon** (Y, X). Day 2 noon. Notice board (6.5, -22.5), Y's wanted post (grey box) at
    (9.5, -22.5), Sister Maren (10, -19) and Vespera (2.5, -19.5). E on the wanted post: wanted card. **CLIP:** wanted
    post is 3.0 m from the board and 3.5 m from Maren. Sources: `docs/cloud/y/VILLAINS.md` 1; companions.md 3.
    Then recruit Vespera (purse -40) with Bram/Maren/Alden: four followers behind you on the square.
18. **Faction hall banner, now at `cottage_ne`** (X). Centre (10.5, -31.5), north of the notice board; 10:00. A pole
    and the realm's red banner beside the door. **The doc's "4 m west of the door facing east" was written for the old
    site (cottage_e): find cottage_ne's door and stand 4 m out from it.**
    Hall cards at the door, day 1 evening: as a stranger (You, Next rank, council sits in N days); "Ask to join"
    refusal; "Go through to the members' rooms" door-ward refusal. Later, as Elder: "Put a motion..." and "Speak to
    a councillor" (five names with sway); "Sleep until the council sits": crier toast; board proclamation; stall_d
    (10.5, -16) grain 2 cp instead of 3. Source: `docs/cloud/x/factions.md` 1-3, 6-8.
19. **Counting house table** (W). Wanted at (10, -31) facing the market cross, 12:00; E: card (deposit, withdraw,
    letter of credit, loan, repay). **CLIP: its wanted spot is on top of cottage_ne (the faction hall, entry 18).**
    The placer searches up to 16 m and keeps off building footprints: note where it actually stands and that it is
    clear of the hall's banner and door. Source: `docs/cloud/w/reach/travel.md` 4.
20. **Produce buyer and glut** (N). Market cross produce buyer (-4.6, -18.4) (crate, basket): sell fish twice, the
    price "(glutted)"; sleep two nights, it recovers. Source: `docs/cloud/n/reach/land.md` 4.
21. **Crisis on the square** (P). A town in famine or hunger (e.g. Dark Age preset): morning, the queue out from the
    granary door (24.25, -19.75); afternoon, two quarrelling pairs on the square; barks name the crisis.
    Source: STATUS_P parts 1-2.
22. **Crier's tax notice** (W, as ruler). Wanted (-16, -33) at noon after "raise taxes" (entry 53): notice post and
    card. Source: travel.md 6.
23. **Torin and the granary fire** (X). Granary (24.25, -19.75), Torin Blackbow at (+6, +3) (needs standing 25).
    With four followers, burn the granary from its card: barks over their heads and toasts naming them. **Do this
    last or in its own journey: it changes the town for every other shot.** Source: companions.md 4.
24. **Market stall with the town's crisis prices** (P, W). Stall card during a decree or crisis: prices and the
    shut-stall reason. Sources: STATUS_P part 1; travel.md 6.

## 4. East side: Eastgate Cottage, the road watch and the lock-up

25. **Eastgate Cottage for sale** (X). `cottage_e`, centre (32.75, -11.75), door faces west at ~(29.55, -11.75);
    18:00 day 1, 0.6 m west of the door: `[E] For sale: Eastgate Cottage, 200 coppers`; card; "Buy the house":
    "You cannot pay ...". Source: `docs/cloud/x/property.md` 1-2.
26. **Home and furnishing at dusk** (X). After six forge shifts, buy it: "[E] Your home" and the home card.
    Furnish twice; from (24, -11.75) facing east at ~19:00: bench (29.1, -13.45), planter (29.15, -10.15),
    lamp post with lit lamp (28.25, -14.35), barrel (29.05, -9.15).
    "Sleep until morning" at 18:00: sky at 07:00 and toast; chest
    card; after the seventh night rent and upkeep toasts. Orchard End (37.0, 28.8): "Standing needed 10". Source:
    property.md 3, 7-8.
27. **The lock-up pen** (X). ~(56, -10), behind the road watch checkpoint (51.7, -8.9). Steal at a stall
    07:30-17:00, wait, "Go quietly": you stand inside the eight-post pen; E at the gate. Watch shift badge at the
    checkpoint (over 18 cp after the tariff). Sources: law.md 1; factions.md 4, 8.
28. **Tyrant's patrol** (Y). NJ seed 13 (seed 11 has no tyrant). `east_caravan_highroad` at (46, -5), morning, looking
    east: a capsule on the road, ~6 m from the watch checkpoint. Source: VILLAINS.md 4.

## 5. The green, the well, the stocks and the west cottages

29. **The well: drink and the drop** (N, X). Village well (-8.5, 6.5). Needs: Full: "Drink from the well". After
    taking the fence's job (entry 4): "[E] Leave the parcel" at the well's stand point (~(-8.5, 9)). **CLIP / prompt
    clash:** both use the same well spot: check which prompt shows when both apply. Also with Needs: Full: the HUD
    "Hungry · Thirsty" on the green at noon after ~12 game hours, and on day 2-3 a coughing resident's bark.
    Sources: needs.md 1-2, 5; law.md 4.
30. **Healer and wise-woman, side by side** (N, W). Edyth's step at cottage_nw (-22.5, 11.5), with Swamp Ague
    (drink at the river cove first): remedies card. W's wise-woman's bench at (-22.0, 15.0), 09:00 and 21:00.
    **CLIP:** 3.5 m apart, two separate remedy places at one cottage: check bodies, props and prompts.
    Sources: needs.md 4; craft.md 4.
31. **Court bench and stocks** (W). NJ as the town's ruler, 10:00: bench ~(13.4, -8.3) with the day's cases; a case
    card; "To the stocks": the stocks on the green ~(-11.1, 12.8) with the sentenced (a standing rig set 0.35 m down:
    does it read as kneeling?); notice board verdict. Source: travel.md 7.
32. **The assize (a second justice spot)** (X). 3.5 m west of the assize waystone (~(1.3, -12)). With a bounty: E
    shows charges, witnesses and two pleas. About 12 m from W's bench (entry 31). Source: law.md 3.
33. **Levy on the green** (W, as ruler). Decree "muster": levy line x 2..10, z 6. Source: travel.md 6.
34. **Wedding on the green** (N). Court a resident ("Court" row in talk), propose; next day 07:00-10:00 on the green:
    the wedding card. Source: family.md 2.
35. **Crowd before the ruin** (P). After a town fire, the crowd stands before `cottage_s` (-17, 21.5) (fixed spot: the
    Chronicle does not say which house burned). Source: STATUS_P part 2.
36. **An honest stall refusing** (X). Any manned stall with stolen wares: "Offer ... the goods in your pack" refused.
    Source: law.md 5.

## 6. Millpond, jetty and mill race

37. **Boat post and ferry landing** (N, W). NJ seed 1, 10:00. Wade's Boats post at (-55, 28.4) facing west, jetty
    behind; W's ferry landing ~(-60, 23) at 14:00 with its card, again at 21:00 (tied up, shut). **KEYGATE:** 7.4 m
    apart; at the boat post the ferry landing wins E if nearer: check both prompts from both spots.
    Sources: water.md 1; travel.md 5.
38. **Skiff, rowing, beaching** (N). Hire; from (-68.9, -1, 30.25) look west: skiff off the jetty head; board, row
    south 10 m (ride pose: known); step ashore ~(-67, -1, 42): boat beached. Swim to (-78, 34) and dive: breath
    warning toast, then gasp toast. Source: water.md 2-5.
39. **Mill race fishing at dusk** (N). (-99, 27), 18:00 day 1: pail and basket on the bank; "The mill race" card,
    buy a rod, cast; land a fish, walk to the market cross: a resident remarks on the catch. Sources: land.md 1;
    `docs/cloud/n/reach/weave.md` 2.

## 7. South road: the homestead plot

40. **Land agent and plot** (N). From NJ walk south past Harrow's Stable to the agent's table ~(9, 2.5, 50), plot
    ~(15, 55). Buy, pick Shopfront; sleep on the plot and shoot each stage in morning light: plinth, half walls, walls
    to plate, finished townhouse. Check: no float/sink, faces the road, material matches the town. Door at night
    with the hearth bought; the counter after a day's trade. Married (entry 34): 19:00-21:00 the spouse on the
    doorstep seat and the door card's greeting. Sources: `docs/cloud/n/reach/home.md`; weave.md 1.
41. **Stable "Tack and gear"** (N). Harrow's Stable card with a horse owned: the gear row and card. Source: water.md 6.

## 8. Roads, the wild and fast travel (Y, N, W)

Set `travel.encounter_rate` = 3 in New Journey for these. **Who you meet on a fast-travel trip is now the wild
director's draw (Y); W stages its scene for that kind (bandits, caravan, patrol, pilgrims, broken cart); the ferry
meets nobody.** So "travel until robbers appear" means "repeat trips until the director draws bandits".

42. **Wayfarers' waystone and a trip** (W, Y). Belorgard 10:00, waystone west of the green ~(-53, 0): card listing
    places (km, hours, risk). Take the road to Wilimere: the body by Wilimere's stone, News on Arrival card; the atlas
    shows the director's kind and text. Repeat trips for a road party: two robbers 10 m out west of the stone, a wagon
    (caravan), a cart wreck. Sources: travel.md 1-3; `docs/cloud/y/ENCOUNTERS.md` (fast travel row).
43. **Mill road encounter** (Y). Afternoon; walk west from the market cross past (-95, 15) toward (-200, 48): within
    100-200 m something stands 20-26 m ahead. Photo from 10 m behind, then the card. Source: ENCOUNTERS.md 1.
44. **Fight on the road** (Y). Toll-takers (mill road or watchtower switchback), "Fight them": 2-4 outlaw-kit fighters,
    mid-swing. Source: ENCOUNTERS.md 5.
45. **Shrine and junction, evening into night** (Y). Shrine (88, -14) at 18:00-19:00 from (96, -20) facing west:
    `[E] Kneel at the wayside shrine`, card, offering notice; map pin and journal "Found the wayside shrine". After
    20:00 the farmland junction (88, -6): a ghost may wait. Then the highroad (90, -6) -> (250, -18) next morning:
    broken cart or pilgrims. Sources: PLACES.md 1, 9; ENCOUNTERS.md 2-3.
46. **Stones, den and hollow** (Y). Standing stones (136, 145) at dusk from (136, 132) facing south (ritual line; at
    noon refused); wolf den (112, 147) at dusk from (118, 138), "Fight them": the pack from the trees; Stag Hollow
    (140, 94) at dawn from (130, 90): marker, hunting card, pack after a stalk; deepwood trail (44, 88) -> (128, 146)
    at dusk: wolves on a kill. Sources: PLACES.md 2, 4, 5; ENCOUNTERS.md 4.
47. **Night places** (Y). Gibbet cage (-144, 48) after 21:00; altar (-204, 204) at night; crag camp (-28, 150) at
    night ("Raid the camp while they sleep"); cult hollow on `north_quarry_road` (12, -148) at night (seed 11);
    falls (-73, -155) morning; boar wallow (-140, 100) by day; any marker post from 30 m. Sources: PLACES.md 3, 6-8,
    10; VILLAINS.md 6.
48. **Bandit chief at the lookout** (Y). `south_watchtower_switchback` (-66, 156), late afternoon, looking north-east:
    capsule, parley card; "Challenge": the chief in outlaw kit, mid-swing. Resistance contact on `west_bridge_mill`
    (-30, 3.5) at dusk (offers "Plot against <ruler>" when R's plot desk exists). Source: VILLAINS.md 2-3, 5.
49. **Farm, pen and quarry** (N). Daylight: farmland strip (101, 32) (hoe, sack), pen gate (120, 22) (pail); quarry
    face (15, -144) (hammer, crate); hunting ground by the spoor post (spear). With the adopted hound at heel, whistle
    from 25 m. Sources: land.md 2-3; family.md 3.

## 9. War: sieges and the muster field (W)

50. **Siege camp** (W). NJ "A Land at War", seed 3, Quick Begin; atlas to Ulobrook (besieged) day 0; the siege banner
    ~44 m east of the notice board at 10:00 and 18:00: tents, palisade, trebuchet, ram (placeholders). Siege card and
    the Market page "closed" on day 3; breach rubble ~26 m from the board after ATTACK won / DEFEND lost.
    Source: war.md 1-3.
51. **Muster field and March with the levy** (W). Seed 7, ~day 82 (realm's host out): blue banner at (51.8, -67.8),
    two tents; before and after "March with the levy" (line of 4-12); the battle's CHARGE and close caption with the
    tip (cap) line. Source: war.md 5, 7.

## 10. The war-council table (R, W)

52. **Plots against the ruler** (R). NJ, a lord's journey, the retinue's war-council map table: the new "Plots
    against the ruler" page (start, join, back a claimant, win notables, strike, revolt, expose, leave). Check the
    page lays out on GPU. Source: STATUS_R part 2.
53. **Realm decrees and the wall** (W). As ruler at the map table -> Realm decrees -> build walls: scaffold ~(-42, -48);
    three nights later the finished wall and tower, morning light. (Taxes and muster: entries 22, 33.)
    Source: travel.md 6.

## 11. Menus, settings and pad (T)

54. **Pad-only Title and New Journey** (T B9). No mouse: focus ring on Continue / New Journey (1600x900, 2560x1080);
    d-pad through Your realm, Advanced, the character creator voice rows; scroll follows focus. Hub and Ledger by
    pad (Inventory, Journal tabs, Crafting folds, Workshop page); Load a playtest-2026-12-18 save: the card reads and
    the valley opens on the saved day. Source: `docs/cloud/t/REACH_B9.md` 1-4, 7-9.
55. **UI scale 0.75 / 1.0 / 1.5 / 2.0** (T B9, new behaviour). Title, valley HUD, pause menu, ledger: nothing clipped
    or off-screen. Settings sliders stepped by d-pad. Source: REACH_B9.md 5-6.
56. **Defeat now has an outcome** (T config). Lose a road fight (entry 44): instead of standing up, robbed / captured /
    indebted / rescued, with hours passing (and maybe a wound). Source: `docs/cloud/t/REACH_CONFIG.md` round 2 (no
    photo list in that doc).

## 12. Second theme and mods (T)

57. **Prehistoric journey** (T B5). Title -> NJ -> Your realm -> Setting: Prehistoric (hover tooltip) -> Old Empire
    seed 9. Day 10:00: Barter Ring near (-26, 30) from 12 m south-east; Mammoth-Bone Lodge (-44, 14) and Winter
    Pit-Dwelling (-40, 40) (walk in: collision); Totem Hearth-Ring ~(-66, 24) at 10:00 and 22:00.
    Source: `docs/cloud/t/REACH_THEME.md` 1-4.
58. **Prehistoric cards and words** (T B5). Barter card with Ama Two-Rivers; market "Trade for a measure of food"
    (purse unchanged); Mara Hearth-Keeper at the long hearth in the evening; Hunt-Mother Nira's lodge card and journal;
    "Read the speaking stone"; wide shot from the green west at dusk (does it read as one place?).
    Source: REACH_THEME.md 5-8.
59. **Heathland mod kit** (T B8). Title -> Mods: kit valid, on, restart note; NJ Advanced -> Biomes: Ember Heath
    (needs `REALM_REGION=1`); board "Peat for the hearth", hand-in, Heath Charm, Peat Spark cast at a wall; a heath
    hamlet's palette. Source: `docs/cloud/t/REACH_MODS.md` 1-6.

## 13. The world map (V) and checks off-screen

60. **v2 map** (V). Compare `docs/prod/worldgen/pics/v2_map_layers_{before,after}.png`, `v2_map_huge_before_after.png`,
    `v2_map_presets_after.png`; in game (world.generator = v2) the atlas roads run in right-angle steps; a pre-branch v2
    save reloads onto the new map. Source: STATUS_V part 5. While in town: T moved the hand cart 1.5 m off the walk
    to the guild waystone; check it sits well (`docs/cloud/t/CI_LIST.md`).

## 14. War, from the third batch (`cloud-z-next3`; chronicle DLLs rebuilt first)

61. **The recruiting serjeant** (U). NJ "A Land at War". (51, 25.5) east of the training yard: his banner, his stance, the terms card;
    then the drum's card and the line on the field. Source: `docs/cloud/u/ENLIST.md`, "Photograph".
62. **Siege lines and walls** (U). "Rule a Realm", great crown, seed 11: declare, win, "Fight on", ride. The lines, a ladder climbed,
    the breach, the town twenty days after. Source: `docs/cloud/u/SIEGE.md`, "Photograph".
63. **The runner, the herald, the league** (U). The runner on the square by night, his card and his walk away; the card "how the war stands";
    the league's row at the map table. Source: `docs/cloud/u/WAR.md`, three "Photograph" lines.

(63 entries: the in-world list first, then menus, themes and maps, which can be done in any order.)
