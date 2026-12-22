# Reach audit: roads, wayside life, animals, rumours and the map (cloud U, 2026-12-22)

How this was checked: the code was read on `origin/claude/cloud-z-all` (`80a2a866`) following real input from the
title screen; each part then traced its own systems (sections below, folded in from `REACH_<part>.md`). Each part's
end-to-end test (listed with its rows) proves the "after" column.

Key: **W** reached in the world by walking up and pressing a prompt; **P** a panel or menu only; **H** headless or
test only; **D** a debug key only; **-** missing.

## The path in

- **New Journey:** `MainMenu.launch_new_world()` -> `RealmLauncher.start_world_from_config` ->
  `scenes/valley/living_valley.tscn`; state in `ValleySession`. The region (other towns and the country between) is
  off by default (`REALM_REGION=1`, `ValleyWorld.region_on()`).
- **The walked roads (region off):** six roads in Belorgard's valley (`ValleyWorld.get_road_splines()`), measured at
  seed 11 old_empire: `west_bridge_mill` 265 m, `east_caravan_highroad` 255 m, `north_quarry_road` 210 m,
  `south_watchtower_switchback` 228 m, `east_farmland_lane` 117 m, `deepwood_glade_trail` 150 m (1.2 km in all).
- **Who is on them today:** `RoadTraffic` (`game/ai/road_traffic.gd`, mounted by `AiDirector`): 12 groups on the
  six roads at seed 11, a ping-pong conveyor at one slot per 300 m per direction, four walker kinds (traveller,
  mule train, pilgrim, hunter) and one cart per arterial road; their place is a function of valley time only; they
  stop at four kinds of wayside spot; they have names but no origin, destination or talk. Session Y's staged
  encounters (about one per 300 m) and wild places sit on top. That is the owner's "empty road".
- **Between towns:** fast travel (`ValleySession.travel_to_settlement`) advances days; nothing is met on the way
  except Y's director's one drawn encounter.
- **Input:** `interact` -> `LivingValley.interact_candidates` -> `ValleyLife` providers (cloud X hook); cards are
  `InteractionCard`. U registers its providers there.
