# WE poaching: the kept hunting (ledger row A06)

New: `game/scenes/valley/we/valley_hunting_law.gd` (a `ValleyLife` provider), `data/ai/hunting_law.json`, `data/themes/fantasy/realm/hunting.json`.

**Where the law comes from.** `hunting_rights` is named in `docs/SIM_CONTRACT.md` and the deed judgement's note only: neither the
Chronicle's rules nor the council's decrees carry such a policy (`grep hunting_rights` finds no reader in `chronicle/`). So the valley's
own data says which grounds are kept and for whom. If a decree is wanted later, `ValleyHuntingLaw.kept` is the one place to ask it.
`Poach` was already a crime of the people's sim, with a judgement row; nothing recorded one.

| | |
|---|---|
| Kept | Stag Hollow (140, 94), for Ser Aldric. The warren and the millpond are free to anybody |
| He can know | Told 90 m from the middle, farther than the 60 m a kill counts in; a deer shot by one who was never told is no deed, he is told then. A carved post on the town's side; a line on coming in; the key ("Hunt in Stag Hollow (Ser Aldric of Belorgard's deer)"); the card's facts and "Without a licence this is poaching" |
| Seen | By Hob Arden, forester, on his round 5 to 10 and 15 to 20 (another post each hour), 40 m on a clear day times `WeatherActs.sight`, with a clear line; or by anybody near |
| Found out | Four hours or more after an unseen kill he finds the carcass on his round, unless rain falls or snow lies. For six days a stall's row says he will want a licence; selling then is found out |
| Ways | Licence from Clerk Rowan Ash (60, a month); 25 beforehand (three days) or 45 after to Hob; the hooded man at half price; hunger: in a shortage only the forester tells, no stall asks, and the assize has the plea "Say that the village was hungry" |
| Also new | Game can be sold at a stall (6 a piece; nobody bought it before); a deer of the herd shot in the open can be dressed for meat and hide, anywhere |

State: `WildPlacesStore` slot, key `hunting`. Edits: `valley_places.gd` (prompt, card, kill), `wild_places_store.gd`, `valley_deeds_presenter.gd` (stall row).
Not kept: the wide country's own grounds. Not proved: nothing was drawn; the shot deer was felled by the test, not by an arrow.
