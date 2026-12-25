# P121: a fast road takes the time its signpost names

**Before.** F7 to Halungard said "2 hrs by valley road" and took none: `RealmLauncher` counted the hours only on roads to and from the
Sunken Vault. The clock moved by the minutes the loading took.

**Now.** Every hop of the signpost counts the hours it names (`RealmTravelSignpost.route_minutes`), there and back and by way of a third place,
with the time spent in Halungard, the far taproom or the vault by that place's own clock. All of it reaches the valley on the way home, on sky and
Chronicle together (`VaultJourney.come_home`, `FlagonDoor.pass_time`), and is said: "Home from Halungard. You were gone 4 hours; it is 19:03."
Halungard's sky, its people and its card stand at the hour he comes there; so does the Flagon's far door.
A Chronicle standing a minute ahead of the sky no longer costs him a day on arrival (`pass_time` takes the nearer way round).

## Every fast way, looked at
| Way | Its time |
| --- | --- |
| F7: Halungard, the Flagon's far door | **cured here** |
| F7: the Sunken Vault | right before (`test_vault_journey` VJ5) |
| The Flagon's own door | right: the minutes inside, no road |
| Waystone, map and atlas trips, town posts, ferry (`ValleyRoadTravel`) | right: `pass_minutes` (`test_w_fix_luxury_live` L8) |
| A choice on the road that costs minutes (`WildEncounters`) | **cured here**: it moved the Chronicle alone |
| Smuggling grain into a besieged town (`ValleySiege`) | **cured here**: the same |
| Town jobs (AUDIT_4 item 3) | cured before this branch by CT, `d4e81fd0c`: every act has its minutes in `town_life.json` and passes them |

## Not done
- Halungard's residents live an eight minute day of their own (`HamletSchedule.DAY_SECONDS`), or they would walk at a crawl. They start at the
  right hour, then run ahead of the sky and the card in a long stay.
- Halungard keeps no save. Leave the game there and the journey goes on from its last save in the valley, as before.

## For the PC to photograph
Belorgard at about 15:00, F7, Halungard: afternoon light, card 17:00. Again at 21:00: night, people at home. Home: the line about the hours, the light to match.

Proof: `scenes/valley/n/tests/test_n_fast_road_e2e.gd` (planted: `N_ROAD_PLANT=1`).
