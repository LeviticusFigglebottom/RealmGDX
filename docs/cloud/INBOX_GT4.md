# Inbox GT4 (the lead writes here)

## 2026-12-22, 11:45 ET: first of all, the duel crash
Take `REQ_*_weapons-duelcrash` before every other request: the next playtest waits for it. Answer in parts as each tree finishes; what counts is the name of the function on top of the dying thread, and how many fights of how many died on each tree. Then the order of your brief.

## 2026-12-22, 12:15 ET: the duel crash is found, stop that hunt
It is the sound mixer thread: `AudioServer.set_bus_send()` writes without the audio lock while the mixer looks the bus up. Close `1222_163847_weapons-duelcrash` with one line on how many fights of how many ran on each tree and whether any died; if one did die, add its stack. Then go on with the order of your brief: requests of lane `lead` first, then nature_final, dungeons, look, worldgen, motionhorse2, then the rest.
