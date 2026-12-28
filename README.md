# Humble 8Bit Arcade (`/h8a`)

Tactile 8-bit RPG **Unit Frames**, **Integrated Target Castbar**, **Standard-Preserving Nameplates**, and an **Arcade Combat Minigame & Persistent Mob High Scoreboard** for **World of Warcraft: Forever**.

## Features

- **8-Bit RPG Unit Frames** *(Player, Target, Target-of-Target & Focus — never alters Blizzard global UI fonts, chat, bags, or action bar layout)*
  - 2-row non-overlapping typography with 6 selectable fonts (`PixelRPG`, `Arcade8Bit`, `Silkscreen`, `Jersey 10`, `VT323`, `Classic`), distinct power-colored Energy/Rage/Mana/Focus bar, 10-heart pixel container row, damage cutaway trail, and native right-click unit menus.
  - **True Point-Sampled 2D Hardware Pixel Portraits** (`8x8`, `12x12`, `16x16`, `24x24`, `32x32`) with `True Pixel`, `Game Boy`, `Sepia 8-Bit`, and `Pixel CRT` filters, plus adjustable medallion ring & level badge placement.
  - **Integrated 8-Bit Target Castbar** with `* INTERRUPTED! *` feedback, movable & scalable default Player Castbar (`/h8a move`), and **Customizable Target Debuffs & Buffs** (icon size, anchor, X/Y offset, icons per row, max rows, and optional hide-buffs-in-combat toggle).
- **Standard-Preserving 8-Bit Nameplates**
  - Non-destructively skins Blizzard's native nameplates (keeping 100% of native debuffs, castbars, quest icons, raid markers, and threat intact) with live ON/OFF toggle, 8-bit Elite/Rare dragon badges, pointing gauntlet target arrows, damage trail, hit flash, and K.O. bursts.
- **Arcade Combat Minigame & Persistent Mob High Scores**
  - Borderless 8-bit floating damage numbers (Left = Dmg on Me, Right = Dmg on Them), live decaying Combo Rank (`C -> B -> A -> S -> * SS *`), live in-combat modifier pops (including `INTERRUPT x1.1` on cast interrupts), adjustable FX intensity slider, and post-combat `* STAGE CLEAR *` score breakdown.
  - **Separate Single-Kill (1v1) & Multi-Kill (2+) High Scoreboards** in `/h8a scores` with search, sorting (Score, Fastest Kill, Fewest Hits Taken, Best Loot, A-Z), clickable Multi-Kill pull mob rosters, clear confirmations, and color-matched **Mob High Scores on Unit Tooltips**.
  - **v1.0 Full Class Support: Rogue** — dmg/sec cadence, Sinister Strike & cooldown juice, 5CP Eviscerate `+1` rank-tier bumps, `STEALTH x1.1` opener, and CC Time-Freeze (`Blind`, `Sap`, `Gouge`, `Cheap Shot`, `Kidney Shot`, `Kick` on active casts, `Distract`).
  - **Beta Class Support (All Other Classic Classes)** — modular per-class scoring in `Scoring/` tuned to each class's recommended Classic leveling spec (Arms Warrior, Retribution Paladin, BM Hunter, Shadow Priest, Enhancement Shaman, Frost Mage, Affliction Warlock, Feral Druid).
- **Organized Options UI**
  - Clean sub-pane tabs (`General`, `Portraits`, `Player`, `Target`, `Target Auras`, etc.), live option search across all tabs, and Edit Mode-safe frame hiding.

## Slash Commands

- `/h8a` — Open Options Panel (also accessible from the ESC Game Menu `H8A` button)
- `/h8a move` — Unlock & move HUD frames (including Player Castbar, Target Castbar & Damage Lanes)
- `/h8a scores` — Open the Persistent Single-Kill & Multi-Kill Mob High Scoreboards
- `/h8a testrace` — Preview the 8-bit floating numbers & Combo Rank minigame
- `/h8a reset` — Reset frame positions to defaults
