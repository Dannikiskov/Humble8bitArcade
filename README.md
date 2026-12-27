# Humble 8Bit Arcade (`/h8a`)

Tactile 8-bit RPG **Unit Frames**, **Standard-Preserving Nameplates**, **8-Bit Icon Pixel Filters**, and an **Arcade Combat Minigame & Persistent Mob High Scoreboard** for **World of Warcraft**.

## Features

- **8-Bit RPG Unit Frames** *(Player, Target, Target-of-Target & Focus only — never alters Blizzard global UI fonts, chat, bags, or action bar layout)*
  - 2-row non-overlapping typography, distinct power-colored Energy/Rage/Mana/Focus bar, 10-heart pixel container row, and damage cutaway trail.
  - **True Point-Sampled 2D Hardware Pixel Portraits** (`8x8`, `12x12`, `16x16`, `24x24`, `32x32`) with `True Pixel`, `Game Boy`, `Sepia 8-Bit`, and `Pixel CRT` filters, plus adjustable medallion ring & level badge placement.
  - Movable, scalable default Player Castbar (`/h8a move`).
- **Standard-Preserving 8-Bit Nameplates**
  - Non-destructively skins Blizzard's native nameplates (keeping 100% of native debuffs, castbars, quest icons, raid markers, and threat intact) with 8-bit Elite/Rare dragon badges, pointing gauntlet target arrows, damage trail, hit flash, and K.O. bursts.
- **8-Bit Icon Pixel Filter (Independently Toggleable)**
  - Applies the same point-sampled pixel filter (`8x8`, `12x12`, `16x16`) to **Action Bars**, **Blizzard Cooldown Manager**, and **Player Buffs & Debuffs** without moving or tainting Blizzard UI.
- **Arcade Combat Minigame & Persistent Mob High Scores**
  - Borderless 8-bit floating damage numbers (Left = Dmg on Me, Right = Dmg on Them), live decaying Combo Rank (`C -> B -> A -> S -> * SS *`), live in-combat modifier pops, post-combat `* STAGE CLEAR *` breakdown, color-matched **Mob High Score on Unit Tooltips**, and searchable `/h8a scores` Mob Index (Score, Fastest Kill, Fewest Hits Taken, Highest-Value Loot).
  - **v1.0 Full Class Support: Rogue** — dmg/sec cadence, Sinister Strike & cooldown juice, 5CP Eviscerate `+1` rank-tier bumps, `STEALTH x1.1` opener, and CC Time-Freeze (`Blind`, `Sap`, `Gouge`, `Cheap Shot`, `Kidney Shot`, `Kick`, `Distract`).
  - **Beta Class Support (All Other Classic Classes)** — modular per-class scoring in `Scoring/` tuned to each class's recommended Classic leveling spec (Arms Warrior, Retribution Paladin, BM Hunter, Shadow Priest, Enhancement Shaman, Frost Mage, Affliction Warlock, Feral Druid).

## Slash Commands

- `/h8a` — Open Options Panel (also accessible from the ESC Game Menu `H8A` button)
- `/h8a move` — Unlock & move HUD frames (including Player Castbar & Damage Lanes)
- `/h8a scores` — Open the Persistent Mob Index & High Scoreboard
- `/h8a testrace` — Preview the 8-bit floating numbers & Combo Rank minigame
- `/h8a reset` — Reset frame positions to defaults
