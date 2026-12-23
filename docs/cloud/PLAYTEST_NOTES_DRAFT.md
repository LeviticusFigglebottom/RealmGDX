# REALM: Living World, playtest of 2026-12-23 (`34a68b2fa`): PUBLISHED as the pre-release `playtest-2026-12-23`

A playtest build of the overhaul in progress. It is a pre-release: `main` has not taken the overhaul yet.

## Download and run
1. Download **`REALM_Playtest_34a68b2fa_win64.zip`** (`173582280` bytes, SHA-256 `b0a01a0800562f05ab249283c43e78960371401f8e478ab22372ef9ce2c6ca79`).
2. Extract it to any folder.
3. Run `PLAY_REALMGDX.bat` (or `RealmGDX.exe`). `HOW_TO_PLAY.txt` lists the controls.

Windows 10/11, x86-64, a Vulkan-capable GPU. Please have about 6 GB of memory and 3 GB of video memory free.

## New since 2026-12-21
- **Your first days have a road.** Marta, the market, the notice board, Ser Aldric's yard and the barrow lead you through the valley, and a small card tells you what comes next.
- **Hollowbone Barrow** has an ending: Orrin's grave, his sword, and the dead who will not lie still.
- **The Sunken Vault** can be finished: five seals, the Warden, and a way home. Whoever falls through the broken floor can climb out again.
- **A horse of your own** comes when you whistle, and finds its way out of the river.
- **Most foes in dungeons come for you** once they notice you, instead of standing in their rooms, and a foe without a weapon fights with what it has.
- **The people** move, sit and dress better, and their faces and hands were reworked.
- **Woods, shrubs and leaves** were redrawn; leaves give way before the camera, and the dark specks on far hills are gone.
- **Fairer fights:** your guard comes down when you let go of it, a spider bite that misses no longer poisons you, and foes in the barrow no longer stand still in a corner.
- **The market stall names its price** before you pay.
- **More stable:** the game runs on Godot 4.8 beta 5 with one small fix of ours for a crash while loading, and several other causes of freezes and crashes are repaired.

## Your saves
Journeys from the last two playtests load in this one.

**Do not open a journey from this build with an older one.** The builds share one saves folder. The older build shows an empty journey, and saving there replaces your real one. Delete the older build, or copy `%APPDATA%\Godot\app_userdata\Realm\saves` somewhere safe first.

New here: every New Journey now has its own save. In the older builds, a second journey on the same seed saved over the first. And a journey that cannot be opened now leads back to the title and says so, instead of starting an empty one.

## Known problems, being worked on
- Begin with **A Guided Beginning**. The other five ways to begin are early.
- Loading a journey takes a while: about 35 seconds on our PC.
- The guards shout after a thief but come very late, and a burnt granary is hardly spoken of.
- Grain is dear on your first morning in the first world you are offered: Marta's errand takes 48 of your 150 coppers. The stall tells you the price first.
- The first notice on the board, "Bread for Fenarfell", cannot be finished: the road there is still closed. Ser Aldric offers it too.
- New Journey offers one place to begin, Belorgard; the guide in the folder still speaks of a choice.
- If your guard is broken with your back to a corner, do not raise it again at once: step away, dodge, shove or strike, any of them gets you out.
- You cannot fight from the saddle yet.
- The six worlds of New Journey still play nearly alike in the valley.
- The Warden of the Vault is still too easy.
- Standing your ground as a mage in the barrow is very hard: keep moving.
- Some windows are lit at noon, and some hillsides rise in steps.
- The neighbouring villages stand on Belorgard's plan until the open country comes. Elderroot Sanctuary has no road yet.

Checked: 100 starts of this exact build on Windows 10 (60 with an empty cache, 40 with a filled one): all loaded and closed cleanly, without a script error. The walk through title, New Journey, play, save and load passed 9 of 9.
