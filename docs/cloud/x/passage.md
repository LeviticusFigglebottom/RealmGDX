# Hours that pass behind the card (cloud X, 2026-12-23)

Every long stretch of time the player asks for passes a little a frame behind the loading card, as a defeat's hours do
(`game/scenes/valley/valley_passage.gd`). One way in: `ValleyOrientation.pass_then(valley, minutes, title, line, then)`.

- **Who uses it:** the Flagon's room, an inn elsewhere, a bed let by a town's business, a bought house, the homestead and
  its camp, the party's camp fire, "until dusk/dawn" (N), the forge's shift and a lesson, the cell, the stocks, the alley,
  the hall's rooms (up to a week). Not yet: a trip (its own load covers it), work on the land, a wayside scene's hours.
- **What belongs after the hours goes into `then`**, never after the call: in a window the call returns at once
  (`{passing: true}`). Under two hours, and not over midnight, no card: it is done in the call.
- **Headless runs do it in the call** (`LivingValley.hours_behind_card` is off there, as `autosave_behind_play` is), so a
  test may read the clock on the next line. A driver that measures frames as a player meets them sets both to true.
- **The sleep's save** is read a part a frame (`GameSession.read_ahead`) with the tree still paused, then written by the
  worker. Nothing may change the session between the reading and the taking.
- **The same world:** `test_sleep_frame` holds three nights and a wait to the single call, by Chronicle hash and by every
  section of the save, and lets a save, a load and leaving to the title fall in the middle. Longest frame 84 to 97 ms on a
  quiet cloud box (headless, not GPU-verified); the single call takes 230 to 340 ms, 3 s and more with its save.

**PC must look at:** the card fading in over the Flagon's room at 21:00 and out at 07:00 ("Night / You sleep, and the valley
goes on without you."); the same over a six-hour shift ("Work"), the cell ("Waiting") and the party's camp fire.
