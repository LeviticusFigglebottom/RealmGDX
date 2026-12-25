# Credits & Asset Provenance Ledger (`CREDITS.md`)

This ledger satisfies `docs/GAPS.md` **G-42** (Legal, licences and credits) and `docs/GAME_PLAN.md` §8 **Owner Decision 1**. It records the original REALM authorship, third-party engine dependencies, and every bundled third-party asset shipped in RealmGDX.

---

## 1. Original REALM Author (First Credit — Owner Decision 1)

- **Original REALM Creator** — original author of the REALM voxel RPG prototype and its builders, character kits, voxel palettes, atmosphere presets, and shaders (`reference/game/`).
- **Status:** Used and built upon with the author's blessing (`docs/GAME_PLAN.md` §8 row 1). Written permission should be archived prior to any public commercial release (`docs/GAPS.md` G-42).
- **Ported / Derived Base Assets in `game/`:**
  - Voxel palette (`game/world/voxel_palette.gd`), lighting/atmosphere presets, and voxel/water/sky shaders (`game/shaders/`).
  - Structural, furniture, flora, masonry, dungeon, and character builders (`game/world/`, `game/actors/`).
  - C++ GDExtension modules (`gdx/`): clean-room 1:1 rebuild of the REALM fork's `VoxelVolume`, `VoxelWorld`, `VoxelLiquid`, `VoxelConditions`, and `MatterSim` APIs for stock Godot 4.8.

---

## 2. Engine & Runtime Dependencies

| Component | Version / Notes | Copyright / Upstream | Licence |
|---|---|---|---|
| **Godot Engine** | 4.8-beta5 (built by us from a661dfdbc with one small patch of ours, tools/engine) | Copyright (c) 2014-present Godot Engine contributors; Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur — https://godotengine.org/ | MIT License |
| **godot-cpp** | C++ GDExtension bindings (`gdx/`) | Copyright (c) 2017-present Godot Engine contributors — https://github.com/godotengine/godot-cpp | MIT License |

---

## 3. Bundled Fonts (`game/fonts/`)

All bundled UI typography follows `docs/UI_STYLE.md` §4 and ships under the **SIL Open Font License 1.1** (`game/fonts/OFL.txt`). Machine-readable checksums and direct file URLs are recorded in `game/fonts/FONT_MANIFEST.json`.

