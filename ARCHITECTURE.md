# Humble 8Bit Arcade — Architecture

Target client: **World of Warcraft: Forever (`Interface: 16001`, Lua 5.1)**.

## Load Order (`Humble8BitArcade.toc`)

1. **`Core/`** — Foundation & shared utilities (loaded first):
   - `Core/Init.lua` — Addon namespace (`AIO`), Secret Value safety helpers (`IsSecret`, `Readable`, `SafeNumber`, `SafeSetValue`), combat-lockdown queue (`DeferOutOfCombat`), Edit Mode-safe `SoftHideFrame`, event bus, slash commands (`/h8a`), and v1 setup notice.
   - `Core/Constants.lua` — Single source of truth for `COMBO_RANKS`, `RANK_COLORS`, `QUALITY_COLORS`, `RANGED_NOHIT_CLASSES`, and `ClassArcadeSpecs`.
   - `Core/Util.lua` — Shared pure helpers (`FormatScore`, `FormatCopperShort`, `GetRankColor`, `GetSpellNameSafe`, `ReadComboPoints`, `SetCVarSafe`).
   - `Core/Database.lua` — Profile defaults, SavedVariables (`Humble8BitArcadeDB` / `Humble8BitArcadeCharDB`), and persistent Mob Scoreboard API.
   - `Core/Theme.lua` — 8-bit palettes, bar textures, retro TTF fonts (`PixelRPG`, `Arcade8Bit`, `Silkscreen`, `Jersey10`, `VT323`), and carved pixel panel chrome.
   - `Core/RetroFX.lua` — Pooled 4-frame sprite bursts, hit flashes, intensity scaling (`fxIntensity`), Rogue combat FX, combo flame aura, and K.O. explosions.
   - `Core/Mover.lua` — HUD Mover (`/h8a move`) with external lock table (`LockedFrames`) so zero custom fields are written onto Blizzard frames.
2. **`Scoring/`** — Modular per-class Arcade Scoring Engine:
   - `Scoring/Engine.lua` — Class registry (`RegisterClass`), multiplicative `GrantBonus`, universal `InterruptSpells` (`INTERRUPT x1.1`), and CC freeze dispatch.
   - `Scoring/Rogue.lua` — Full v1 Rogue mechanics (`STEALTH x1.1`, Sinister/Eviscerate, cooldown pops, interrupt-gated Kick freeze).
   - `Scoring/<Class>.lua` — 8 independent Beta class files tuned to each class's Wowhead Classic #1 leveling spec.
3. **`Modules/`** — Focused UI & gameplay modules:
   - `Modules/BlizzardHider.lua` — Edit Mode-safe Blizzard unit frame hiding & default Player Castbar preservation/scaling.
   - `Modules/Portrait.lua` — 8-bit class/monster sprites, 3D models, true 2D point-sampled hardware pixel mosaic (`8x8`–`32x32`), gold medallions, elite/rare dragons, and level badges.
   - `Modules/UnitFrames.lua` — Player, Target, Target-of-Target & Focus unit frames, power bar, 10-heart row, combo points, target auras, and native right-click `UnitPopup_OpenMenu`.
   - `Modules/TargetCastbar.lua` — Integrated 8-bit Target Castbar with `* INTERRUPTED! *` flash.
   - `Modules/Nameplates.lua` — Standard-preserving 8-bit nameplate skinning (Atlas-safe live toggle, weak external metadata table, elite/rare dragons, damage trail, hit/death FX).
   - `Modules/CombatBanners.lua` — World combat text CVars & motion presets, combat banners, personal event feed, XP/level-up & low-resource alerts.
   - `Modules/CombatText.lua` — Borderless 8-bit floating damage lanes, live decaying Combo Rank, pace-normalized scoring, live modifier pops, and `* STAGE CLEAR *` recap.
   - `Modules/MobIndex.lua` — Color-matched `H8A HS` enemy unit tooltips and highest-value loot tracking.
   - `Modules/ConfigWidgets.lua` — Reusable options UI widgets (toggles, sliders, dropdowns, auto search indexing) in normal WoW font.
   - `Modules/ConfigUI.lua` — `/h8a` control center tabs, searchable Mob High Scoreboard, and ESC Game Menu `H8A` button.

## Key Engineering Rules

- **Secret Value Safety (`16001`)**: Never perform Lua math/comparisons on `UnitHealth`/`UnitPower` without `AIO.SafeNumber` / `AIO.Readable`; pass raw values only to C++ sinks via `SafeSetValue` / `SetFormattedText`.
- **Edit Mode Taint Safety**: Never write custom fields (`frame._foo = ...`) onto Blizzard frames (`PlayerFrame`, `TargetFrame`, `PlayerCastingBarFrame`, etc.) — always store metadata in external Lua tables keyed by frame reference.
- **CI Linting**: `.github/workflows/lint.yml` runs `luacheck` (`.luacheckrc`, Lua 5.1) on every push to `main` and `refactor`.