| Family | Bundled File (`game/fonts/`) | Role | Copyright Holder | Upstream Source | Licence |
|---|---|---|---|---|---|
| **EB Garamond** | `EBGaramond-Regular.ttf` | Body text (Regular 400) | Copyright 2017 The EB Garamond Project Authors (https://github.com/octaviopardo/EBGaramond12) | https://github.com/google/fonts/tree/main/ofl/ebgaramond | SIL OFL 1.1 |
| **EB Garamond** | `EBGaramond-Italic.ttf` | Subtitles, emotes, proverbs (Italic 400) | Copyright 2017 The EB Garamond Project Authors (https://github.com/octaviopardo/EBGaramond12) | https://github.com/google/fonts/tree/main/ofl/ebgaramond | SIL OFL 1.1 |
| **EB Garamond** | `EBGaramond-SemiBold.ttf` | Emphasised body text (SemiBold 600) | Copyright 2017 The EB Garamond Project Authors (https://github.com/octaviopardo/EBGaramond12) | https://github.com/google/fonts/tree/main/ofl/ebgaramond | SIL OFL 1.1 |
| **Cinzel** | `Cinzel-Regular.ttf` | Uppercase labels, Neutral/Imperial headers (400) | Copyright 2020 The Cinzel Project Authors (https://github.com/NDISCOVER/Cinzel) | https://github.com/google/fonts/tree/main/ofl/cinzel | SIL OFL 1.1 |
| **Cinzel** | `Cinzel-SemiBold.ttf` | Neutral, Imperial & Dark display titles (600, JOB-036) | Copyright 2020 The Cinzel Project Authors (https://github.com/NDISCOVER/Cinzel) | https://github.com/google/fonts/tree/main/ofl/cinzel | SIL OFL 1.1 |
| **Cinzel** | `Cinzel-Bold.ttf` | Heavy display headers & fallback titles (700) | Copyright 2020 The Cinzel Project Authors (https://github.com/NDISCOVER/Cinzel) | https://github.com/google/fonts/tree/main/ofl/cinzel | SIL OFL 1.1 |
| **IM Fell English SC** | `IMFellEnglishSC-Regular.ttf` | Hearthfolk title font | Copyright (c) 2010, Igino Marini (mail@iginomarini.com) | https://github.com/google/fonts/tree/main/ofl/imfellenglishsc | SIL OFL 1.1 |
| **Pirata One** | `PirataOne-Regular.ttf` | Fjordfolk title font | Copyright (c) 2012, Rodrigo Fuenzalida, Nicolas Massi (www.taip.com.ar / abc.taip.com.ar), with Reserved Font Name 'Pirata' | https://github.com/google/fonts/tree/main/ofl/pirataone | SIL OFL 1.1 |
| **Noto Sans Runic** | `NotoSansRunic-Regular.ttf` | Fjordfolk rune bands | Copyright 2022 The Noto Project Authors (https://github.com/notofonts/runic) | https://github.com/google/fonts/tree/main/ofl/notosansrunic | SIL OFL 1.1 |
| **Uncial Antiqua** | `UncialAntiqua-Regular.ttf` | Clanfolk title font | Copyright (c) 2011 by Brian J. Bonislawsky DBA Astigmatic (AOETI) (astigma@astigmatic.com), with Reserved Font Names "Uncial Antiqua" | https://github.com/google/fonts/tree/main/ofl/uncialantiqua | SIL OFL 1.1 |
| **Grenze** | `Grenze-SemiBold.ttf` | Fenfolk title font (SemiBold 600) | Copyright 2019, The Grenze Project Authors (https://github.com/Omnibus-Type/Grenze) | https://github.com/google/fonts/tree/main/ofl/grenze | SIL OFL 1.1 |
| **Almendra** | `Almendra-Regular.ttf` | Hedgefolk title font (Regular 400, JOB-036) | Copyright (c) 2011-2012, Ana Sanfelippo (anasanfe@gmail.com), with Reserved Font Name 'Almendra' | https://github.com/google/fonts/tree/main/ofl/almendra | SIL OFL 1.1 |
| **Almendra** | `Almendra-Bold.ttf` | Hedgefolk emphasised display weight (Bold 700) | Copyright (c) 2011-2012, Ana Sanfelippo (anasanfe@gmail.com), with Reserved Font Name 'Almendra' | https://github.com/google/fonts/tree/main/ofl/almendra | SIL OFL 1.1 |
| **Germania One** | `GermaniaOne-Regular.ttf` | Forgefolk title font | Copyright (c) 2011, John Vargas Beltrán (www.johnvargasbeltran.com \| john.vargasbeltran@gmail.com), with Reserved Font Name "Germania" | https://github.com/google/fonts/tree/main/ofl/germaniaone | SIL OFL 1.1 |
| **Reem Kufi** | `ReemKufi-Medium.ttf` | Wellfolk title font (Medium 500, JOB-036) | Copyright 2015-2022 The Reem Kufi Project Authors (https://github.com/aliftype/reem-kufi), with Reserved Font Name "Josefin Sans" | https://github.com/google/fonts/tree/main/ofl/reemkufi | SIL OFL 1.1 |
| **Reem Kufi** | `ReemKufi-Bold.ttf` | Wellfolk emphasised display weight (Bold 700) | Copyright 2015-2022 The Reem Kufi Project Authors (https://github.com/aliftype/reem-kufi), with Reserved Font Name "Josefin Sans" | https://github.com/google/fonts/tree/main/ofl/reemkufi | SIL OFL 1.1 |
| **Kelly Slab** | `KellySlab-Regular.ttf` | Steppe riders title font | Copyright (c) 2011, Denis Masharov (denis.masharov@gmail.com), with Reserved Font Names "Kelly", "Kelly Slab" | https://github.com/google/fonts/tree/main/ofl/kellyslab | SIL OFL 1.1 |
| **Aboreto** | `Aboreto-Regular.ttf` | Canopy kin title font | Copyright 2022 The Aboreto Project Authors (https://github.com/domija/Aboreto) | https://github.com/google/fonts/tree/main/ofl/aboreto | SIL OFL 1.1 |
| **Grenze Gotisch** | `GrenzeGotisch-Bold.ttf` | Goblin warren title font (Bold 700) | Copyright 2020 The Grenze Gotisch Project Authors (https://github.com/Omnibus-Type/Grenze-Gotisch) | https://github.com/google/fonts/tree/main/ofl/grenzegotisch | SIL OFL 1.1 |

---

## 4. Procedural UI Textures & Materials

- **UI Surface Grain & Handmade Frames (`game/ui/ui_materials.gd`, `game/ui/ui_skin.gd`):** 100% original deterministic procedural GDScript `Image` synthesis (vellum, leather, plank, slate, plaster, weave, stone, ledger; double_rule, knotwork, meander, stitched, stepped). Zero external third-party textures or icon packs are bundled.

---

## 5. Audio and future assets

- **71 sounds and pieces of music come from the original REALM build** (section 1): the files in `game/audio/` that are byte for byte those of `reference/game/audio/` (4 pieces of music, 9 beds of ambience, 58 effects). They are used on the same terms as the rest of that build. What tool or person made them, and under which licence, is not recorded here yet; the written permission named in section 1 should cover them by name.
- **The other 182 are our own by the record of the commits that brought them,** made by programs in this repository (`tools/audio_synth/`: struck and bowed bodies, animals' throats, horses, weather and places).
- Add every future sound, piece of music or other asset from outside to this ledger before merging it (`docs/GAPS.md` G-42).
